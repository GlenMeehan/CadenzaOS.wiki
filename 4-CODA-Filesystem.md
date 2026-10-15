# CODA Filesystem
Relevant source files

- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/README.md?plain=1)
- [src/kernel/binfmt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/binfmt.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/fs/coda_sm.zig)

## Purpose and Scope

The CODA Filesystem (CodaFS) is a custom, extent-based filesystem engineered specifically for CadenzaOS. It provides durable storage, directory hierarchies, and extent tracking while integrating first-class telemetry hooks and system policy configuration directly into its superblock. CodaFS operates synchronously and block-aligned, bridging persistent ATA disk backing with in-memory RAM disk caching and runtime binary program loading.

This page serves as a high-level overview of the CodaFS architecture. For granular implementation details, refer to the respective child pages.

Sources: `README.md:47-51`, `src/kernel/fs/coda_fs.zig:1-14`

---

## High-Level Architecture

CodaFS links high-level file operations and system policies to low-level block devices and disk structures through a modular set of core components.

Diagram: CodaFS Component Architecture

[Flowchart Diagram]

Sources: `src/kernel/fs/coda_fs.zig:34-117`, `src/kernel/fs/coda_sm.zig:35-68`, `src/kernel/binfmt.zig:36-51`

---

## 4.1 CodaFS Layout & Operations

CodaFS layout centers around a persistent superblock structure that embeds system configuration, magic validation values, and system policy tiers. Operations include filesystem mounting, formatting (`mkfs`), path resolution, and file/directory creation or deletion. CodaFS instruments all block I/O operations with telemetry hooks (`IoEvent`), capturing performance cycles and write flags to feed into the kernel's vitals and behavioural monitoring subsystems.

For details, see [CodaFS Layout & Operations](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/4.1?branch=main).

Sources: `src/kernel/fs/coda_fs.zig:34-117`

---

## 4.2 Space Manager & Extent Allocation

The Space Manager (`coda_sm.zig`) manages free disk extents across the storage medium. It maintains an in-memory free list using an unmanaged array of `Extent` structures (`start_block` and `block_count`). The manager implements a first-fit allocation strategy, handles space reclamation on file deletion, and persists its allocation state back to the disk region following the superblock.

For details, see [Space Manager & Extent Allocation](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/4.2?branch=main).

Sources: `src/kernel/fs/coda_sm.zig:35-68`, `src/kernel/fs/coda_sm.zig:74-111`

---

## 4.3 Block Devices: ATA and RAM Disk

CodaFS interacts with hardware storage via a polymorphic `BlockDevice` interface. The storage tier combines a fast in-memory RAM disk buffer with write-through synchronization to persistent storage backed by the ATA PIO disk driver (supporting LBA28 sector reads and writes). This arrangement ensures fast operational responses while preserving file modifications across reboots.

For details, see [Block Devices: ATA and RAM Disk](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/4.3?branch=main).

Sources: `README.md:42-49`

---

## 4.4 Binary Format & Program Loading

Executable programs stored within CodaFS adhere to a custom flat-binary executable format defined by a 16-byte `BinHeader` with the magic signature `CDZP`. The parser (`binfmt.zig`) and binary loader validate format versions, image boundaries, and entry offsets before spawning application tasks at runtime, supplying command-line arguments and passing control to userland tasks.

For details, see [Binary Format & Program Loading](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/4.4?branch=main).

Sources: `src/kernel/binfmt.zig:16-51`, `src/kernel/binfmt.zig:79-125`

---

Diagram: Block I/O and Program Loading Flow

[Flowchart Diagram]

Sources: `src/kernel/fs/coda_fs.zig:110-155`, `src/kernel/binfmt.zig:79-125`