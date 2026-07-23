# Task Scheduler and Multitasking
Relevant source files
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig)

CadenzaOS implements a **cooperative round-robin scheduler** designed to manage multiple execution threads across a shared CPU timeline. The system supports both static tasks (registered during kernel initialization) and dynamic tasks (spawned at runtime), utilizing a custom context-switching mechanism that preserves the x86_64 register state.

### System Overview

The multitasking framework is built around a global `Scheduler` instance that manages a fixed-size array of task slots. It coordinates state transitions between tasks, ensuring that execution is distributed according to a round-robin policy while respecting suspension requests (sleep). The system distinguishes between cooperative switches (using `TaskContext`) and hardware-driven preemptive frames (using `InterruptContext`).

Task Scheduler System Structure

```

```

Sources: [src/kernel/scheduler.zig7-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L7-L21)[src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38)[src/kernel/scheduler.zig40-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L40-L46)[src/kernel/scheduler.zig48-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L48-L54)

### Core Components

The scheduler relies on several key structures and configurations to maintain system stability:

| Component | File | Description |
| --- | --- | --- |
| `Scheduler` | [src/kernel/scheduler.zig48-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L48-L54) | The central manager containing the task list, current index, and tick counter. |
| `Task` | [src/kernel/scheduler.zig40-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L40-L46) | Represents an individual thread, tracking its `stack_ptr`, `state`, and `wake_tick`. |
| `TaskState` | [src/kernel/scheduler.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L7-L12) | Enum defining task lifecycle: `Ready`, `Running`, `Suspended`, or `Dead`. |
| `TaskContext` | [src/kernel/scheduler.zig15-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L15-L21) | A packed struct defining the 15 general-purpose registers and `rip` saved during cooperative yields. |
| `InterruptContext` | [src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38) | x86_64 hardware interrupt frame including `cs`, `rflags`, `rsp`, and `ss` for preemption. |

### Task Lifecycle and Scheduling

The scheduler operates on a cooperative basis, where tasks are expected to call `yield()` to relinquish control. However, the system is designed to integrate with the PIT (Programmable Interval Timer) via `irq0_stub`, which triggers the `preempt_handler` to facilitate time-slicing.

Task Execution Flow

```mermaid
sequenceDiagram
    participant T1 as Task A
    participant S as Scheduler (Zig)
    participant AS as switch_tasks (ASM)
    participant T2 as Task B
    T1->>S: yield()
    S->>S: pickNextTask()
    S->>AS: switch_tasks(&old_sp, new_sp)
    Note over AS: Push R15-RAX, RIP
    Note over AS: Update RSP
    Note over AS: Pop R15-RAX, RIP
    AS->>T2: Return to RIP
```

Sources: [src/kernel/scheduler.zig210-235](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L210-L235)[src/kernel/interrupts/irq_stubs.asm86-132](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L132)[src/kernel/task.zig23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L23-L23)

### Child Pages

For in-depth technical documentation on the implementation details, refer to the following sub-pages:

#### [Scheduler Core](/GlenMeehan/CadenzaOS/6.1-scheduler-core)

Detailed documentation of the `Scheduler` struct and its internal mechanics. Covers:

- The `switch_tasks` assembly routine and `preempt_handler`[src/kernel/scheduler.zig57](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L57-L57)[src/kernel/interrupts/irq_stubs.asm109](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L109-L109)
- Task registration: `registerCurrentThreadAsTask`, `registerStaticTask`, and `registerDynamicTask`[src/kernel/scheduler.zig71-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L71-L177)
- The round-robin selection logic in `pickNextTask`[src/kernel/scheduler.zig210-235](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L210-L235)

#### [Tasks, Sleep, and Scheduler Configuration](/GlenMeehan/CadenzaOS/6.2-tasks-sleep-and-scheduler-configuration)

Documentation on task implementation and system tuning. Covers:

- The `sleep(ms)` function and the `wake_tick` mechanism [src/kernel/task.zig58-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L58-L66)
- Example workloads: `taskA_main` and `taskB_main` providing VGA feedback [src/kernel/task.zig7-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L7-L43)
- Configuration constants such as `max_tasks` and `timeslice_ticks`.

### Configuration Summary

The scheduler's behavior is governed by parameters defined in the kernel configuration:

| Parameter | Purpose | Source |
| --- | --- | --- |
| `max_tasks` | Maximum concurrent threads in the `tasks` array. | [src/kernel/scheduler.zig50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L50-L50) |
| `TaskContext` | Layout for software-triggered context switches. | [src/kernel/scheduler.zig15-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L15-L21) |
| `InterruptContext` | Layout for hardware-triggered context switches. | [src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38) |

Sources: [src/kernel/scheduler.zig1-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L1-L54)