# CadenzaOS Overview
Relevant source files
<<<<<<<< HEAD:CadenzaOS-Overview.md
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1)
========
- [[04 - README]]
>>>>>>>> 06df2193c97f2a420c7ab0c4c4513699fa51d8aa:01---CadenzaOS-Overview.md
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)

CadenzaOS is a clean-slate operating system built using the Zig programming language, designed with an emphasis on educational architecture, predictive kernel-level interaction, and a custom extent-based filesystem [README.md1-2](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L1-L2) It targets the x86_64 architecture and implements a unique "Conductor-Composer" design pattern to manage system state and user interaction.

The system features a multi-stage bootloader, a cooperative round-robin scheduler, and a human-centric telemetry system that monitors system health and I/O performance in real-time [README.md11-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L11-L17)

### System Design Philosophy

CadenzaOS operates under the **Conductor-Composer** pattern, which bridges the gap between low-level hardware performance and high-level user experience:

- **The Conductor (Kernel State Engine):** Monitors system vitals (CPU cycles, disk latency, command velocity) and manages the system state machine (Optimal, Discordant, or Critical) [README.md12-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L12-L15) It enforces system policies and triggers "cooling periods" if input entropy becomes too high [README.md17-18](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L17-L18)
- **The Composer (Predictive Shell):** A kernel-level shell that utilizes a Markov Chain heuristic engine to learn user command sequences and provide "Ghost-Text" predictions [README.md31-34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L31-L34)

For a deep dive into the state machine and telemetry philosophy, see [Architecture and Design Philosophy](/GlenMeehan/CadenzaOS/1.1-architecture-and-design-philosophy).

### Core Subsystems

The kernel is composed of several tightly integrated subsystems that manage the transition from raw hardware to a functional user environment.

| Subsystem | Key Code Entities | Responsibility |
| --- | --- | --- |
| **Boot & Init** | `boot.asm`, `stage2.asm`, `kernel.zig` | Transition from BIOS to 64-bit Long Mode; hardware discovery. |
| **Memory** | `E820Store`, `FrameAllocator`, `memory.zig` | Physical RAM tracking via bitmaps and higher-half virtual mapping. |
| **Filesystem** | `CodaFs`, `SpaceManager`, `AtaDevice` | Extent-based storage (CodaFS) with write-through integrity. |
| **Scheduler** | `Scheduler`, `TaskContext`, `switch_tasks` | Cooperative multitasking and task lifecycle management. |
| **UI/Shell** | `terminal.zig`, `shell.zig`, `vga.zig` | Predictive input, line editing, and VGA text rendering. |

Sources: [src/kernel/config.zig180-188](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L180-L188)[README.md50-101](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L50-L101)

### System Entity Mapping

The following diagrams illustrate the relationship between high-level system concepts and the specific code entities that implement them.

**Diagram 1: User Interaction to Kernel Execution**
This diagram bridges the "Natural Language" intent of a user to the "Code Entity Space" of the kernel's execution flow.

```mermaid
flowchart TD
    subgraph CodeEntitySpace
        KB["keyboard.zig:handleScancode()"]
        TERM["terminal.zig:processChar()"]
        COMP["shell.zig:run()"]
        COND["conductor.zig:evaluateTempo()"]
        VIT["vitals.zig:Vitals"]
        POLICY["config.zig:current_policy"]
        SYSCALL["syscall.zig:call()"]
        FS["coda_fs.zig:CodaFs"]
    end
    subgraph NaturalLanguageSpace
        UserIntent["'User types a command'"]
        SystemState["'System is lagging'"]
    end
    UserIntent --> KB
    KB --> TERM
    TERM --> COMP
    SystemState --> COND
    COND --> VIT
    VIT --> POLICY
    COMP --> SYSCALL
    SYSCALL --> FS
```

Sources: [src/kernel/shell.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L1-L10)[src/kernel/conductor.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L1-L20)[src/kernel/vitals.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L1-L10)[src/kernel/config.zig109-124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L109-L124)

**Diagram 2: Data Persistence and Storage Layers**
This diagram maps the filesystem abstractions to the underlying hardware drivers.

```mermaid
flowchart LR
    subgraph CodeEntitySpace
        CFS["coda_fs.zig:writeBlocksWithTelemetry()"]
        CSM["coda_sm.zig:SpaceManager"]
        ABD["ata_block_device.zig:AtaBlockDevice"]
        ATA["ata.zig:CMD_WRITE_PIO"]
        SHELL_DF["config.zig:CommandID.DF"]
        CSM_CENSUS["coda_sm.zig:getFreeBlockCount()"]
    end
    subgraph NaturalLanguageSpace
        FileOp["'Save a text file'"]
        DiskMgmt["'Check free space'"]
    end
    FileOp --> CFS
    CFS --> CSM
    CSM --> ABD
    ABD --> ATA
    DiskMgmt --> SHELL_DF
    SHELL_DF --> CSM_CENSUS
```

Sources: [src/kernel/fs/coda_fs.zig1-50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L1-L50)[src/kernel/fs/coda_sm.zig1-30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L1-L30)[src/kernel/drivers/ata.zig1-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L1-L40)[src/kernel/config.zig93](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L93-L93)

### Detailed Documentation Sections

The documentation is organized into the following major areas:

- **[Architecture and Design Philosophy](/GlenMeehan/CadenzaOS/1.1-architecture-and-design-philosophy):** Detailed explanation of the Conductor-Composer pattern, the system state machine (Optimal/Discordant/Critical), and Human-Centric Telemetry.
- **[Build System and Development Setup](/GlenMeehan/CadenzaOS/1.2-build-system-and-development-setup):** Documents the `build.sh` script, toolchain requirements (Zig, NASM), QEMU configuration, and disk image layout.
- **[Boot Process](/GlenMeehan/CadenzaOS/2-boot-process):** The multi-stage journey from the Master Boot Record (`boot.asm`) and `stage2.asm` to the kernel entry point (`kernel.zig`).
- **[Memory Management](/GlenMeehan/CadenzaOS/3-memory-management):** How `E820Store` and `FrameAllocator` manage physical RAM and how `memory.zig` implements the higher-half virtual mapping.
- **[CodaFS Filesystem](/GlenMeehan/CadenzaOS/5-codafs-filesystem):** Technical specifications of the custom extent-based filesystem, including the `SpaceManager` and ATA PIO drivers.
- **[Task Scheduler and Multitasking](/GlenMeehan/CadenzaOS/6-task-scheduler-and-multitasking):** The implementation of the cooperative round-robin scheduler, context switching, and task lifecycle.
- **[Shell and User Interface](/GlenMeehan/CadenzaOS/7-shell-and-user-interface):** Documentation for the predictive `Composer` shell, the Markov-chain suggestion engine, and VGA text rendering.
- **[Telemetry, Syscall Gateway, and System Policies](/GlenMeehan/CadenzaOS/8-telemetry-syscall-gateway-and-system-policies):** How `vitals.zig` and `conductor.zig` enforce system-wide behavior based on performance data and `SystemPolicy` presets.

Sources: [README.md50-101](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/README.md?plain=1#L50-L101)[src/kernel/config.zig1-191](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L1-L191)