# Tasks, Sleep, and Scheduler Configuration
Relevant source files
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig)

This page details the implementation of multitasking in CadenzaOS, focusing on the cooperative task definitions in `task.zig`, the `sleep` mechanism, and the global scheduler configuration parameters defined in `config.zig`.

## Scheduler Configuration

The scheduler's behavior is governed by constants in `src/kernel/config.zig`. These parameters define the limits and performance characteristics of the multitasking system.

| Parameter | Value | Description |
| --- | --- | --- |
| `timeslice_ticks` | 10 | The number of PIT ticks a task executes before a forced context switch [src/kernel/config.zig144](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L144-L144) |
| `max_tasks` | 8 | The maximum number of concurrent task slots in the scheduler [src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L147-L147) |
| `default_stack_size` | 4096 | The size in bytes allocated for new dynamic task stacks [src/kernel/config.zig152](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L152-L152) |
| `USE_SCHEDULER_SHELL` | `true` | Flag determining if the shell executes as a managed task [src/kernel/config.zig173](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L173-L173) |
| `frequency_hz` | 100 | The PIT frequency, resulting in a 10ms base tick interval [src/kernel/config.zig165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L165-L165) |

**Sources:**[src/kernel/config.zig128-173](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L128-L173)

## Task Implementation and Demo Tasks

Tasks in CadenzaOS are defined as functions with the `callconv(.c)` calling convention [src/kernel/task.zig7](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L7-L7) The kernel provides two primary demo tasks, `taskA_main` and `taskB_main`, which provide visual feedback of the scheduler's operation via the VGA text buffer.

### Visual Feedback Mechanism

Both demo tasks use the `draw_counter` function to render a hexadecimal representation of their internal `run_count` to specific positions on the screen [src/kernel/task.zig45-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L45-L54)

- **Task A:** Displays at position 1900 and flashes 'A' at position 1919 [src/kernel/task.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L14-L17)
- **Task B:** Displays at position 1980 and flashes 'B' at position 1999 [src/kernel/task.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L34-L37)

### Task Flow Control

Tasks must explicitly enable interrupts using `asm volatile ("sti")` upon entry to ensure the PIT can trigger and allow for preemption/yielding [src/kernel/task.zig8](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L8-L8) While the scheduler supports yielding, tasks frequently call `sleep(ms)` to introduce timed delays [src/kernel/task.zig18](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L18-L18)

**Sources:**[src/kernel/task.zig1-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L1-L54)

## Sleep Mechanism

The `sleep(ms)` function provides a calibrated delay loop for tasks. In the current implementation, it uses a software-based delay rather than a scheduler-managed suspension.

### Implementation Logic

The current implementation of `sleep` in `task.zig` uses a calibrated busy-wait loop [src/kernel/task.zig58-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L58-L66)

1. **Target Calculation:** The requested milliseconds are multiplied by a calibration constant (10,000) to determine the loop iterations [src/kernel/task.zig62](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L62-L62)
2. **NOP Loop:** The function executes `asm volatile ("nop")` in a loop until the target iteration count is reached [src/kernel/task.zig63-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L63-L65)

### Task Execution Flow

The following diagram illustrates the interaction between the demo tasks and the sleep function within the scheduler's context.

**Task Sleep and Yield Cycle**

**Sources:**[src/kernel/task.zig7-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L7-L25)[src/kernel/task.zig58-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L58-L66)

## Code Entity Map

This diagram maps the high-level multitasking concepts to the specific structs and functions in the CadenzaOS source code.

**Multitasking Entity Mapping**

**Sources:**[src/kernel/config.zig132-166](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L132-L166)[src/kernel/task.zig1-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L1-L66)[src/kernel/scheduler.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L1-L10)

## Task State and Configuration Summary

The scheduler manages tasks based on the configuration defined in `config.zig`.

| Concept | Code Entity | Purpose |
| --- | --- | --- |
| **Task Limit** | `config.scheduler.max_tasks` | Defines the static array size for task management [src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L147-L147) |
| **Stack Size** | `config.scheduler.default_stack_size` | Memory allocated for each task's execution context [src/kernel/config.zig152](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L152-L152) |
| **Timer** | `config.timer.frequency_hz` | Determines the resolution of the system clock [src/kernel/config.zig165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L165-L165) |
| **Shell Mode** | `config.USE_SCHEDULER_SHELL` | Toggles between direct shell execution and task-based shell execution [src/kernel/config.zig173](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L173-L173) |

**Sources:**[src/kernel/config.zig132-173](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L132-L173)[src/kernel/task.zig7-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/task.zig#L7-L43)