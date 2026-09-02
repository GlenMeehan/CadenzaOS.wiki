# Glossary
Relevant source files
- [GOVERNANCE.md](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/GOVERNANCE.md?plain=1)
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1)
- [build.sh](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/build.sh)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vitals.zig)

This glossary defines the technical terminology, domain-specific concepts, and architectural components unique to **CadenzaOS**. Each entry maps high-level descriptions to their specific implementation in the Zig and Assembly source code.

## System Overview: Natural Language to Code Mapping

The following diagram bridges the conceptual "Natural Language Space" of operating system design to the specific "Code Entity Space" of the CadenzaOS repository.

**Diagram: System Entity Mapping**

```mermaid
flowchart LR
    M["vitals.zig"]
    N["coda_sm.zig"]
    O["InterruptContext"]
    subgraph CodeEntitySpace
        E["conductor.zig"]
        F["syscall.zig"]
        G["coda_fs.zig"]
        H["ata_block_device.zig"]
        I["scheduler.zig"]
        J["task.zig"]
        K["shell.zig"]
        L["terminal.zig"]
    end
    subgraph NaturalLanguageSpace
        A["TheBrain/Heuristics"]
        B["StorageHierarchy"]
        C["ProcessManagement"]
        D["UserInteraction"]
    end
    A --> E
    A --> F
    B --> G
    B --> H
    C --> I
    C --> J
    D --> K
    D --> L
    E --> M
    G --> N
    I --> O
    K --> L
```

**Sources:**[src/kernel/conductor.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L1-L20)[src/kernel/fs/coda_fs.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L1-L15)[src/kernel/scheduler.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L1-L15)[src/kernel/shell.zig1-30](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L1-L30)

---

## Terminology

### A

