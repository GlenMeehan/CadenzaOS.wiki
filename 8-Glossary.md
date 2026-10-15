# Glossary
Relevant source files

- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1)
- [linker.ld](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/linker.ld)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm)

## Purpose and Scope

This section defines CadenzaOS-specific terms, architectural concepts, and low-level constructs used throughout the codebase. Each entry details the core implementation mechanics, data structures, and precise file citations to bridge high-level system nomenclature with concrete code entities.

---

## Core System Terms & Code Entities

### CodaFS

An extent-based filesystem designed for CadenzaOS, featuring an on-disk superblock, extent allocation via `SpaceManager`, and telemetry hooks [src/kernel/fs/coda_fs.zig#1-12](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L1-L12) It supports directory hierarchies and direct sector read/write-through operations [README.md#47-50](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L47-L50)

- Code Pointers: `src/kernel/fs/coda_fs.zig` (`CodaFs`, `Superblock`), `src/kernel/fs/coda_file.zig`.
- Sources: `src/kernel/fs/coda_fs.zig:1-12`, `README.md:47-50`

### Conductor

A kernel-level behavioral state machine that monitors system metrics (command velocity, I/O latency, and system rhythm), transitioning between `Optimal`, `Discordant`, and `Critical` states to drive adaptive policy enforcement [README.md#23](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L23-L23)

- Code Pointers: `src/kernel/config.zig` (`SystemPolicy`) [src/kernel/config.zig#124-140](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L124-L140)`src/kernel/fs/coda_fs.zig` (`SystemPolicy`) [src/kernel/fs/coda_fs.zig#49-51](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L49-L51)
- Sources: `README.md:23`, `src/kernel/config.zig:124-140`, `src/kernel/fs/coda_fs.zig:49-51`

### Composer

A Markov chain prediction engine that models user command sequences to provide predictive text completion and identify behavioral anomalies [README.md#24](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L24-L24) It persists transition tables to `/sys/composer.dat`[README.md#53](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L53-L53)

- Code Pointers: `src/kernel/composer.zig` (inferred from subsystem design docs).
- Sources: `README.md:24`, `README.md:53`

### Ghost Text

Predictive command-line completion rendered ahead of the user's cursor in the terminal interface, generated in real-time by the `Composer` engine's Markov probability tables [README.md#53](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L53-L53)

- Code Pointers: `src/kernel/terminal.zig`.
- Sources: `README.md:53`

### CDZP

The binary executable format used for external programs in CadenzaOS. Each program begins with a 16-byte header containing a magic number, version, entry offset, and image size, validated by the kernel prior to execution [README.md#61](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L61-L61)

- Code Pointers: `src/kernel/binfmt.zig`.
- Sources: `README.md:61`

### LBA (Logical Block Address)

The addressing scheme used to locate disk sectors. CadenzaOS defines specific LBA anchors for partition boundaries, the superblock, and app staging areas [src/kernel/config.zig#30-61](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L30-L61)

- Code Pointers: `src/kernel/config.zig` (`PARTITION_START_LBA`, `APP_LBA_START`, `SB_LBA`) [src/kernel/config.zIndex#30-51](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zIndex#L30-L51)
- Sources: `src/kernel/config.zig:30-61`

### SpaceManager

The extent-based block allocator responsible for tracking free and allocated extents within the CodaFS filesystem, persisting allocation bitmaps to disk [README.md#48](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L48-L48)

- Code Pointers: `src/kernel/fs/coda_sm.zig` (`SpaceManager`, `Extent`).
- Sources: `README.md:48`, `src/kernel/fs/coda_fs.zig:21-22`

### IoEvent

A telemetry record captured after every filesystem block I/O operation, tracking target LBA, read/write direction, and CPU cycle execution cost [src/kernel/fs/coda_fs.zig#43-47](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L43-L47)

- Code Pointers: `src/kernel/fs/coda_fs.zig` (`IoEvent`) [src/kernel/fs/coda_fs.zig#43-47](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L43-L47)
- Sources: `src/kernel/fs/coda_fs.zig:43-47`

### SystemPolicy

An active kernel operating policy preset (`DEV`, `GAMING`, `ADMIN`) that influences prompt behavior, safety checks, anomaly sensitivity, and Conductor escalation thresholds [README.md#26](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L26-L26)[src/kernel/config.zig#124-140](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L124-L140)

- Code Pointers: `src/kernel/config.zig` (`SystemPolicy`, `current_policy`) [src/kernel/config.zig#129-145](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L129-L145)`src/kernel/fs/coda_fs.zig` (`Superblock.policy`) [src/kernel/fs/coda_fs.zig#75](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L75-L75)
- Sources: `README.md:26`, `src/kernel/config.zig:129-145`, `src/kernel/fs/coda_fs.zig:75`

### Unreal Mode

A transitional 16-bit CPU operational mode utilized during early boot where segment registers are loaded with 4 GiB flat descriptor limits while remaining in 16-bit real addressing mode, permitting memory access above 1 MiB before entering protected/long mode [README.md#38](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L38-L38)[src/stage2/stage2.asm#151-175](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L151-L175)

- Code Pointers: `src/stage2/stage2.asm` (`start2`) [src/stage2/stage2.asm#125-175](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L125-L175)
- Sources: `README.md:38`, `src/stage2/stage2.asm:125-175`

### TSS / IST (Task State Segment & Interrupt Stack Table)

Hardware structures configured to provide dedicated interrupt-handling stacks (such as `IST1`) for critical CPU exceptions and hardware IRQs, isolating interrupt execution contexts from user/kernel thread stacks [README.md#41](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L41-L41)[src/stage2/stage2.asm#44-45](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L44-L45)

- Code Pointers: `src/stage2/stage2.asm` (`TSS_PHYS_ADDR`, `IST1_STACK_TOP`) [src/stage2/stage2.asm#44-45](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L44-L45)
- Sources: `README.md:41`, `src/stage2/stage2.asm:44-45`

### E820

The BIOS-provided system memory map query interface used during stage 2 boot to discover usable RAM regions, reserved memory blocks, and hardware memory holes [README.md#38](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L38-L38)

- Code Pointers: `src/stage2/stage2.asm` (`E820_BUF`) [src/stage2/stage2.asm#26](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L26-L26)
- Sources: `README.md:38`, `src/stage2/stage2.asm:26`

### APIC (Advanced Programmable Interrupt Controller)

The modern symmetric multiprocessor interrupt architecture used by CadenzaOS for managing hardware interrupts and timer ticks, with runtime fallback capabilities to the legacy 8259 PIC [README.md#25](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L25-L25)[src/kernel/config.zig#189-195](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L189-L195)

- Code Pointers: `src/kernel/config.zig` (`timer.use_apic`) [src/kernel/config.zig#189-195](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L189-L195)
- Sources: `README.md:25`, `src/kernel/config.zig:189-195`

### Ramdisk

A block device backed by memory buffers that synchronizes block I/O operations through write-through routines to persistent ATA storage [README.md#49](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L49-L49)

- Code Pointers: `src/kernel/fs/block_device.zig`.
- Sources: `README.md:49`

### Scratch Page

A fixed physical memory page (`0x7000`) allocated to persist state across process spawns and support inter-task communication via system call gateways [README.md#66-69](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L66-L69)[src/kernel/scheduler.zig#20-22](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L20-L22)

- Code Pointers: `src/kernel/scheduler.zig` (`SCRATCH_PAGE_PHYS`) [src/kernel/scheduler.zig#20-22](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L20-L22)
- Sources: `README.md:66-69`, `src/kernel/scheduler.zig:20-22`

---

## Architectural Mapping Diagrams

### Diagram 1: Filesystem and Storage Concepts to Code Entities

[Flowchart Diagram]

Sources: `src/kernel/fs/coda_fs.zig:43-117`, `src/kernel/fs/block_device.zig`

### Diagram 2: Low-Level Boot and Execution Concepts to Code Entities

[Flowchart Diagram]

Sources: `src/stage2/stage2.asm:44-45`, `src/stage2/stage2.asm:125-175`, `src/kernel/scheduler.zig:20-61`