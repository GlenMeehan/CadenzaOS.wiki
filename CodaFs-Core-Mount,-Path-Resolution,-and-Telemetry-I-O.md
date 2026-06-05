# CodaFs Core: Mount, Path Resolution, and Telemetry I/O
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig)

The CodaFs core implements the operational logic of the CadenzaOS filesystem. It serves as the bridge between high-level path-based requests from the shell and the block-level operations of the underlying storage device. CodaFs is uniquely designed to be telemetry-aware, integrating CPU cycle timing (via `rdtsc`) into every I/O operation to inform the system's "Conductor" of hardware latency.

### 1. Lifecycle: Mount and Mkfs

The lifecycle of a `CodaFs` instance begins with either `mount` (for existing filesystems) or `mkfs` (to initialize a new structure).

- **`mount`**: Reads the `Superblock` from a fixed location (`SB_LBA`). It validates the `CODA_MAGIC` constant and initializes the `SpaceManager` by reading its state from the disk blocks specified in the superblock. It then prepares a lightweight `root_dir` handle [src/kernel/fs/coda_fs.zig122-155](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L122-L155)
- **`mkfs`**: Formats a block device by initializing a fresh `SpaceManager`, allocating a 4-block extent for the root directory, and writing a new `Superblock`. The default system policy is pulled from `conf.current_policy`[src/kernel/fs/coda_fs.zig160-205](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L160-L205)

#### CodaFs Initialization Flow

The following diagram illustrates the relationship between the in-memory `CodaFs` struct and the disk-backed components.

| Component | Responsibility | Source |
| --- | --- | --- |
| `Superblock` | Persistent filesystem metadata (Magic, Policy, SM location) | [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L67-L86) |
| `SpaceManager` | Tracks free/used blocks using a first-fit extent strategy | [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig) |
| `BlockDevice` | Abstraction for ATA or RAM disk I/O | [src/kernel/fs/block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/block_device.zig) |

[Flowchart Diagram]

Sources: [src/kernel/fs/coda_fs.zig110-155](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L110-L155)[src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L67-L86)

---

### 2. Path Resolution and Directory Operations

CodaFs uses a synchronous, block-aligned approach to file operations. It does not implement a Virtual Filesystem (VFS) layer or caching, ensuring that every operation reflects the immediate state of the hardware.

- **`resolvePath`**: This is the primary internal routing function. It splits a string path (e.g., `/home/file.txt`) and iteratively searches directory entries. It returns a `PathResult` containing the LBA and block count [src/kernel/fs/coda_fs.zig89-93](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L89-L93)[src/kernel/fs/coda_fs.zig478-510](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L478-L510)
- **`findFile`**: Searches a specific directory extent for a `DirEntry` matching the provided name. It uses `readBlocksWithTelemetry` to fetch directory data [src/kernel/fs/coda_fs.zig442-473](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L442-L473)
- **`createEntry`**: Allocates a new `FileMeta` extent via the `SpaceManager`, initializes the metadata (size, type, extents), and appends a `DirEntry` to the parent directory [src/kernel/fs/coda_fs.zig250-305](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L250-L305)

#### Data Flow: Path Resolution

```mermaid
sequenceDiagram
    participant S as Shell/Caller
    participant FS as CodaFs.resolvePath
    participant D as CodaFs.findFile
    participant BD as BlockDevice
    S->>FS: resolvePath("/docs/todo.txt")
    FS->>D: findFile(root_lba, "docs")
    D->>BD: readBlocksWithTelemetry(LBA)
    BD-->>D: Raw DirEntries
    D-->>FS: FileMeta for "docs" (is_dir=true)
    FS->>D: findFile(docs_lba, "todo.txt")
    D->>BD: readBlocksWithTelemetry(LBA)
    BD-->>D: Raw DirEntries
    D-->>FS: FileMeta for "todo.txt"
    FS-->>S: PathResult (LBA, Size)
```

Sources: [src/kernel/fs/coda_fs.zig442-510](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L442-L510)[src/kernel/fs/coda_file.zig100-140](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L100-L140)

---

### 3. Telemetry-Driven I/O

A core feature of CodaFs is the integration of system vitals into the I/O path. Every low-level read and write is wrapped in telemetry collection using the `rdtsc` instruction.

- **`readBlocksWithTelemetry`**: Captures the CPU cycle count before and after the `device.read` call. The delta is stored in `vitals.current_vitals.last_read_latency`[src/kernel/fs/coda_fs.zig520-545](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L520-L545)
- **Telemetry Callback**: If `on_telemetry` is set in the `CodaFs` struct, the filesystem invokes this function after the operation, passing the current `SystemPolicy` and the measured cycles [src/kernel/fs/coda_fs.zig116](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L116-L116)

#### Policy Escalation

The measured latency is consumed by the `Conductor`. If disk latency exceeds defined thresholds, the system state transitions:

1. **`DISCORDANCE_THRESHOLD` (10M cycles)**: The system enters `Discordant` state. Optional writes (like Markov chain habit updates) are deferred [src/kernel/conductor.zig37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L37-L37)[src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L64-L69)
2. **`CRITICAL_THRESHOLD` (50M cycles)**: The system enters `Critical` state. The `Conductor` forces the `SystemPolicy` to `ADMIN` to restrict high-entropy operations and protect system integrity [src/kernel/conductor.zig38](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L38-L38)[src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L53-L63)

Sources: [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L37-L55)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L83)[src/kernel/fs/coda_fs.zig520-550](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L520-L550)

---

### 4. Metadata Persistence Flow

Metadata updates follow a strict flow to ensure the `SpaceManager` and `Superblock` remain synchronized with the physical extents on disk.

1. **Allocation**: The `SpaceManager` finds a free extent using a first-fit strategy [src/kernel/fs/coda_sm.zig130-150](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L130-L150)
2. **Metadata Write**: The `FileMeta` or `DirEntry` is written to the allocated blocks using `writeBlockStruct`[src/kernel/fs/coda_fs.zig570-585](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L570-L585)
3. **SpaceManager Flush**: After successful metadata I/O, the `SpaceManager` state is flushed to disk to mark the blocks as used.
4. **Superblock Update**: If the root directory or global policy changed, the `Superblock` is updated last to ensure the filesystem remains in a consistent state [src/kernel/fs/coda_fs.zig207-220](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L207-L220)

#### Metadata Entity Association

The following table links the logical filesystem concepts to their specific implementation structs.

| Logic Name | Code Entity | Purpose |
| --- | --- | --- |
| File Metadata | `FileMeta` | Stores size, type, and up to 8 extents [src/kernel/fs/coda_file.zig52-65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L52-L65) |
| Directory Entry | `DirEntry` | Maps a 64-character name to a metadata LBA [src/kernel/fs/coda_file.zig85-92](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L85-L92) |
| IO Telemetry | `IoEvent` | Struct used to pass LBA and cycle data to callbacks [src/kernel/fs/coda_fs.zig43-47](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L43-L47) |
| System Policy | `SystemPolicy` | Enum (ADMIN/DEV/GAMING) controlling system behavior [src/kernel/config.zig25-30](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L25-L30) |

Sources: [src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_fs.zig#L67-L86)[src/kernel/fs/coda_file.zig1-92](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L1-L92)[src/kernel/fs/coda_sm.zig10-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_sm.zig#L10-L40)