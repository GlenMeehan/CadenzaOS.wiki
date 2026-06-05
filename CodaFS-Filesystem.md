# CodaFS Filesystem
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/convert.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig)

CodaFS is a custom, telemetry-aware filesystem designed for CadenzaOS. It is built to support the system's Human-Centric Telemetry philosophy by integrating performance monitoring directly into the block I/O layer. CodaFS follows a strict synchronous, block-aligned design without a Virtual File System (VFS) or caching layer, ensuring that every operation is traceable and predictable.

### System Stack Overview

The filesystem stack extends from the hardware-level ATA driver up to the high-level path resolution logic. It is structured to provide persistent storage for system policies and the Markov-chain habit models used by the shell.

#### CodaFS Architecture and Entity Mapping

The following diagram bridges the high-level filesystem concepts to the specific Zig structs and constants used in the implementation.

**Diagram: CodaFS Code Entity Mapping**

[Flowchart Diagram]

**Sources:**[src/kernel/fs/coda_fs.zig110-117](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L110-L117)[src/kernel/fs/coda_sm.zig62-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L62-L64)[src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L38-L43)[src/kernel/fs/coda_file.zig53-57](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L53-L57)

---

### On-Disk Structures: Superblock, FileMeta, and DirEntry

The filesystem layout is defined by fixed-size structures written verbatim to disk. The `Superblock` serves as the anchor, containing the `CODA_MAGIC` constant and the current `SystemPolicy`. Files are represented by `FileMeta` blocks, which track up to 8 physical extents. Directories are flat arrays of `DirEntry` structures stored within blocks allocated to a directory file.

For details, see [On-Disk Structures: Superblock, FileMeta, and DirEntry](/GlenMeehan/CadenzaOS/5.1-on-disk-structures:-superblock-filemeta-and-direntry).

**Sources:**[src/kernel/fs/coda_file.zig17-18](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L17-L18)[src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L38-L43)[src/kernel/fs/coda_fs.zig34-35](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L34-L35)[src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L67-L86)

---

### Space Manager and Extent Allocation

The `SpaceManager` handles the lifecycle of disk blocks. It maintains a free list of `Extent` objects using a first-fit allocation strategy. The state of the free list is serialized to a dedicated region on disk during the `flushToDisk` operation, ensuring that block allocations persist across reboots.

For details, see [Space Manager and Extent Allocation](/GlenMeehan/CadenzaOS/5.2-space-manager-and-extent-allocation).

**Sources:**[src/kernel/fs/coda_sm.zig29-39](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L29-L39)[src/kernel/fs/coda_sm.zig62-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L62-L64)[src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L147-L167)

---

### CodaFs Core: Mount, Path Resolution, and Telemetry I/O

The `CodaFs` struct coordinates the interaction between the `SpaceManager` and the block device. It provides the high-level API for finding files and resolving paths. A unique feature of CodaFS is its telemetry-driven I/O; functions like `readBlocksWithTelemetry` use the `rdtsc` instruction to measure disk latency, which can trigger policy escalations in the Conductor if thresholds are breached.

For details, see [CodaFs Core: Mount, Path Resolution, and Telemetry I/O](/GlenMeehan/CadenzaOS/5.3-codafs-core:-mount-path-resolution-and-telemetry-io).

**Sources:**[src/kernel/fs/coda_fs.zig110-117](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L110-L117)[src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L130-L155)[src/kernel/fs/coda_fs.zig88-93](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L88-L93)

---

### Block Device Layer: ATA Driver and RAM Disk

The foundation of the filesystem is the `BlockDevice` interface. This abstraction allows CodaFS to operate identically on physical hardware via the `AtaBlockDevice` (supporting PIO mode LBA28) or in-memory via the `ramdisk.zig` implementation. This layer handles the translation of logical filesystem requests into hardware-specific commands.

For details, see [Block Device Layer: ATA Driver and RAM Disk](/GlenMeehan/CadenzaOS/5.4-block-device-layer:-ata-driver-and-ram-disk).

**Sources:**[src/kernel/fs/coda_fs.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L20-L20)[src/kernel/fs/coda_sm.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L19-L19)

---

### Filesystem Data Flow

The following diagram illustrates how a high-level file request flows through the CodaFS layers to the physical hardware.

**Diagram: CodaFS I/O Flow**

```mermaid
sequenceDiagram
    participant Shell as "Shell/Composer"
    participant FS as "CodaFs::findFile"
    participant SM as "SpaceManager"
    participant BD as "BlockDevice Interface"
    participant HW as "ATA Driver / RAM Disk"
    Shell->>FS: resolvePath("/bin/sh")
    FS->>BD: readBlocks(DirBlock)
    BD->>HW: PIO_READ / MemCopy
    HW-->>BD: Raw Bytes
    BD-->>FS: DirEntry[]
    FS->>FS: lookup("sh")
    FS-->>Shell: FileMeta Extents
    Note over Shell,HW: Telemetry captured via rdtsc during readBlocks
```

**Sources:**[src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L130-L155)[src/kernel/fs/coda_file.zig69-78](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L69-L78)[src/kernel/fs/coda_sm.zig100-136](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L100-L136)