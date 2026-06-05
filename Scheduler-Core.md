# Scheduler Core
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/convert.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig)

The **Scheduler Core** provides the cooperative multitasking infrastructure for CadenzaOS. It manages the execution lifecycle of tasks using a round-robin scheduling algorithm, handles context switching between x86_64 execution states, and provides mechanisms for task synchronization through timed suspension (sleeping).

## Core Data Structures

The scheduler relies on three primary structures to manage execution state: `TaskState`, `TaskContext`, and the `Task` struct itself.

### TaskState and TaskContext

`TaskState` defines the lifecycle phases of a process [src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10)`TaskContext` is a `packed struct` designed to mirror the exact layout of the x86_64 register save area on the stack during a context switch [src/kernel/scheduler.zig14-24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L14-L24)

| Field | Type | Description |
| --- | --- | --- |
| `r15` - `rax` | `u64` | General purpose registers saved by `switch_tasks`[src/kernel/scheduler.zig16-19](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L16-L19) |
| `rip` | `u64` | Instruction pointer, either pushed by `call` or manually fabricated [src/kernel/scheduler.zig23](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L23-L23) |

### The Task Struct

The `Task` struct tracks individual execution units, including their stack pointers and memory allocation status [src/kernel/scheduler.zig26-32](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L26-L32)

### Code-to-Entity Mapping: Task Lifecycle

The following diagram maps the logical states of a task to the code entities that manipulate them.

[Flowchart Diagram]

**Sources:**[src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10)[src/kernel/scheduler.zig67-95](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L67-L95)[src/kernel/scheduler.zig168-188](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L188)[src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)

---

## The Scheduler Manager

The `Scheduler` struct is the central manager for all multitasking operations. It maintains a fixed-size array of tasks defined by `config.scheduler.max_tasks`[src/kernel/scheduler.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L34-L40)

### Task Registration

The scheduler supports three methods of task creation:

1. **`registerCurrentThreadAsTask`**: Converts the existing execution flow (e.g., `kmain`) into a managed task [src/kernel/scheduler.zig57-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L57-L63)
2. **`registerStaticTask`**: Initializes a task using a pre-allocated memory slice for its stack [src/kernel/scheduler.zig67-95](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L67-L95)
3. **`registerDynamicTask`**: Allocates a 4096-byte stack using the provided allocator and finds the first available slot [src/kernel/scheduler.zig99-141](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L99-L141)

### Context Switching Logic

The transition between tasks is performed by `switch_tasks`, an assembly routine [src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L21-L61) It manually pushes 15 registers onto the current stack, saves the stack pointer into the `old_stack` reference, loads the `new_stack` pointer into `%rsp`, and pops the saved registers of the next task [src/kernel/arch_utils.s23-58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L23-L58)

```mermaid
sequenceDiagram
    participant S as Scheduler.zig
    participant A as switch_tasks (ASM)
    participant T1 as Task 1 Stack
    participant T2 as Task 2 Stack
    S->>A: switch_tasks(&t1.stack_ptr, t2.stack_ptr)
    Note over A: Current RSP is T1
    A->>T1: Push rax, rbx, ..., r15
    A->>S: movq %rsp, (%rdi) [Update t1.stack_ptr]
    A->>A: movq %rsi, %rsp [Load T2 stack pointer]
    Note over A: Current RSP is T2
    A->>T2: Pop r15, ..., rax
    A->>S: ret (Returns to Task 2 RIP)
```

**Sources:**[src/kernel/scheduler.zig43](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L43-L43)[src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L21-L61)

---

## Round-Robin and Yielding

The scheduler implements a Round-Robin algorithm within the `pickNextTask` function [src/kernel/scheduler.zig168-188](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L188)

### Selection Logic

1. **Wake-up Check**: Iterates through all tasks; if a task is `.Suspended` and the system `ticks` have reached its `wake_tick`, its state is set to `.Ready`[src/kernel/scheduler.zig170-176](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L170-L176)
2. **Cyclic Search**: Starting from `current_task_idx + 1`, the scheduler searches for the next task in the `.Ready` state [src/kernel/scheduler.zig179-188](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L179-L188)
3. **Fallback**: If no other task is ready, it remains on the current task if it is still `.Running`, or defaults to the Idle Task in slot 1 [src/kernel/scheduler.zig191-196](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L191-L196)

### The Yield Mechanism

The `yield()` function is the entry point for task switching [src/kernel/scheduler.zig210-229](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L210-L229)

- It checks `yield_enabled` to prevent premature switching during kernel init [src/kernel/scheduler.zig211](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L211-L211)
- It identifies the next task via `pickNextTask()`[src/kernel/scheduler.zig213](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L213-L213)
- If a new task is selected, it updates the current task's state to `.Ready`, the new task's state to `.Running`, and invokes `switch_tasks`[src/kernel/scheduler.zig217-228](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L217-L228)

---

## Task Synchronization: Sleep

The `sleep(ms)` function provides a way for tasks to relinquish CPU time for a specific duration [src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)

1. **Tick Calculation**: Converts milliseconds to system ticks based on `config.timer.frequency_hz`[src/kernel/task.zig59-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L59-L60)
2. **Suspension**: Sets the task's `wake_tick` and changes its state to `.Suspended`[src/kernel/task.zig64-65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L64-L65)
3. **Yield Loop**: Enters a loop that calls `yield()` until the global `scheduler.manager.ticks` exceeds the calculated `wake_tick`[src/kernel/task.zig69-72](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L69-L72)
4. **Resumption**: Once the time has passed, the task state is restored to `.Ready`[src/kernel/task.zig75](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L75-L75)

### Summary of Key Scheduler Functions

| Function | File | Description |
| --- | --- | --- |
| `init` | [scheduler.zig46](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/scheduler.zig#L46-L46) | Initializes the global `manager` with empty slots. |
| `registerDynamicTask` | [scheduler.zig99](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/scheduler.zig#L99-L99) | Allocates stack and registers a new entry point. |
| `pickNextTask` | [scheduler.zig168](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/scheduler.zig#L168-L168) | Round-robin logic for selecting the next `.Ready` task. |
| `yield` | [scheduler.zig210](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/scheduler.zig#L210-L210) | Triggers a context switch to the next task. |
| `sleep` | [task.zig58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/task.zig#L58-L58) | Suspends the current task for a duration of milliseconds. |

**Sources:**[src/kernel/scheduler.zig1-229](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L1-L229)[src/kernel/task.zig1-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L1-L77)[src/kernel/arch_utils.s18-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L18-L61)