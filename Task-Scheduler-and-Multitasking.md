# Task Scheduler and Multitasking
Relevant source files
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig)

CadenzaOS implements a **cooperative round-robin scheduler** designed to manage multiple execution threads across a shared CPU timeline. The system supports both static tasks (registered during kernel initialization) and dynamic tasks (spawned at runtime), utilizing a custom context-switching mechanism that preserves the x86_64 register state.

### System Overview

The multitasking framework is built around a global `Scheduler` instance that manages a fixed-size array of task slots. It coordinates state transitions between tasks, ensuring that execution is distributed according to a round-robin policy while respecting suspension requests (sleep).

Task Scheduler System Structure

```

```

Sources: [src/kernel/scheduler.zig5-32](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L32)[src/kernel/scheduler.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L34-L40)[src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L147-L147)

### Core Components

The scheduler relies on several key structures and configurations to maintain system stability:

| Component | File | Description |
| --- | --- | --- |
| `Scheduler` | [src/kernel/scheduler.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L34-L40) | The central manager containing the task list, current index, and tick counter. |
| `Task` | [src/kernel/scheduler.zig26-32](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L26-L32) | Represents an individual thread, tracking its `stack_ptr`, `state`, and `wake_tick`. |
| `TaskState` | [src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10) | Enum defining task lifecycle: `Ready`, `Running`, `Suspended`, or `Dead`. |
| `TaskContext` | [src/kernel/scheduler.zig14-24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L14-L24) | A packed struct defining the 15 general-purpose registers and `rip` saved on the stack. |
| `timeslice_ticks` | [src/kernel/config.zig144](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L144-L144) | Tuning parameter (default: 10) determining how long a task runs before a forced switch. |

### Task Lifecycle and Scheduling

The scheduler operates on a cooperative basis, where tasks are expected to call `yield()` to relinquish control. However, the system is designed to integrate with the PIT (Programmable Interval Timer) to support preemptive-style tuning via `timeslice_ticks`.

Task State Transitions

[State Diagram]

Sources: [src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10)[src/kernel/scheduler.zig168-189](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L189)[src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)

### Child Pages

For in-depth technical documentation on the implementation details, refer to the following sub-pages:

#### [Scheduler Core](/GlenMeehan/CadenzaOS/6.1-scheduler-core)

Detailed documentation of the `Scheduler` struct and its internal mechanics. Covers:

- The `switch_tasks` assembly routine [src/kernel/scheduler.zig43](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L43-L43)
- Task registration methods: `registerCurrentThreadAsTask`, `registerStaticTask`, and `registerDynamicTask`[src/kernel/scheduler.zig57-141](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L57-L141)
- The round-robin selection logic in `pickNextTask`[src/kernel/scheduler.zig168-189](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L189)

#### [Tasks, Sleep, and Scheduler Configuration](/GlenMeehan/CadenzaOS/6.2-tasks-sleep-and-scheduler-configuration)

Documentation on task implementation and system tuning. Covers:

- The `sleep(ms)` function and the `wake_tick` mechanism [src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)
- Example workloads: `taskA_main` and `taskB_main`[src/kernel/task.zig7-43](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L7-L43)
- Configuration constants in `config.zig` such as `max_tasks` and `default_stack_size`[src/kernel/config.zig132-153](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L132-L153)
- The `USE_SCHEDULER_SHELL` flag which determines if the shell runs as a managed task [src/kernel/config.zig173](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L173-L173)

### Configuration Summary

The scheduler's behavior is governed by parameters defined in the kernel configuration:

| Parameter | Value | Source |
| --- | --- | --- |
| `max_tasks` | 8 | [src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L147-L147) |
| `timeslice_ticks` | 10 | [src/kernel/config.zig144](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L144-L144) |
| `default_stack_size` | 4096 bytes | [src/kernel/config.zig152](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L152-L152) |
| `frequency_hz` | 100 Hz | [src/kernel/config.zig165](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L165-L165) |

Sources: [src/kernel/config.zig132-166](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L132-L166)