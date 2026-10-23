# 03 - Glossary
Relevant source files
- [04 - README.md](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

This page provides a comprehensive reference for CadenzaOS-specific terminology, architectural patterns, and domain concepts. It serves as a bridge between the high-level design philosophy and the underlying Zig implementation.

## 1. The Conductor-Composer Pattern

CadenzaOS is designed around a musical metaphor for system management and user interaction.

### The Conductor (System State & Telemetry)

The **Conductor** is the central telemetry and policy enforcement engine. It monitors hardware performance and user behavior to shift the system between three primary states.

- **Optimal**: Standard operation; low latency, rhythmic input.
- **Discordant**: Triggered when disk I/O latency exceeds `DISCORDANCE_THRESHOLD` (10M cycles). Deferring non-essential writes (like Brain sync) occurs here. [src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L64-L69)
- **Critical**: Triggered when latency exceeds `CRITICAL_THRESHOLD` (50M cycles). This forces the `SystemPolicy` to `.ADMIN` to ensure stability. [src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L53-L63)

The Conductor evaluates the system "Tempo" using `rdtsc` to measure CPU cycles during block I/O.

- **Implementation**: [src/kernel/conductor.zig1-100](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L1-L100)
- **Key Function**: `evaluateTempo()` updates the `ConductorState` based on `vitals.current_vitals.last_read_latency`. [src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)

### The Composer (Predictive Shell)

The **Composer** refers to the kernel-level shell (`shell.zig`) and its predictive input engine. It "composes" suggestions based on user history using a Markov Chain.

- **Implementation**: [src/kernel/shell.zig1-128](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L1-L128)
- **Key Concept**: **Ghost Text**. Non-committal suggestions rendered in a dimmed color ahead of the cursor to assist command entry.

### Telemetry Data Flow

The following diagram illustrates how raw hardware metrics are transformed into system states.

**Diagram: Telemetry to State Transition**

```

```

**Sources**: [src/kernel/vitals.zig14-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L55)[src/kernel/conductor.zig10-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L10-L40)[src/kernel/config.zig105-125](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L105-L125)

---

## 2. CodaFS Domain Terms

### Extent

A contiguous range of disk blocks defined by a starting Logical Block Address (LBA) and a count. Unlike block-map filesystems, CodaFS uses extents to minimize metadata overhead and track free space efficiently. [src/kernel/fs/coda_fs.zig21-22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L21-L22)

- **Code Pointer**: `Extent` struct in [src/kernel/fs/coda_sm.zig36-39](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L36-L39)

### Space Manager (SM)

The subsystem responsible for tracking free and allocated extents. It uses an `ArrayListUnmanaged` of extents to perform a real-time census of the disk.

- **Implementation**: [src/kernel/fs/coda_sm.zig62-170](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L62-L170)
- **On-Disk Signature**: `SM_MAGIC` (`0x434F44415F534D31`) [src/kernel/fs/coda_sm.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L29-L29)

### Superblock

The root metadata block of a CodaFS partition. It contains the filesystem magic number, version, and the `SystemPolicy` (Admin, Dev, Gaming) which dictates Conductor behavior.

- **Code Pointer**: `Superblock` struct in [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L67-L86)

### Block Device Interface

A standardized interface (`BlockDevice`) that abstracts physical storage (ATA PIO) or memory-backed storage (RAMDisk).

- **Interface Definition**: [src/kernel/fs/block_device.zig1-30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L1-L30)
- **ATA Implementation**: [src/kernel/drivers/ata.zig64-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L64-L142)

---

## 3. Multitasking & Scheduling

### Task Context

A `packed struct` representing the CPU register state saved on a task's stack. CadenzaOS distinguishes between cooperative and preemptive contexts.

- **Cooperative**: `TaskContext`[src/kernel/scheduler.zig15-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L15-L21)
- **Preemptive**: `InterruptContext` (includes hardware IRETQ frame) [src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38)

### Round-Robin Scheduler

The `Scheduler` manages a fixed array of task slots (`max_tasks=8`). It cycles through tasks using a 100Hz PIT tick.

- **Implementation**: [src/kernel/scheduler.zig48-67](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L48-L67)
- **Key Function**: `registerDynamicTask()` allocates a frame for the stack and initializes the `InterruptContext`. [src/kernel/scheduler.zig126-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L126-L177)

### Task States

| State | Description |
| --- | --- |
| `Ready` | Eligible to be picked by the scheduler. |
| `Running` | Currently executing on the CPU. |
| `Suspended` | Waiting for a timer (`wake_tick`) or I/O. |
| `Dead` | Task has finished and is awaiting cleanup. |

**Sources**: [src/kernel/scheduler.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L7-L12)[src/kernel/config.zig132-153](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L132-L153)

---

## 4. Input & Terminal Subsystems

### Canvas Mode vs. Stream Mode

The Terminal line editor operates in two distinct rendering modes:

- **Canvas Mode**: Redraws the entire line on every keystroke to support ghost text and predictive completions. [src/kernel/terminal.zig78-84](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L78-L84)
- **Stream Mode**: Standard terminal behavior for multi-line output where predictive text is disabled. [src/kernel/terminal.zig86-88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L86-L88)

### Markov Brain

The prediction engine inside the shell. It maintains a 32x32 `transition_table` of `u16` weights between `CommandID`s.

- **Implementation**: [src/kernel/conductor.zig11-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L11-L16)
- **Syscall**: `RECORD_HABIT` (ID 2) increments weights by 10 and detects "Surprise" (anomalies) if the sequence deviates significantly from the top-weighted habit. [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61)

---

## 5. System Mapping: Code to Concept

The following diagram maps high-level user actions to the specific code entities that handle them.

**Diagram: Command Execution Flow**

```mermaid
flowchart LR
    subgraph subGraph3 ["Hardware Layer"]
        ATA["ata.zig: writeBlocks"]
    end
    subgraph subGraph2 ["Execution Logic"]
        P["shell.zig: parseArgs"]
        E["shell.zig: execute"]
        V["vitals.zig: update"]
        FS["coda_fs.zig: writeBlocksWithTelemetry"]
    end
    subgraph subGraph1 ["Terminal Subsystem"]
        KB["irq1_handler"]
        T["terminal.zig: processChar"]
        S["shell.zig: run"]
    end
    subgraph subGraph0 ["User Interaction"]
        U["Keyboard Input"]
        K["irq1_stub (asm)"]
    end
    U --> K
    K --> KB
    KB --> T
    T --> S
    S --> P
    P --> E
    E --> V
    E --> FS
    FS --> ATA
```

**Sources**: [src/kernel/interrupts/irq_stubs.asm134-138](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L134-L138)[src/kernel/irupts.zig70-84](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L70-L84)[src/kernel/shell.zig134-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L134-L164)[src/kernel/fs/coda_fs.zig336-360](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L336-L360)

---

## 6. Abbreviations & Jargon

| Term | Full Name | Definition |
| --- | --- | --- |
| **LBA** | Logical Block Address | Linear addressing scheme for disk blocks. [src/kernel/config.zig30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L30-L30) |
| **PIT** | Programmable Interval Timer | Hardware chip (Intel 8254) providing the 100Hz system "tick" (10ms). [src/kernel/config.zig165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L165-L165) |
| **PIC** | Programmable Interrupt Controller | Manages hardware IRQs (Keyboard=1, Timer=0, Mouse=12). [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig) |
| **EOI** | End of Interrupt | Signal sent to the PIC to allow subsequent interrupts. [src/kernel/irupts.zig63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L63-L63) |
| **Ghost Text** | N/A | Dimmed text suggesting the next likely command based on the Markov Brain. |
| **Entropy** | Velocity Entropy | Measure of command input speed; delta < 25 ticks triggers policy-based cooling. |
| **Vitals** | Kernel Metrics | Struct containing `disk_cycles` and `last_read_latency`. [src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L26) |

**Sources**: [src/kernel/config.zig160-166](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L160-L166)[src/kernel/irupts.zig27-64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L27-L64)[src/kernel/vitals.zig30-33](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L30-L33)