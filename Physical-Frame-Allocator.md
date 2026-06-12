# Physical Frame Allocator
Relevant source files
- [src/kernel/E820.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig)
- [src/kernel/E820Store.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig)
- [src/kernel/bitmap.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig)
- [src/kernel/boot_info.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig)
- [src/kernel/debug.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/debug.zig)
- [src/kernel/e820_test.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/e820_test.zig)
- [src/kernel/frame_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig)
- [src/kernel/page_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig)

The Physical Frame Allocator is responsible for discovering, tracking, and managing physical RAM frames (4 KiB pages). It transforms the raw BIOS E820 memory map into a structured bitmap that the kernel uses to allocate memory for page tables, task stacks, and system buffers.

### Memory Discovery and Storage

Memory discovery begins with the `BootInfo` structure, which is placed at a fixed physical address (`0x7000`) by the bootloader [src/kernel/boot_info.zig29-31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig#L29-L31) This structure contains the physical address and count of the E820 entries gathered during the boot sequence [src/kernel/boot_info.zig16-27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig#L16-L27)

Because the bootloader's memory might be reclaimed or become invalid, `E820Store.zig` duplicates these entries into a static kernel-owned buffer [src/kernel/E820Store.zig23-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L23-L26) This store provides a stable table for the rest of the kernel via `E820.zig`, which offers bounds-checked access to the entries [src/kernel/E820.zig49-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig#L49-L55)

#### Data Flow: BIOS to Kernel

The following diagram illustrates how memory map data moves from the hardware-probed state into the kernel's internal management structures.

**Memory Map Ingestion Pipeline**

```mermaid
flowchart TD
    subgraph Code_Entity_Space
        C["E820Store.init()"]
        D["E820Store.table"]
        E["E820.getEntry()"]
        F["FrameAllocator.parseUsableMemory()"]
        G["usable_regions"]
    end
    subgraph Bootloader_Space
        A["BIOS_E820_Map"]
        B["BootInfo_at_0x7000"]
    end
    A --> B
    B --> C
    C --> D
    D --> E
    E --> F
    F --> G
```

Sources: [src/kernel/boot_info.zig16-39](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig#L16-L39)[src/kernel/E820Store.zig55-74](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L55-L74)[src/kernel/E820.zig49-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig#L49-L55)[src/kernel/frame_allocator.zig72-106](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L72-L106)

---

### Frame Filtering and Regions

The `FrameAllocator` (located in `frame_allocator.zig`) does not perform allocations itself; rather, it acts as a filter for the E820 map [src/kernel/frame_allocator.zig3-5](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L3-L5) Its primary function, `parseUsableMemory()`, applies two critical rules to the memory map:

1. **Type Filtering**: Only entries of type `1` (Usable RAM) are accepted [src/kernel/frame_allocator.zig79](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L79-L79)
2. **Low Memory Protection**: Regions below 1 MiB are ignored or clamped to avoid BIOS data structures and "holes" in the first megabyte of physical address space [src/kernel/frame_allocator.zig84-88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L84-L88)

Filtered regions are stored in the `usable_regions` array as `Region` structs, which define a `base` and `length`[src/kernel/frame_allocator.zig23-29](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L23-L29)

Sources: [src/kernel/frame_allocator.zig23-34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L23-L34)[src/kernel/frame_allocator.zig72-107](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L72-L107)

---

### Bitmap Tracking (bitmap.zig)

The actual allocation logic resides in `bitmap.zig`. It uses a bitset where `0` represents a free frame and `1` represents a used frame [src/kernel/bitmap.zig4-6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L4-L6)

#### Storage and Capacity

The bitmap is backed by a static 32 KiB array (`bitmap_storage`), which allows tracking up to 262,144 pages, equivalent to 1 GiB of physical RAM [src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L30-L32)

#### Initialization and Reservation

During `init()`, the allocator marks all pages as USED (`0xFF`) by default [src/kernel/bitmap.zig31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L31-L31) It then iterates through the `usable_regions` provided by the `FrameAllocator` and flips those specific pages to FREE [src/kernel/bitmap.zig79-88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L79-L88)

Crucially, the kernel must reserve the memory it already occupies. This is done via `markUsedRange()`, which prevents the allocator from handing out frames that contain the kernel image or the bitmap itself [src/kernel/bitmap.zig97-105](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L97-L105)

**Bitmap Allocation Logic**

```mermaid
flowchart TD
    subgraph Allocation_Logic_in_bitmap_zig ["Allocation_Logic_in_bitmap.zig"]
        C["Free_Bit_Found?"]
        D["markUsed(page_index)"]
        E["Return_Physical_Address"]
        F["Return_null"]
        subgraph Deallocation_Logic
            G["freeFrame(phys_addr)"]
            H["markFree(page_index)"]
            A["allocFrame()"]
            B["findFirstFree()"]
        end
    end
    G --> H
    A --> B
    B --> C
    C --> D
    D --> E
    C --> F
```

Sources: [src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L30-L32)[src/kernel/bitmap.zig65-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L65-L89)[src/kernel/bitmap.zig125-159](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L125-L159)[src/kernel/bitmap.zig162-170](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L162-L170)

---

### PageAllocator Wrapper

`PageAllocator` provides a `std.mem.Allocator` interface compatible with Zig's standard library, wrapping the low-level bitmap functions [src/kernel/page_allocator.zig3-4](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L3-L4)

#### Constraints

The `PageAllocator` is highly specialized and enforces strict constraints to maintain simplicity:

- **Single Page Only**: It only supports requests for exactly one 4 KiB page. Requests for more than one frame or a size larger than 4096 bytes will return `null`[src/kernel/page_allocator.zig59-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L59-L60)
- **Alignment**: Alignments greater than 4096 (12 bits) are rejected [src/kernel/page_allocator.zig56-57](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L56-L57)
- **No Resizing**: The `resize` and `remap` functions always return failure/null, as physical frames are discrete units that cannot be expanded in place [src/kernel/page_allocator.zig70-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L70-L83)[src/kernel/page_allocator.zig107-120](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L107-L120)

#### Interface Implementation

| Function | Internal Call | Description |
| --- | --- | --- |
| `alloc` | `bm.allocFrame()` | Allocates one physical frame and returns its address as a pointer [src/kernel/page_allocator.zig62-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L62-L63) |
| `free` | `bm.freeFrame()` | Converts the pointer back to a physical address and marks it free [src/kernel/page_allocator.zig100-101](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L100-L101) |

Sources: [src/kernel/page_allocator.zig18-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L18-L37)[src/kernel/page_allocator.zig47-64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L47-L64)[src/kernel/page_allocator.zig89-101](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L89-L101)