- **ADMIN (Policy):** A `SystemPolicy` mode that enforces maximum safety. It triggers 5-second command velocity locks and requires explicit confirmation for detected anomalies [src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L109-L118)
- **Anomaly Detection:** A heuristic check in `syscall.zig` comparing the current Markov transition weight against the `top_score` in a row. If the "surprise" value (top - current) exceeds 100 and the current score is low (< 40), an anomaly is flagged [src/kernel/syscall.zig41-60](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/syscall.zig#L41-L60)
- **ATA PIO:** The disk driver implementation using Programmed I/O to communicate with IDE/ATA controllers via LBA28 [src/kernel/drivers/ata.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L1-L10)

### C

- **Canvas Mode:** A terminal rendering state where the input line and "ghost text" predictions are drawn directly to a specific VGA row using `redrawLine()`. It is disabled if the input wraps beyond a single row [src/kernel/terminal.zig78-84](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L78-L84)
- **CodaFS:** The custom, extent-based filesystem of CadenzaOS. It features a policy-aware superblock and a synchronous, non-buffered I/O model [src/kernel/fs/coda_fs.zig3-13](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L3-L13)
- **Conductor:** The system state monitor that evaluates "Tempo" (I/O latency) and transitions the system between `Optimal`, `Discordant`, and `Critical` states [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L19-L23)
- **Critical (State):** A `ConductorState` triggered when disk latency exceeds `CRITICAL_THRESHOLD` (50M cycles). It forces the system into `ADMIN` policy [src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L53-L63)

### D

- **Discordant (State):** A `ConductorState` triggered when latency exceeds `DISCORDANCE_THRESHOLD` (10M cycles), causing the system to defer non-essential disk writes like Markov Brain synchronization [src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L64-L69)

### E

- **Extent:** A contiguous range of disk blocks defined by a `start_block` and `block_count`. Used by `CodaFS` for file and directory storage to minimize fragmentation [src/kernel/fs/coda_fs.zig21-22](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L21-L22)

### G

- **Ghost Text:** Predictive command suggestions rendered in a dimmed color (usually grey) ahead of the cursor in the shell, provided by the Markov habit engine [src/kernel/terminal.zig127-131](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L127-L131)

### I

- **InterruptContext:** A packed struct representing the stack frame during a hardware interrupt. It includes both registers pushed by `irq_stubs.asm` and the hardware frame (RIP, CS, RFLAGS, RSP, SS) pushed by the CPU [src/kernel/scheduler.zig29-42](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L29-L42)

### M

- **Markov Habit Engine:** A 32x32 transition table of `u16` weights stored in `conductor.zig`. It records sequences of `CommandID` to predict future user input [src/kernel/conductor.zig13-16](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L13-L16)

### P

- **PIT (Programmable Interval Timer):** Hardware timer configured to 100Hz (10ms per tick) to drive the system clock and preemptive scheduler [src/kernel/config.zig160-165](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L160-L165)
- **Preemption:** The act of the kernel forcibly interrupting a running task to switch context. This is handled by `irq0_stub` in assembly, which captures the current stack pointer and passes it to the scheduler [src/kernel/kernel.zig52-54](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L52-L54)

### S

- **Space Manager (SM):** The component of `CodaFS` responsible for tracking free and allocated disk extents using an in-memory list [src/kernel/fs/coda_fs.zig22-25](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L22-L25)
- **Superblock:** The first block of a `CodaFS` partition containing filesystem metadata, including the `CODA_MAGIC` signature, the `SystemPolicy`, and pointers to the Space Manager [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L67-L86)

### V

- **Vitals:** Lightweight runtime metrics (e.g., `total_cycles`, `last_read_latency`) captured using the `rdtsc` instruction [src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vitals.zig#L14-L26)

---

## Architectural Data Flow

The following diagram illustrates how a hardware interrupt (IRQ0) triggers a transition from a running task to the scheduler's logic, and finally back to a new task.

**Diagram: Context Switch Data Flow**

```mermaid
sequenceDiagram
    participant CPU as "CPUHardware"
    participant ASM as "irq_stubs.asm(irq0_stub)"
    participant HAND as "irupts.zig(irq0_handler)"
    participant SCHED as "scheduler.zig(pickNextTask)"
    participant TASK as "NextTaskStack"
    CPU->>ASM: Hardware Interrupt (Pushes SS, RSP, RFLAGS, CS, RIP)
    ASM->>ASM: PUSH registers (rax down to r15)
    ASM->>HAND: call irq0_handler()
    HAND->>HAND: Increment global ticks
    ASM->>SCHED: Select next task index
    SCHED-->>ASM: return next_task->stack_ptr
    ASM->>ASM: mov rsp, rax (Switch Stacks)
    ASM->>ASM: POP registers (Pop r15-rax from NEW stack)
    ASM->>CPU: iretq (Resumes execution at NEW RIP)
```

**Sources:**[src/kernel/scheduler.zig29-42](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L29-L42)[src/kernel/kernel.zig168-172](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L168-L172)[src/kernel/scheduler.zig170-193](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L170-L193)

---

## Core Component Summary

| Component | Primary File | Key Functions/Structs | Role |
| --- | --- | --- | --- |
| **Scheduler** | `scheduler.zig` | `registerDynamicTask`, `TaskState`, `pickNextTask` | Manages round-robin task switching and lifecycle [src/kernel/scheduler.zig54-73](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L54-L73) |
| **Filesystem** | `coda_fs.zig` | `mount`, `mkfs`, `Superblock` | Implements on-disk structure and block I/O [src/kernel/fs/coda_fs.zig110-155](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L110-L155) |
| **Conductor** | `conductor.zig` | `evaluateTempo`, `decayHabits` | Monitors system health and manages Markov weights [src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L50-L83) |
| **Terminal** | `terminal.zig` | `processChar`, `redrawLine` | Handles line editing, history, and ghost text [src/kernel/kernel.zig33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L33-L33) |
| **Syscall** | `syscall.zig` | `call`, `RECORD_HABIT` | Gateway for user-space to kernel-space requests [src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/syscall.zig#L14-L63) |
| **Shell** | `shell.zig` | `run`, `execute`, `CommandID` | Command interpreter and behavioral tracking entry point [src/kernel/shell.zig1-130](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L1-L130) |
| **Vitals** | `vitals.zig` | `update`, `current_vitals` | Real-time cycle counting and latency measurement [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vitals.zig#L37-L55) |

**Sources:**[src/kernel/scheduler.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L1-L15)[src/kernel/fs/coda_fs.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L1-L20)[src/kernel/conductor.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/conductor.zig#L1-L10)[src/kernel/syscall.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/syscall.zig#L1-L12)[src/kernel/shell.zig1-130](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L1-L130)[src/kernel/vitals.zig1-33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vitals.zig#L1-L33)