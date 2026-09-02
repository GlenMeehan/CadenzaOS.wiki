# CodaFS: The Custom Filesystem
Relevant source files
- [docs/FSDeignPrinciples.odt](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/docs/FSDeignPrinciples.odt)
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/convert.zig)
- [src/kernel/drivers/ata.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig)
- [src/kernel/fs/ata_block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/ata_block_device.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig)

CodaFS is the custom, extent-based filesystem designed for CadenzaOS. It focuses on simplicity, performance through contiguous block allocation, and tight integration with the kernel's telemetry and security systems. CodaFS operates directly on block devices without a Virtual Filesystem (VFS) layer, ensuring synchronous, block-aligned I/O operations [src/kernel/fs/coda_fs.zig1-13](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L1-L13)

### System Architecture and Code Mapping

The filesystem is divided into four primary functional areas: the on-disk format, the space management logic, the high-level file operations, and the hardware abstraction layer.

**Filesystem Component Relationship**

```mermaid
flowchart LR
    subgraph NaturalLanguageSpace
        Lifecycle["Mount / Mkfs"]
        Allocation["Extent Allocation"]
        Metadata["On-Disk Structures"]
        Hardware["Physical Storage Interface"]
        Driver["PIO Disk Driver"]
    end
    subgraph CodeEntitySpace
        CFS["CodaFs (coda_fs.zig)"]
        CSM["SpaceManager (coda_sm.zig)"]
        CFL["FileMeta/DirEntry (coda_file.zig)"]
        BD["BlockDevice (block_device.zig)"]
        ATA["AtaDevice (ata.zig)"]
    end
    CFS --> Lifecycle
    CSM --> Allocation
    CFL --> Metadata
    BD --> Hardware
    ATA --> Driver
    CFS --> CSM
    CFS --> CFL
    CFS --> BD
    CSM --> BD
    BD --> ATA
```

**Sources:**[src/kernel/fs/coda_fs.zig15-28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L15-L28)[src/kernel/fs/coda_sm.zig17-23](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L17-L23)[src/kernel/fs/coda_file.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L1-L15)[src/kernel/drivers/ata.zig64-77](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L64-L77)

---

### Core Components

#### 1. On-Disk Structures

CodaFS uses fixed-size structures to represent the filesystem state. The `Superblock` defines the global layout, including the location of the `SpaceManager` (`sm_start_block`), the root directory extent, and the `SystemPolicy` which controls telemetry thresholds and system behavior [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L67-L86) Files and directories are described by `FileMeta` blocks, which track the `FileType`, logical `size_bytes`, and up to 8 physical `Extent` structures [src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L38-L43) Directory entries (`DirEntry`) map 64-byte names to the physical location of a file's metadata [src/kernel/fs/coda_file.zig53-57](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L53-L57) The `FLAG_DIRTY` bit is used in the superblock to detect improper shutdowns [src/kernel/fs/coda_fs.zig36](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L36-L36)

For details, see [On-Disk Structures: Superblock, FileMeta, and DirEntry](/GlenMeehan/CadenzaOS/5.1-on-disk-structures:-superblock-filemeta-and-direntry).

#### 2. Space Manager (coda_sm.zig)

The `SpaceManager` is responsible for tracking free regions on the disk using a first-fit allocation strategy [src/kernel/fs/coda_sm.zig142-147](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L142-L147) It maintains an in-memory `free_list` using an `ArrayListUnmanaged(Extent)`[src/kernel/fs/coda_sm.zig64](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L64-L64) This state is serialized to a dedicated region on disk, starting with an `SmHeader` containing `SM_MAGIC` and the `free_extent_count`[src/kernel/fs/coda_sm.zig45-49](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L45-L49) It supports initialization for fresh disks (`initFresh`) and restoration from existing storage (`initFromDisk`) [src/kernel/fs/coda_sm.zig74-136](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L74-L136)

For details, see [Space Manager (coda_sm.zig)](/GlenMeehan/CadenzaOS/5.2-space-manager-(coda_sm.zig)).

#### 3. Filesystem Operations

The `CodaFs` struct provides high-level methods for interacting with the filesystem. This includes `mount()` for validating the `CODA_MAGIC` and initializing the `SpaceManager` from disk [src/kernel/fs/coda_fs.zig130-155](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L130-L155) and `mkfs()` for formatting a device with a fresh root directory and space map [src/kernel/fs/coda_fs.zig160-205](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L160-L205) Path resolution is handled via `resolvePath`, which returns a `PathResult` containing the LBA and block count [src/kernel/fs/coda_fs.zig88-93](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L88-L93) Directory management is performed through the `Directory` struct, which handles `lookup`, `addEntry`, and `renameEntry` operations [src/kernel/fs/coda_file.zig64-118](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L64-L118) Telemetry is captured via `readBlocksWithTelemetry` and `writeBlocksWithTelemetry`, recording CPU cycles via `rdtsc`[src/kernel/fs/coda_fs.zig43-47](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L43-L47)

