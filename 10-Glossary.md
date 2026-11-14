# Glossary
Relevant source files
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/config.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/fs/coda_fs.zig)

## Purpose and Scope

This page provides precise technical definitions for CadenzaOS-specific architectural terms, core data structures, behavioral subsystems, configuration constants, and low-level runtime primitives. Each term includes references to its implementation files, relevant classes or structs, and functional roles within the 64-bit Zig bare-metal x86-64 kernel.

---

## 1. Behavioural Subsystems and Policies

### Conductor

The Conductor is a kernel-level state machine responsible for monitoring system health, I/O latency telemetry, and input velocity `[README.md:23]`. It dynamically shifts the operating environment between discrete tempo tiers (`Optimal`, `Discordant`, and `Critical`) to escalate safety policies when anomalous behavior or high latency occurs `[README.md:23]`.

- **Source Files:**`src/kernel/conductor.zig`, `src/kernel/vitals.zig`

### Composer

The Composer is a Markov chain-based prediction engine that records command sequences, calculates state transition probabilities, persists its state table to `/sys/composer.dat`, generates predictive ghost-text completions in the terminal, and flags statistically unusual command inputs `[README.md:24, README.md:53]`.

- **Source Files:**`src/kernel/composer.zig`

### System Policies (`SystemPolicy`)

Kernel operating policy presets that govern how aggressively the Conductor and shell respond to anomalies, validate commands, and handle persistence `[README.md:26, src/kernel/config.zig:129-145]`.

- **Values:**`.DEV` (development-oriented, minimal friction), `.GAMING` (performance-oriented with reduced safety checks), and `.ADMIN` (conservative, prioritizes validation and stability) `[src/kernel/config.zig:135-145]`.
- **Source Files:**`src/kernel/config.zig`

Diagram: Behavioural Subsystems to Code Entities Mapping

![diagram](mermaids/10-glossary-diagram-1.png)

*Figure 1: Bridging Natural Language descriptions of behavioural subsystems to their underlying code structures.*

Sources: `src/kernel/config.zig:129-145`, `src/kernel/conductor.zig`, `src/kernel/composer.zig`, `README.md:23-26`

---

## 2. Filesystem and Storage Architecture

### CodaFS

A custom extent-based filesystem designed specifically for CadenzaOS, featuring a persistent superblock, space manager (`SpaceManager`), directory tree structures, and write-through ATA disk caching `[README.md:47-50, src/kernel/fs/coda_fs.zig:5-13]`.

- **Source Files:**`src/kernel/fs/coda_fs.zig`, `src/kernel/fs/coda_sm.zig`, `src/kernel/fs/coda_file.zig`

### Superblock

The on-disk filesystem header structure (`Superblock`) read at mount time, containing filesystem magic numbers (`CODA_MAGIC = 0x434F44415F465331`), block size parameters, space manager metadata pointers, the root directory extent, and the embedded system policy `[src/kernel/fs/coda_fs.zig:34-86]`.

- **Source Files:**`src/kernel/fs/coda_fs.zig`

### CDZP Binary Format (`binfmt.zig`)

The proprietary executable wrapper format used for userland programs and dynamically spawned tasks. Binaries begin with a 16-byte header containing a magic number, version, entry point offset, and image size, which the kernel validates before mapping and execution `[README.md:61]` (via `src/kernel/binfmt.zig`).

- **Source Files:**`src/kernel/binfmt.zig`

### Extents (`Extent`)

Contiguous blocks of physical storage tracked by the `SpaceManager` and assigned to file metadata (`FileMeta`) to map logical file offsets to physical disk sectors without traditional inode indirection tables `[src/kernel/fs/coda_sm.zig, src/kernel/fs/coda_file.zig:42-47]`.

- **Source Files:**`src/kernel/fs/coda_sm.zig`, `src/kernel/fs/coda_file.zig`

### LBA Constants

Fixed Logical Block Address offsets defined in the kernel configuration to partition disk layout and avoid storage overlaps `[src/kernel/config.zig:27-68]`:

- `PARTITION_START_LBA`: First sector of the CodaFS filesystem partition (set to `4096`) `[src/kernel/config.zig:30-34]`
- `SB_LBA`: Relative block address of the filesystem superblock (`0`) `[src/kernel/config.zig:52-56]`
- `APP_LBA_START`: Raw staging area for embedded application binaries like `prog1` (`3700`) `[src/kernel/config.zig:36-39]`
- **Source Files:**`src/kernel/config.zig`

Diagram: Filesystem Concepts to Code Entities Mapping

![diagram](mermaids/10-glossary-diagram-2.png)

*Figure 2: Bridging filesystem storage concepts to concrete file and struct symbols.*

Sources: `src/kernel/config.zig:27-68`, `src/kernel/fs/coda_fs.zig:34-86`, `src/kernel/fs/coda_sm.zig`, `src/kernel/binfmt.zig`, `README.md:47-61`

---

## 3. Runtime Execution and Interrupt Primitives

### Interrupt Stack Table (IST)

A dedicated hardware interrupt stack mechanism configured via the Task State Segment (TSS) ensuring that critical hardware interrupts (such as timer IRQ0, keyboard, and mouse events) execute on an isolated stack to prevent kernel stack overflows `[README.md:41]`.

- **Source Files:**`src/kernel/tss.zig`, `src/kernel/idt.zig`

### Scratch Page

A persistent, cross-spawn communication memory page accessible via system call operations (`GET_SCRATCH_BYTE`, `SET_SCRATCH_BYTE`, `INCREMENT_SCRATCH_BYTE`) allowing spawned processes to exchange state or coordinate data outside standard file input/output `[README.md:66-70]`.

- **Source Files:**`src/kernel/syscall.zig`

### CommandID

A compact `u8` enum cataloging shell commands (such as `LS`, `CD`, `MKDIR`, `SPAWN`, `VITALS`, `SHUTDOWN`) to keep command dispatch tables lightweight and track behavioral execution frequencies `[src/kernel/config.zig:97-123]`.

- **Source Files:**`src/kernel/config.zig`

### Ghost Text

Predictive auto-completion text rendered directly inline at the terminal cursor position, generated by querying the Composer's Markov transition model based on historical user command sequences `[README.md:53]`.

- **Source Files:**`src/kernel/terminal.zig`, `src/kernel/composer.zig`

Sources: `src/kernel/config.zig:97-123`, `src/kernel/tss.zig`, `src/kernel/idt.zig`, `src/kernel/syscall.zig`, `src/kernel/terminal.zig`, `src/kernel/composer.zig`, `README.md:41-53`











