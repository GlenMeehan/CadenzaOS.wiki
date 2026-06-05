# Tasks, Sleep, and Scheduler Configuration
Relevant source files
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig)

This page details the implementation of multitasking in CadenzaOS, focusing on the cooperative task definitions in `task.zig`, the tick-based `sleep` mechanism, and the global scheduler configuration parameters defined in `config.zig`.

## Scheduler Configuration

The scheduler's behavior is governed by constants in `src/kernel/config.zig`. These parameters define the limits and performance characteristics of the multitasking system.

| Parameter | Value | Description |
| --- | --- | --- |
| `timeslice_ticks` | 10 | The number of PIT ticks a task executes before a forced context switch [src/kernel/config.zig144](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L144-L144) |
| `max_tasks` | 8 | The maximum number of concurrent task slots in the `Scheduler.tasks` array [src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L147-L147) |
| `default_stack_size` | 4096 | The size in bytes allocated for new dynamic task stacks [src/kernel/config.zig152](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L152-L152) |
| `USE_SCHEDULER_SHELL` | `true` | Flag determining if the shell executes as a managed task [src/kernel/config.zig173](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L173-L173) |
| `frequency_hz` | 100 | The PIT frequency, resulting in a 10ms base tick interval [src/kernel/config.zig165](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L165-L165) |

**Sources:**[src/kernel/config.zig128-173](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L128-L173)

## Task Implementation and Demo Tasks

Tasks in CadenzaOS are defined as functions with the `callconv(.c)` calling convention [src/kernel/task.zig7](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L7-L7) The kernel provides two primary demo tasks, `taskA_main` and `taskB_main`, which provide visual feedback of the scheduler's operation via the VGA text buffer.

### Visual Feedback Mechanism

Both demo tasks use the `draw_counter` function to render a hexadecimal representation of their internal `run_count` to specific positions on the screen [src/kernel/task.zig45-54](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L45-L54)

- **Task A:** Displays at position 1900 and flashes 'A' at position 1919 [src/kernel/task.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L14-L17)
- **Task B:** Displays at position 1980 and flashes 'B' at position 1999 [src/kernel/task.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L34-L37)

### Task Flow Control

Tasks must explicitly enable interrupts using `asm volatile ("sti")` upon entry to ensure the PIT can trigger and allow for preemption/yielding [src/kernel/task.zig8](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L8-L8) While the scheduler supports preemption, tasks frequently call `scheduler.manager.yield()` or `sleep(ms)` to cooperatively relinquish control [src/kernel/task.zig23](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L23-L23)

**Sources:**[src/kernel/task.zig1-54](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L1-L54)

## Sleep and Wake Mechanism

The `sleep(ms)` function provides a non-blocking way for a task to suspend execution for a specific duration. Unlike a busy-wait loop, this mechanism allows other tasks to utilize the CPU.

### Implementation Logic

1. **Tick Calculation:** The requested milliseconds are converted to system ticks based on `config.timer.frequency_hz`[src/kernel/task.zig59-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L59-L60)
2. **State Suspension:** The task's `wake_tick` is set to `current_ticks + ticks_to_wait`, and its `state` is changed to `.Suspended`[src/kernel/task.zig64-65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L64-L65)
3. **Yield Loop:** The task enters a loop, calling `yield()` repeatedly. Because its state is `.Suspended`, the `pickNextTask` logic in the scheduler will skip it [src/kernel/task.zig69-72](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L69-L72)
4. **Wake Up:** During every scheduler tick, `pickNextTask` checks if any `.Suspended` task has reached its `wake_tick`. If so, it transitions back to `.Ready`[src/kernel/scheduler.zig170-176](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L170-L176)

### Sleep Data Flow

The following diagram illustrates the interaction between the task, the sleep function, and the scheduler's state management.

**Task Sleep and Wake Cycle**

```mermaid
sequenceDiagram
    participant T as "Task (taskA_main)"
    participant SL as "task.sleep(ms)"
    participant S as "scheduler.manager"
    participant P as "PIT / IRQ0"
    T->>SL: call sleep(500)
    SL->>S: Set task.state = .Suspended
    SL->>S: Set task.wake_tick = now + 50
    SL->>S: yield()
    S-->>SL: (Other tasks run)
    P->>S: increment ticks
    S->>S: pickNextTask() finds ticks >= wake_tick
    S->>S: Set task.state = .Ready
    SL->>T: return from sleep
```

**Sources:**[src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)[src/kernel/scheduler.zig168-176](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L176)

## Code Entity Map

This diagram maps the high-level multitasking concepts to the specific structs and functions in the CadenzaOS source code.

**Multitasking Entity Mapping**

[Flowchart Diagram]

**Sources:**[src/kernel/config.zig132-153](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L132-L153)[src/kernel/task.zig7-58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L7-L58)[src/kernel/scheduler.zig5-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L40)

## Task State Transitions

Tasks move through various states within the `TaskState` enum during their lifecycle.

| State | Definition | Trigger |
| --- | --- | --- |
| `Ready` | Eligible for execution. | Initialized via `registerStaticTask` or `wake_tick` reached [src/kernel/scheduler.zig93](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L93-L93) |
| `Running` | Currently holding the CPU. | Selected by `pickNextTask`[src/kernel/scheduler.zig61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L61-L61) |
| `Suspended` | Waiting for a timer event. | Triggered by `sleep(ms)`[src/kernel/task.zig65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L65-L65) |
| `Dead` | Task has completed execution. | Not currently used in demo tasks, but available for cleanup [src/kernel/scheduler.zig9](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L9-L9) |

**Sources:**[src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10)[src/kernel/task.zig65-76](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L65-L76)