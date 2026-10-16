# Overview
Relevant source files

- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1)
- [ROADMAP.md](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/ROADMAP.md?plain=1)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig)

CadenzaOS is a 64-bit bare-metal operating system written from scratch in Zig 0.16.0 for x86-64 hardware [README.md#1-7](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L1-L7) Unlike traditional Unix clones, CadenzaOS integrates behavioural intelligence—specifically the Conductor and Composer subsystems—directly into the kernel as a first-class concern [README.md#7-9](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L7-L9) The operating system monitors execution patterns, detects anomalies, adapts security postures, and manages persistent storage through a custom extent-based filesystem known as CodaFS [README.md#21-50](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L21-L50)

The following diagram maps the high-level conceptual subsystems of CadenzaOS to their primary implementations within the codebase.

[Flowchart Diagram]

Sources: [README.md#1-27](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L1-L27)[src/kernel/config.zig#1-12](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L1-L12)[src/kernel/fs/coda_fs.zig#1-15](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L1-L15)

---

## 1.1. Getting Started & Building

The build pipeline centers around `./build.sh`, which automates assembler tasks, Zig compilation, linker passes, and disk image generation [README.md#84-90](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L84-L90) The environment relies on specific toolchain prerequisites, notably Zig 0.16.0, NASM, and GNU binutils [README.md#75-79](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L75-L79) Disk images are configured with specific LBA boundaries to accommodate bootloaders, staged binaries, and the CodaFS partition [src/kernel/config.zig#30-61](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L30-L61)

For detailed instructions on toolchain setup, QEMU invocation modes (`run`, `clean`, `ci`), and generated build metadata (`version.zig`, `kernel_info.inc`), see [Getting Started & Building](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/1.1?branch=main).

Sources: [README.md#70-101](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L70-L101)[src/kernel/config.zig#30-61](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L30-L61)

---

## 1.2. Project Conventions & Governance

CadenzaOS is maintained under strict engineering guidelines defined in repository documentation such as `PRINCIPLES.md`, contribution guidelines, and governance models [README.md#31](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L31-L31) These documents govern patch formatting, architectural constraints, security disclosures, and code style expectations for contributors working on bare-metal Zig components.

For details on project values, issue templates, and design notes located under `docs/`, see [Project Conventions & Governance](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/1.2?branch=main).

Sources: [README.md#31](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1#L31-L31)[ROADMAP.md#1-35](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/ROADMAP.md?plain=1#L1-L35)

---

## 1.3. Kernel Configuration (`config.zig`)

Central compile-time constants and global runtime variables are consolidated within `src/kernel/config.zig`[src/kernel/config.zig#1-19](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L1-L19) This module defines disk layout parameters (such as `PARTITION_START_LBA` and `SB_LBA`), buffer dimensions for I/O and terminal lines, and compact command enumerations like `CommandID`[src/kernel/config.zig#30-117](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L30-L117) It also manages system policy presets (`SystemPolicy`: `DEV`, `GAMING`, `ADMIN`) and scheduler/timer parameters [src/kernel/config.zig#124-196](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L124-L196)

The architectural relationship between configuration presets, compile-time layout boundaries, and runtime globals is illustrated below.

[Flowchart Diagram]

Sources: [src/kernel/config.zig#30-220](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L30-L220)[src/kernel/fs/coda_fs.zig#49-86](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig#L49-L86)

For comprehensive details on LBA layouts, sizing constants, and runtime global references, see [Kernel Configuration (config.zig)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/1.3?branch=main).

Sources: [src/kernel/config.zig#1-237](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig#L1-L237)