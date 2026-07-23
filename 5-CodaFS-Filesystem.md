# CodaFS Filesystem
Relevant source files
- [docs/FSDeignPrinciples.odt](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/docs/FSDeignPrinciples.odt)
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig)

CodaFS is a custom, telemetry-aware filesystem designed for CadenzaOS. It is built to support the system's Human-Centric Telemetry philosophy by integrating performance monitoring directly into the block I/O layer. CodaFS follows a strict synchronous, block-aligned design without a Virtual File System (VFS) or caching layer, ensuring that every operation is traceable and predictable.

### System Stack Overview

The filesystem stack extends from the hardware-level ATA driver up to the high-level path resolution logic. It is structured to provide persistent storage for system policies and the Markov-chain habit models used by the shell.

#### CodaFS Architecture and Entity Mapping

The following diagram bridges the high-level filesystem concepts to the specific Zig structs and constants used in the implementation.

**Diagram: CodaFS Code Entity Mapping**

```mermaid
flowchart LR
    EXT["Extent"]
    subgraph subGraph2 ["Physical Layer"]
        BD["BlockDevice (block_device.zig)"]
        ATA["AtaBlockDevice (ata_block_device.zig)"]
    end
    subgraph subGraph1 ["On-Disk Structures"]
        SB["Superblock"]
        FM["FileMeta"]
        DE["DirEntry"]
    end
    subgraph subGraph0 ["Logic Layer"]
        FS["CodaFs (coda_fs.zig)"]
        SM["SpaceManager (coda_sm.zig)"]
    end
    FS --> SB
    FS --> SM
    SM --> EXT
    DE --> FM
    FM --> EXT
    FS --> BD
    BD --> ATA
```

**Sources:**[src/kernel/fs/coda_fs.zig110-117](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L110-L117)[src/kernel/fs/coda_sm.zig62-64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L62-L64)[src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L38-L43)[src/kernel/fs/coda_file.zig53-57](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L53-L57)

---

### On-Disk Structures: Superblock, FileMeta, and DirEntry

The filesystem layout is defined by fixed-size structures written verbatim to disk. The `Superblock` serves as the anchor, containing the `CODA_MAGIC` constant [src/kernel/fs/coda_fs.zig34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L34-L34) and the current `SystemPolicy`[src/kernel/fs/coda_fs.zig75](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L75-L75) Files are represented by `FileMeta` blocks, which track up to `MAX_EXTENTS` (8) physical extents [src/kernel/fs/coda_file.zig17-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L17-L43) Directories are managed via the `Directory` struct, which treats blocks as flat arrays of `DirEntry` structures [src/kernel/fs/coda_file.zig64-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L64-L65)

For details, see [On-Disk Structures: Superblock, FileMeta, and DirEntry](/GlenMeehan/CadenzaOS/5.1-on-disk-structures:-superblock-filemeta-and-direntry).

**Sources:**[src/kernel/fs/coda_file.zig17-18](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L17-L18)[src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L38-L43)[src/kernel/fs/coda_fs.zig34-35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L34-L35)[src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L67-L86)

---

### Space Manager and Extent Allocation

The `SpaceManager` handles the lifecycle of disk blocks. It maintains a `free_list` of `Extent` objects [src/kernel/fs/coda_sm.zig64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L64-L64) using a first-fit allocation strategy in the `allocate` function [src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L147-L167) The state of the free list is serialized to a dedicated region on disk (starting at `sm_start_block`) during the `flushToDisk` operation [src/kernel/fs/coda_sm.zig187-200](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L187-L200) ensuring that block allocations persist across reboots.

For details, see [Space Manager and Extent Allocation](/GlenMeehan/CadenzaOS/5.2-space-manager-and-extent-allocation).

**Sources:**[src/kernel/fs/coda_sm.zig29-39](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L29-L39)[src/kernel/fs/coda_sm.zig62-64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L62-L64)[src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L147-L167)

---

### CodaFs Core: Mount, Path Resolution, and Telemetry I/O

The `CodaFs` struct coordinates the interaction between the `SpaceManager` and the `BlockDevice`[src/kernel/fs/coda_fs.zig110-116](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L110-L116) It provides the high-level API for mounting the filesystem [src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L130-L155) and resolving paths. A unique feature of CodaFS is its telemetry-driven I/O; the `on_telemetry` callback [src/kernel/fs/coda_fs.zig116](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L116-L116) allows the system to monitor `cycles` spent during operations, which informs the `Conductor` regarding system "tempo" and potential policy escalations.

For details, see [CodaFs Core: Mount, Path Resolution, and Telemetry I/O](/GlenMeehan/CadenzaOS/5.3-codafs-core:-mount-path-resolution-and-telemetry-io).

**Sources:**[src/kernel/fs/coda_fs.zig110-117](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L110-L117)[src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L130-L155)[src/kernel/fs/coda_fs.zig88-93](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L88-L93)

---

### Block Device Layer: ATA Driver and RAM Disk

The foundation of the filesystem is the `BlockDevice` interface [src/kernel/fs/coda_fs.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L20-L20) This abstraction allows CodaFS to operate identically on physical hardware via the ATA driver or in-memory via the RAM disk. The implementation ensures that all filesystem operations remain block-aligned and synchronous, as CodaFS contains no internal buffering [src/kernel/fs/coda_fs.zig12-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L12-L13)

For details, see [Block Device Layer: ATA Driver and RAM Disk](/GlenMeehan/CadenzaOS/5.4-block-device-layer:-ata-driver-and-ram-disk).

**Sources:**[src/kernel/fs/coda_fs.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L20-L20)[src/kernel/fs/coda_sm.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L19-L19)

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
    Note over Shell,HW: Telemetry captured via rdtsc during I/O
```

**Sources:**[src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L130-L155)[src/kernel/fs/coda_file.zig69-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L69-L78)[src/kernel/fs/coda_sm.zig100-136](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L100-L136)