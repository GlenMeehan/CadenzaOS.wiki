# Space Manager and Extent Allocation
Relevant source files
- [src/kernel/fs/coda_fs.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig)
- [src/kernel/fs/coda_sm.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig)

The Space Manager is the component of **CodaFS** responsible for tracking the availability of disk blocks and managing their allocation to files and directories. It operates using an **Extent**-based model, where disk space is managed as contiguous ranges of Logical Block Addresses (LBAs) rather than individual, disconnected blocks [src/kernel/fs/coda_sm.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L1-L15)

## Data Structures

The Space Manager uses a simple on-disk header followed by a packed array of free extents.

### Extent

An `Extent` is the fundamental unit of space tracking in CodaFS. It is an `extern struct` used both to describe free regions in the `SpaceManager` and to define the physical location of file data in `FileMeta`[src/kernel/fs/coda_sm.zig36-39](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L36-L39)

| Field | Type | Description |
| --- | --- | --- |
| `start_block` | `u64` | The first LBA in the contiguous range (inclusive). |
| `block_count` | `u64` | The total number of consecutive blocks in the range. |

### SmHeader

The `SmHeader` identifies the Space Manager region on disk and provides the count of free extents currently tracked [src/kernel/fs/coda_sm.zig45-49](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L45-L49)

| Field | Type | Description |
| --- | --- | --- |
| `magic` | `u64` | Must equal `SM_MAGIC` (`0x434F44415F534D31`). |
| `free_extent_count` | `u32` | Number of `Extent` entries following the header block. |
| `reserved` | `[52]u8` | Padding to ensure the header is exactly 64 bytes. |

### SpaceManager Struct

The `SpaceManager` struct is the in-memory controller that performs allocations and deallocations [src/kernel/fs/coda_sm.zig62-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L62-L65)

- **`device`**: A pointer to the underlying `BlockDevice`.
- **`free_list`**: An `ArrayListUnmanaged(Extent)` containing all currently available disk regions.

**Sources:**[src/kernel/fs/coda_sm.zig29-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L29-L65)

## System Integration Diagram

The following diagram illustrates how the `SpaceManager` relates to the `CodaFs` mount state and the physical `BlockDevice`.

**CodaFS Space Management Architecture**

**Sources:**[src/kernel/fs/coda_fs.zig99-114](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L99-L114)[src/kernel/fs/coda_sm.zig11-14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L11-L14)[src/kernel/fs/coda_sm.zig62-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L62-L65)

## Lifecycle and Initialization

### Fresh Initialization (`initFresh`)

When `mkfs` is called, it invokes `initFresh` to create a new Space Manager. This initializes the `free_list` with a single large `Extent` covering the entire data region of the disk [src/kernel/fs/coda_sm.zig74-93](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L74-L93)

### Loading from Disk (`initFromDisk`)

During a filesystem `mount`, the `SpaceManager` is restored from disk:

1. The `SmHeader` is read from the `start_block` (typically `SB_LBA + 1`) defined in the `Superblock`[src/kernel/fs/coda_sm.zig106-110](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L106-L110)
2. Memory is allocated for the `free_list` based on `header.free_extent_count`[src/kernel/fs/coda_sm.zig113](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L113-L113)
3. The packed `Extent` array is read from the blocks immediately following the header [src/kernel/fs/coda_sm.zig121-124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L121-L124)

**Sources:**[src/kernel/fs/coda_sm.zig70-136](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L70-L136)[src/kernel/fs/coda_fs.zig138-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L138-L142)[src/kernel/fs/coda_fs.zig165-178](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L165-L178)

## Allocation Strategy

The `SpaceManager` implements a **First-Fit** allocation strategy [src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L147-L167)

### The `allocate` Process

1. **Search**: Iterate through the `free_list.items`.
2. **Match**: Find the first `Extent` where `block_count >= min_blocks`[src/kernel/fs/coda_sm.zig148-149](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L148-L149)
3. **Split**:

- Create a new `Extent` starting at the original `start_block` with the requested `min_blocks`[src/kernel/fs/coda_sm.zig150-153](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L150-L153)
- Increment the original `Extent.start_block` and decrement its `block_count` by the allocated amount [src/kernel/fs/coda_sm.zig155-156](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L155-L156)
4. **Cleanup**: If the free `Extent` is exhausted (`block_count == 0`), it is removed from the list via `swapRemove`[src/kernel/fs/coda_sm.zig158-160](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L158-L160)

### Deallocation (`free`)

The `free` function appends the returned `Extent` to the end of the `free_list`. It requires an `allocator` in case the `ArrayListUnmanaged` needs to resize its backing store [src/kernel/fs/coda_sm.zig173-176](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L173-L176)

### Capacity Reporting

The `SpaceManager` provides helpers to calculate disk usage:

- **`getFreeBlockCount`**: Sums the `block_count` of all extents in the `free_list`[src/kernel/fs/coda_sm.zig225-231](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L225-L231)
- **`getUsedBlockCount`**: Subtracts the free block count from the total blocks available to the filesystem [src/kernel/fs/coda_fs.zig456-459](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L456-L459)

**Sources:**[src/kernel/fs/coda_sm.zig142-176](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L142-L176)[src/kernel/fs/coda_sm.zig225-231](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L225-L231)

## Persistence and Serialization

The `flushToDisk` function serializes the in-memory state back to the disk.

1. **Header Update**: A new `SmHeader` is constructed with the current `free_list.items.len`[src/kernel/fs/coda_sm.zig203-207](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L203-L207)
2. **Extent Buffer**: The packed array of extents is copied into a temporary buffer [src/kernel/fs/coda_sm.zig212-214](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L212-L214)
3. **Synchronous Write**: The header is written to `start_block`, and the extent data is written starting at `start_block + 1`[src/kernel/fs/coda_sm.zig208-215](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L208-L215)

**Sources:**[src/kernel/fs/coda_sm.zig187-216](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L187-L216)

## Allocation Data Flow

The following diagram traces the logic of the `allocate(min_blocks)` function.

**Allocation Logic Flow**

**Sources:**[src/kernel/fs/coda_sm.zig147-167](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L147-L167)

## Known Limitations

As noted in the source documentation, the current implementation has several constraints:

- **No Coalescing**: When an extent is freed, it is simply appended to the list. The system does not currently check if the freed extent is adjacent to existing free extents to merge them, which can lead to fragmentation over time [src/kernel/fs/coda_sm.zig172](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L172-L172)
- **Fixed Flush Buffer**: The `flushToDisk` implementation currently uses a fixed 4096-byte buffer (`conf.BASE_IO_BUF_SIZE`), which limits the number of free extents that can be persisted to approximately 255 entries (4096 / 16 bytes per Extent) [src/kernel/fs/coda_sm.zig197-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L197-L212)
- **First-Fit Only**: The allocator does not attempt to find the "best" fit, which might leave small, unusable gaps in the disk space [src/kernel/fs/coda_sm.zig146](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L146-L146)

**Sources:**[src/kernel/fs/coda_sm.zig15-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L15-L16)[src/kernel/fs/coda_sm.zig172](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L172-L172)[src/kernel/fs/coda_sm.zig197-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_sm.zig#L197-L212)