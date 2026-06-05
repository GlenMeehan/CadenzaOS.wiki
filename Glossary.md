# Glossary
Relevant source files
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/README.md?plain=1)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig)
- [src/kernel/drivers/ata.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/ata.zig)
- [src/kernel/fs/ata_block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/ata_block_device.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)
- [src/kernel/task.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig)
- [src/kernel/terminal.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/terminal.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig)

This page provides a comprehensive reference for CadenzaOS-specific terminology, architectural patterns, and domain concepts. It serves as a bridge between the high-level design philosophy and the underlying Zig implementation.

## 1. The Conductor-Composer Pattern

CadenzaOS is designed around a musical metaphor for system management and user interaction.

### The Conductor (System State & Telemetry)

The **Conductor** is the central telemetry and policy enforcement engine. It monitors hardware performance and user behavior to shift the system between three primary states.

- **Optimal**: Standard operation; low latency, rhythmic input.
- **Discordant**: Triggered when disk I/O latency exceeds `DISCORDANCE_THRESHOLD` (10M cycles).
- **Critical**: Triggered when latency exceeds `CRITICAL_THRESHOLD` (50M cycles).

The Conductor evaluates the system "Tempo" using `rdtsc` to measure CPU cycles during block I/O.

- **Implementation**: [src/kernel/conductor.zig1-50](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L1-L50)
- **Key Function**: `evaluateTempo()` updates the `ConductorState` based on `vitals.current_vitals.last_read_latency`.

### The Composer (Predictive Shell)

The **Composer** refers to the kernel-level shell (`shell.zig`) and its predictive input engine. It "composes" suggestions based on user history using a Markov Chain.

- **Implementation**: [src/kernel/shell.zig1-100](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L1-L100)
- **Key Concept**: **Ghost Text**. Non-committal suggestions rendered in a dimmed color (VGA attribute 0x08) ahead of the cursor.

### Telemetry Data Flow

The following diagram illustrates how raw hardware metrics are transformed into system states.

**Diagram: Telemetry to State Transition**

```

```

**Sources**: [src/kernel/vitals.zig14-55](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L14-L55)[src/kernel/conductor.zig10-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L10-L40)[src/kernel/config.zig109-125](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L109-L125)

---

## 2. CodaFS Domain Terms

### Extent

A contiguous range of disk blocks defined by a starting Logical Block Address (LBA) and a count. Unlike block-map filesystems, CodaFS uses extents to minimize metadata overhead.

- **Code Pointer**: `Extent` struct in [src/kernel/fs/coda_sm.zig36-39](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L36-L39)

### Space Manager (SM)

The subsystem responsible for tracking free and allocated extents. It uses a "first-fit" allocation strategy.

- **Implementation**: [src/kernel/fs/coda_sm.zig62-170](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L62-L170)
- **On-Disk Signature**: `SM_MAGIC` (`0x434F44415F534D31`) [src/kernel/fs/coda_sm.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L29-L29)

### Superblock

The root metadata block of a CodaFS partition. It contains the filesystem magic number, version, and pointers to the Space Manager and Root Directory.

- **Code Pointer**: `Superblock` struct in [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L67-L86)

### Block Device Interface

A standardized interface (`BlockDevice`) that abstracts physical storage (ATA PIO) or memory-backed storage (RAMDisk).

- **Interface Definition**: [src/kernel/fs/block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/block_device.zig)
- **ATA Implementation**: [src/kernel/drivers/ata.zig64-142](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/ata.zig#L64-L142)

---

## 3. Multitasking & Scheduling

### Task Context

A `packed struct` representing the CPU register state (rax, rbx, rip, etc.) saved on a task's stack during a context switch.

- **Implementation**: [src/kernel/scheduler.zig14-24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L14-L24)

### Round-Robin Scheduler

The `Scheduler` manages a fixed array of task slots. It cycles through tasks, skipping those in the `Suspended` or `Dead` state.

- **Key Function**: `pickNextTask()` in [src/kernel/scheduler.zig168-189](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L168-L189)
- **Yielding**: Tasks voluntarily give up control via `scheduler.manager.yield()`, which calls the assembly routine `switch_tasks`.

### Task States

| State | Description |
| --- | --- |
| `Ready` | Eligible to be picked by the scheduler. |
| `Running` | Currently executing on the CPU. |
| `Suspended` | Waiting for a timer (`wake_tick`) or I/O. |
| `Dead` | Task has finished and is awaiting cleanup. |

**Sources**: [src/kernel/scheduler.zig5-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/scheduler.zig#L5-L10)[src/kernel/task.zig58-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/task.zig#L58-L77)

---

## 4. Input & Terminal Subsystems

### Canvas Mode vs. Stream Mode

The Terminal line editor operates in two distinct rendering modes:

- **Canvas Mode**: Used for single-line editing where ghost text and predictive completions are active. It redraws the entire line on every keystroke. [src/kernel/terminal.zig78-84](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/terminal.zig#L78-L84)
- **Stream Mode**: Used when the input buffer exceeds a single row. Ghost text is disabled, and the system relies on standard VGA scrolling. [src/kernel/terminal.zig86-88](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/terminal.zig#L86-L88)

### Markov Brain

The prediction engine inside the shell. It maintains a `transition_table` of weights between `CommandID`s.

- **Implementation**: [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig)
- **Syscall**: `RECORD_HABIT` allows the shell to increment weights in the transition table when a command is successfully executed. [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)

---

## 5. System Mapping: Code to Concept

The following diagram maps high-level user actions to the specific code entities that handle them.

**Diagram: Command Execution Flow**

[Flowchart Diagram]

**Sources**: [src/kernel/irupts.zig70-84](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L70-L84)[src/kernel/terminal.zig94-133](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/terminal.zig#L94-L133)[src/kernel/shell.zig129-159](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L129-L159)[src/kernel/drivers/ata.zig147-180](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/ata.zig#L147-L180)

---

## 6. Abbreviations & Jargon

| Term | Full Name | Definition |
| --- | --- | --- |
| **LBA** | Logical Block Address | A simple linear addressing scheme for disk blocks. |
| **PIT** | Programmable Interval Timer | Hardware chip (Intel 8253/8254) used for system ticks (100Hz). [src/kernel/irupts.zig96-107](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L96-L107) |
| **PIC** | Programmable Interrupt Controller | Manages hardware IRQs (Keyboard, Timer, Mouse). [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig) |
| **EOI** | End of Interrupt | A signal sent to the PIC to indicate an interrupt handler has finished. [src/kernel/irupts.zig63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L63-L63) |
| **Ghost Text** | N/A | Grayed-out text in the shell suggesting the next likely command. |
| **Entropy** | Velocity Entropy | A measure of how fast a user is typing; used to detect "mashing" or automated attacks. [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig) |

**Sources**: [src/kernel/config.zig160-166](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L160-L166)[src/kernel/irupts.zig27-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L27-L64)[src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig)