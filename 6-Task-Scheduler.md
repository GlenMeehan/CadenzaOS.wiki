# Task Scheduler
Relevant source files
- [GOVERNANCE.md](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/GOVERNANCE.md?plain=1)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/task.zig)

The CadenzaOS Task Scheduler is a preemptive, round-robin multitasking engine designed for x86_64 long mode. It manages the execution of multiple independent tasks by intercepting the Programmable Interval Timer (PIT) interrupt to perform context switches. The system splits responsibilities between low-level assembly stubs for register preservation and high-level Zig logic for task state management and selection.

### Core Architecture Overview

The scheduler is centered around the `Scheduler` struct [src/kernel/scheduler.zig54-61](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L54-L61) which maintains an array of `Task` slots. It utilizes a preemptive model where every timer tick (IRQ0) provides an opportunity to suspend the currently `Running` task and resume the next `Ready` task in the timeline.

#### Task Entities and State

Each task is represented by a `Task` struct [src/kernel/scheduler.zig44-52](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L44-L52) which tracks:

- **`stack_ptr`**: The location of the saved CPU state (registers) on the task's private stack [src/kernel/scheduler.zig46](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L46-L46)
- **`state`**: One of `Ready`, `Running`, `Suspended`, or `Dead`[src/kernel/scheduler.zig11-16](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L11-L16)
- **`wake_tick`**: Used for time-based blocking (e.g., sleeping) [src/kernel/scheduler.zig48](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L48-L48)
- **`stack_mem`**: Optional slice tracking dynamically allocated stack memory for cleanup [src/kernel/scheduler.zig49](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L49-L49)

### Context Switching Logic

Context switching in CadenzaOS is "preemptive," meaning the kernel forcibly interrupts a task to switch to another. This is achieved through a handshake between the assembly entry point and the Zig handler.

1. **Assembly Entry**: `irq0_stub` in `irq_stubs.asm` manually pushes all general-purpose registers onto the current task's stack.
2. **State Save**: The resulting stack pointer is passed to `preempt_handler` via the `rdi` register.
3. **Task Selection**: The scheduler picks the next task via `pickNextTask`[src/kernel/scheduler.zig170-194](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L170-L194) and returns its new `stack_ptr`.
4. **State Restore**: The assembly stub sets `rsp` to the returned pointer and pops the registers, followed by an `iretq` to resume execution.

For a deep dive into the register layouts and the interrupt frame, see **[Context Switching and the irq0_stub](/GlenMeehan/CadenzaOS/6.1-context-switching-and-the-irq0_stub)**.

### Scheduler Integration Diagram

The following diagram illustrates how the hardware timer triggers the transition from a running task through the assembly stubs into the Zig scheduler logic.

**Scheduler Execution Flow**

```mermaid
flowchart TD
    subgraph subGraph3 ["Code Entity Space (Zig)"]
        PH["preempt_handler()"]
        PM["scheduler.manager.pickNextTask()"]
        subgraph subGraph2 ["Task Lifecycle"]
            T1["TaskState.Running"]
            T2["TaskState.Ready"]
            T3["TaskState.Suspended"]
        end
    end
    subgraph subGraph1 ["Assembly Space (irq_stubs.asm)"]
        Stub["irq0_stub"]
        Push["push r15...rax (Save Context)"]
        Pop["pop rax...r15 (Load Context)"]
        IRETQ["iretq (Resume Task)"]
    end
    subgraph subGraph0 ["Hardware Space"]
        PIT["PIT (Timer)"]
        IDT["IDT Entry 32"]
    end
    PIT --> IDT
    IDT --> Stub
    Stub --> Push
    Pop --> IRETQ
    Push --> PH
    PH --> PM
    PM --> Pop
    PM -.-> T1
    PM -.-> T2
```

Sources: [src/kernel/scheduler.zig170-194](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L170-L194)[src/kernel/scheduler.zig204-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L204-L212)

### Task Lifecycle and Management

Tasks can be registered in several ways:

1. **Current Thread**: `registerCurrentThreadAsTask` converts the initial boot thread (the shell) into a managed task [src/kernel/scheduler.zig77-83](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L77-L83)
2. **Dynamic**: `registerDynamicTask` allocates a 8KiB stack (2 frames) from the physical bitmap via `bm.allocContiguous(2)`[src/kernel/scheduler.zig107](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L107-L107) maps it to virtual memory using `memory.physToVirt()`[src/kernel/scheduler.zig108](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L108-L108) and primes it with an `InterruptContext`[src/kernel/scheduler.zig117](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L117-L117)

The scheduler uses a simple Round-Robin algorithm within `pickNextTask`[src/kernel/scheduler.zig181-190](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L181-L190) It also handles task synchronization, such as waking up `Suspended` tasks when the system `ticks` count exceeds the task's `wake_tick`[src/kernel/scheduler.zig172-178](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L172-L178) Demo tasks like `taskA_main` and `taskB_main` in `task.zig` demonstrate independent execution loops that flash characters on the VGA buffer [src/kernel/task.zig9-45](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/task.zig#L9-L45)

For details on stack priming, task registration, and the sleep mechanism, see **[Task Lifecycle: Registration, Priming, and Round-Robin](/GlenMeehan/CadenzaOS/6.2-task-lifecycle:-registration-priming-and-round-robin)**.

### Data Structures

The scheduler relies on the `InterruptContext` to ensure the stack layout matches what the CPU and assembly stubs expect during a switch.

| Structure | Purpose | File |
| --- | --- | --- |
| `InterruptContext` | Layout of all registers (RAX-R15) plus the hardware IRET frame (RIP, CS, RFLAGS, RSP, SS). | [src/kernel/scheduler.zig29-42](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L29-L42) |
| `Task` | Container for task metadata, ID, and stack pointer. | [src/kernel/scheduler.zig44-52](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L44-L52) |
| `TaskState` | Enum defining the current execution status of a task. | [src/kernel/scheduler.zig11-16](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L11-L16) |

**Task State Transition**

```mermaid
stateDiagram-v2
```

Sources: [src/kernel/scheduler.zig11-16](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L11-L16)[src/kernel/scheduler.zig170-194](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L170-L194)[src/kernel/task.zig97-103](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/task.zig#L97-L103)

### Child Pages

- **[Context Switching and the irq0_stub](/GlenMeehan/CadenzaOS/6.1-context-switching-and-the-irq0_stub)**: Technical details on the assembly-to-Zig transition, `InterruptContext` alignment, and the `iretq` mechanism.
- **[Task Lifecycle: Registration, Priming, and Round-Robin](/GlenMeehan/CadenzaOS/6.2-task-lifecycle:-registration-priming-and-round-robin)**: Detailed explanation of how tasks are created, how their stacks are "primed" with fake initial contexts, and the logic for choosing the next task.