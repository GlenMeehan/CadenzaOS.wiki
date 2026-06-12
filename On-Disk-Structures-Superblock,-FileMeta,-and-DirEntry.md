# On-Disk Structures: Superblock, FileMeta, and DirEntry
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig)
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig)

This page documents the fundamental on-disk data structures of the CodaFS filesystem. These structures define how the filesystem identifies itself, tracks its global state, manages file metadata, and organizes directory hierarchies.

## Overview

CodaFS uses a block-based architecture where metadata and data are stored in 512-byte or 4096-byte sectors depending on the underlying `BlockDevice`[src/kernel/fs/coda_fs.zig160-161](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L160-L161) The filesystem is designed for stability; the structures defined in `coda_file.zig` are written to disk verbatim using `@sizeOf()` and `extern struct` qualifiers to ensure consistent memory layout [src/kernel/fs/coda_file.zig9-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L9-L12)

### Conceptual to Code Mapping

The following diagram bridges the high-level filesystem concepts to their specific implementation entities within the CadenzaOS source code.

**CodaFS Entity Mapping**

**Sources:**[src/kernel/fs/coda_file.zig1-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L1-L58)[src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L67-L86)

---

## The Superblock

The `Superblock` is the root of the filesystem hierarchy. It is located at a fixed LBA (defined by `conf.SB_LBA`) and contains global configuration, state flags, and pointers to the Space Manager and Root Directory [src/kernel/fs/coda_fs.zig131-133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L131-L133)

### Structure Layout

The `Superblock` is carefully aligned to 8-byte boundaries to prevent padding issues during disk I/O [src/kernel/fs/coda_fs.zig75-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L75-L78)

| Field | Type | Description |
| --- | --- | --- |
| `magic` | `u64` | Must match `CODA_MAGIC` (`0x434F44415F465331`) [src/kernel/fs/coda_fs.zig34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L34-L34) |
| `flags` | `u64` | Bitmask for state (e.g., `FLAG_DIRTY` = 0x1) [src/kernel/fs/coda_fs.zig36](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L36-L36) |
| `version` | `u32` | Current CodaFS version (currently 1) [src/kernel/fs/coda_fs.zig35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L35-L35) |
| `policy` | `SystemPolicy` | The operating policy (ADMIN/DEV/GAMING) [src/kernel/fs/coda_fs.zig75](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L75-L75) |
| `sm_start_block` | `u64` | Starting LBA for the Space Manager region [src/kernel/fs/coda_fs.zig79](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L79-L79) |
| `root_dir_extent_start` | `u64` | Starting LBA of the root directory's metadata [src/kernel/fs/coda_fs.zig82](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L82-L82) |

**Sources:**[src/kernel/fs/coda_fs.zig67-86](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L67-L86)

---

## File Metadata (FileMeta)

Every file and directory in CodaFS is described by a `FileMeta` structure. This structure is an `extern struct`, meaning its layout is guaranteed to match the order of fields in the source code without compiler-inserted padding [src/kernel/fs/coda_file.zig38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L38-L38)

### Metadata Characteristics

- **Type Differentiation**: Uses the `FileType` enum to distinguish between standard files and directories [src/kernel/fs/coda_file.zig21-24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L21-L24)
- **Extent-Based Storage**: Instead of a block map, CodaFS uses an array of `Extent` structures to track physical data locations.
- **Fixed Limits**: Each file can have a maximum of 8 extents (`MAX_EXTENTS`) [src/kernel/fs/coda_file.zig17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L17-L17)

**FileMeta Memory Layout**

**Sources:**[src/kernel/fs/coda_file.zig38-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L38-L43)[src/kernel/fs/coda_sm.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L14-L17)

---

## Directory Structures

Directories in CodaFS are specialized files whose data blocks contain an array of `DirEntry` structures [src/kernel/fs/coda_file.zig62](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L62-L62)

### DirEntry

A `DirEntry` maps a human-readable name to a physical location on disk where the file's `FileMeta` resides.

- **MAX_NAME**: Filenames are limited to 64 bytes [src/kernel/fs/coda_file.zig18](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L18-L18)
- **meta_extent**: An `Extent` pointing to the block containing the `FileMeta` for this entry [src/kernel/fs/coda_file.zig56](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L56-L56)

### Directory Operations

The `Directory` struct provides an in-memory view of a directory block and includes methods for manipulating entries:

1. **lookup(name)**: Iterates through the `entries` slice. It checks if `name_len` matches and then performs a memory comparison of the strings using `std.mem.eql`[src/kernel/fs/coda_file.zig69-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L69-L78)
2. **addEntry(entry)**: Scans for the first slot where `name_len == 0` and inserts the new record [src/kernel/fs/coda_file.zig101-109](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L101-L109)
3. **renameEntry(old, new)**: Validates that the `old_name` exists, the `new_name` is unique, and the length is within `MAX_NAME` before updating the entry in place [src/kernel/fs/coda_file.zig85-97](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L85-L97)

**Sources:**[src/kernel/fs/coda_file.zig45-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L45-L118)

---

## Data Flow: Resolving a Path

When the system accesses a file, it traverses these structures starting from the Superblock. The logic is handled by `resolvePath` and `mount` sequences.

**Path Resolution Logic Flow**

**Sources:**[src/kernel/fs/coda_fs.zig122-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L122-L155)[src/kernel/fs/coda_file.zig69-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L69-L78)