For details, see [Filesystem Operations: mount, mkfs, and File I/O](/GlenMeehan/CadenzaOS/5.3-filesystem-operations:-mount-mkfs-and-file-io).

#### 4. Block Device Abstraction

CodaFS communicates with hardware through the `BlockDevice` interface [src/kernel/fs/coda_fs.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L20-L20) This allows the filesystem to remain agnostic of whether it is running on a physical ATA drive (via `ata_block_device.zig`) or a RAM disk. The `AtaBlockDevice` wrapper translates filesystem LBAs to absolute disk LBAs and enforces the 512-byte block size required by the underlying `ata.zig` driver [src/kernel/fs/ata_block_device.zig6-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/ata_block_device.zig#L6-L10) The driver uses Programmed I/O (PIO) for synchronous sector access [src/kernel/drivers/ata.zig5-13](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L5-L13) The kernel uses this abstraction to provide telemetry-wrapped I/O, where `on_telemetry` callbacks monitor performance cycles consumed during operations [src/kernel/fs/coda_fs.zig116](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L116-L116)

For details, see [Block Device Abstraction and RAM Disk](/GlenMeehan/CadenzaOS/5.4-block-device-abstraction-and-ram-disk).

---

### Data Flow and I/O Path

The following diagram illustrates how a file request moves from the high-level `CodaFs` logic down to the physical storage.

**CodaFS I/O Stack**

```mermaid
sequenceDiagram
    participant S as Shell/Kernel
    participant FS as CodaFs (coda_fs.zig)
    participant SM as SpaceManager (coda_sm.zig)
    participant BD as AtaBlockDevice (ata_block_device.zig)
    participant HW as AtaDevice (ata.zig)
    S->>FS: resolvePath("/bin/shell")
    FS->>BD: readBlocks(root_dir_extent)
    BD->>HW: readBlocks(actual_lba)
    HW-->>BD: 512-byte sectors
    FS->>FS: findFile("bin")
    FS->>FS: findFile("shell")
    FS-->>S: PathResult (LBA, Blocks)
    S->>FS: createEntry("data.txt")
    FS->>SM: allocate(1)
    SM-->>FS: Extent
    FS->>BD: writeBlocks(meta_lba, FileMeta)
    BD->>HW: writeBlocks(actual_lba, padded_buf)
    Note over HW: CMD_WRITE_PIO (0x30) + CMD_FLUSH (0xE7)
```

**Sources:**[src/kernel/fs/coda_fs.zig88-94](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L88-L94)[src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L147-L167)[src/kernel/fs/coda_file.zig69-78](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L69-L78)[src/kernel/fs/ata_block_device.zig78-96](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/ata_block_device.zig#L78-L96)[src/kernel/drivers/ata.zig147-180](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L147-L180)

### Key Constants

| Constant | Value | Description |
| --- | --- | --- |
| `CODA_MAGIC` | `0x434F44415F465331` | Superblock identifier [src/kernel/fs/coda_fs.zig34](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L34-L34) |
| `SM_MAGIC` | `0x434F44415F534D31` | Space Manager identifier [src/kernel/fs/coda_sm.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L29-L29) |
| `MAX_EXTENTS` | `8` | Max contiguous fragments per file [src/kernel/fs/coda_file.zig17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L17-L17) |
| `MAX_NAME` | `64` | Fixed filename length in bytes [src/kernel/fs/coda_file.zig18](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L18-L18) |
| `FLAG_DIRTY` | `1` | Bit set in superblock during operation [src/kernel/fs/coda_fs.zig36](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L36-L36) |
| `CMD_READ_PIO` | `0x20` | ATA PIO Read command [src/kernel/drivers/ata.zig42](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L42-L42) |
| `CMD_WRITE_PIO` | `0x30` | ATA PIO Write command [src/kernel/drivers/ata.zig43](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L43-L43) |

**Sources:**[src/kernel/fs/coda_fs.zig30-37](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L30-L37)[src/kernel/fs/coda_sm.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_sm.zig#L29-L29)[src/kernel/fs/coda_file.zig17-18](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_file.zig#L17-L18)[src/kernel/drivers/ata.zig42-43](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L42-L43)