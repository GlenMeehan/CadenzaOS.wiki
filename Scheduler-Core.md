# Scheduler Core
Relevant source files
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig)

The **Scheduler Core** provides the multitasking infrastructure for CadenzaOS. It manages the execution lifecycle of tasks using a round-robin scheduling algorithm, handles context switching between x86_64 execution states, and supports both cooperative yielding and preemptive scheduling via hardware interrupts.

## Core Data Structures

The scheduler relies on specialized structures to manage execution state and register preservation across task transitions.

### TaskState and Context Layouts

`TaskState` defines the lifecycle phases of a process [src/kernel/scheduler.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L7-L12) The scheduler utilizes two distinct context structures depending on the switch type:

1. **`TaskContext`**: A `packed struct` representing the register save area during a **cooperative** switch (e.g., calling `yield()`) [src/kernel/scheduler.zig15-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L15-L21)
2. **`InterruptContext`**: A `packed struct` representing the register save area during a **preemptive** switch (e.g., a PIT timer interrupt). This includes the hardware-pushed IRETQ frame [src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38)

| Context Type | Registers Saved | Hardware Frame Included? | Usage |
| --- | --- | --- | --- |
| `TaskContext` | `r15`-`rax`, `rip` | No | `yield()`, `switch_tasks` |
| `InterruptContext` | `r15`-`rax`, `rip`, `cs`, `rflags`, `rsp`, `ss` | Yes | `irq0_stub`, `preempt_handler` |

### The Task Struct

The `Task` struct tracks individual execution units, including their stack pointers and memory allocation status [src/kernel/scheduler.zig40-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L40-L46)

### Code-to-Entity Mapping: Task Lifecycle

The following diagram maps the logical states of a task to the code entities that manipulate them.

**Sources:**[src/kernel/scheduler.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L7-L12)[src/kernel/scheduler.zig81-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L81-L122)[src/kernel/scheduler.zig126-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L126-L177)[src/kernel/scheduler.zig204-224](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L204-L224)[src/kernel/interrupts/irq_stubs.asm86-109](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L109)

---

## The Scheduler Manager

The `Scheduler` struct is the central manager for all multitasking operations. It maintains a fixed-size array of tasks defined by `config.scheduler.max_tasks`[src/kernel/scheduler.zig48-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L48-L55)

### Task Registration

The scheduler supports three methods of task creation:

1. **`registerCurrentThreadAsTask`**: Converts the existing execution flow (e.g., `kmain`) into a managed task without stack manipulation [src/kernel/scheduler.zig71-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L71-L77)
2. **`registerStaticTask`**: Manually primes a static memory slice with an `InterruptContext` to load external tasks [src/kernel/scheduler.zig81-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L81-L122)
3. **`registerDynamicTask`**: Allocates a 4096-byte stack via the Frame Allocator and sets up the hardware frame for `iretq` compatibility [src/kernel/scheduler.zig126-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L126-L177)

### Preemptive Context Switching

Unlike cooperative switching, preemption occurs during the PIT timer interrupt. The `irq0_stub` in assembly captures the current state and hands off control to the Zig preemption engine [src/kernel/interrupts/irq_stubs.asm86-132](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L132)

**Sources:**[src/kernel/interrupts/irq_stubs.asm86-132](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L132)[src/kernel/scheduler.zig235-257](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L235-L257)

---

## Round-Robin and Yielding

The scheduler implements a Round-Robin algorithm within the `pickNextTask` function [src/kernel/scheduler.zig204-224](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L204-L224)

### Selection Logic

1. **Wake-up Check**: Iterates through all tasks; if a task is `.Suspended` and the system `ticks` have reached its `wake_tick`, its state is set to `.Ready`[src/kernel/scheduler.zig206-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L206-L212)
2. **Cyclic Search**: Starting from `current_task_idx + 1`, the scheduler searches for the next task in the `.Ready` state [src/kernel/scheduler.zig215-224](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L215-L224)
3. **Fallback**: If no other task is ready, it remains on the current task if it is still `.Running`, or defaults to the first available task [src/kernel/scheduler.zig227-232](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L227-L232)

### The Yield Mechanism

The `yield()` function is the entry point for cooperative task switching [src/kernel/scheduler.zig264-283](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L264-L283)

- It identifies the next task via `pickNextTask()`[src/kernel/scheduler.zig267](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L267-L267)
- If a new task is selected, it updates states and invokes the `switch_tasks` assembly routine to swap stacks [src/kernel/scheduler.zig272-282](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L272-L282)

---

## Task Synchronization: Sleep

The `sleep(ms)` function allows tasks to relinquish CPU time for a specific duration [src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L58-L77)

1. **Tick Calculation**: Converts milliseconds to system ticks based on `config.timer.frequency_hz`[src/kernel/task.zig59-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L59-L60)
2. **Suspension**: Sets the task's `wake_tick` and changes its state to `.Suspended`[src/kernel/task.zig64-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L64-L65)
3. **Yield Loop**: Enters a loop that calls `yield()` until the global `scheduler.manager.ticks` exceeds the calculated `wake_tick`[src/kernel/task.zig69-72](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L69-L72)

### Summary of Key Scheduler Entities

| Function / Symbol | File | Description |
| --- | --- | --- |
| `manager` | [scheduler.zig317](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/scheduler.zig#L317-L317) | Global singleton instance of the `Scheduler`. |
| `registerDynamicTask` | [scheduler.zig126](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/scheduler.zig#L126-L126) | Allocates stack and registers a new entry point. |
| `preempt_handler` | [scheduler.zig235](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/scheduler.zig#L235-L235) | Logic for switching tasks during an interrupt. |
| `irq0_stub` | [irq_stubs.asm86](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/irq_stubs.asm#L86-L86) | Assembly entry point for the PIT timer interrupt. |
| `switch_tasks` | [scheduler.zig57](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/scheduler.zig#L57-L57) | External assembly routine for cooperative switches. |

**Sources:**[src/kernel/scheduler.zig1-318](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L1-L318)[src/kernel/interrupts/irq_stubs.asm86-132](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L132)[src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L58-L77)