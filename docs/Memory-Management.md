# Memory Management
Relevant source files
- [src/kernel/E820Store.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig)
- [src/kernel/bitmap.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig)
- [src/kernel/frame_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig)
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig)
- [src/kernel/page_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig)

CadenzaOS implements a multi-layered memory management system designed to transition the system from BIOS-provided memory maps to a structured environment using physical frame tracking and virtual address translation. The system utilizes a higher-half kernel design, mapping physical memory into a virtual address space to simplify kernel-mode access.

### System Layers

The memory subsystem is divided into three primary functional layers:

1. **Physical Discovery**: Parsing the BIOS E820 map to identify usable RAM regions and storing them in kernel-owned memory.
2. **Frame Allocation**: Tracking physical 4 KiB pages using a bitset to manage availability.
3. **Virtual Mapping**: Providing translation helpers and maintaining the higher-half kernel offset.

### Memory Management Flow

The following diagram illustrates the relationship between the hardware-provided memory map and the software entities that manage it.

**Memory Management Entity Map**

```

```

Sources: [src/kernel/frame_allocator.zig68-107](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L68-L107)[src/kernel/bitmap.zig65-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L65-L89)[src/kernel/page_allocator.zig27-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L27-L37)[src/kernel/memory.zig21-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L21-L23)[src/kernel/E820Store.zig48-74](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L48-L74)

---

## Physical Frame Allocator

The physical layer is responsible for identifying which parts of the system's RAM are safe to use. This process begins with `E820Store.zig`, which copies the bootloader-provided memory map into a stable, kernel-owned `table`[src/kernel/E820Store.zig25-74](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L25-L74) The `FrameAllocator` then filters this map to find "Type 1" (usable) RAM, ensuring no allocations occur in the first 1 MiB to avoid BIOS data structures [src/kernel/frame_allocator.zig72-84](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L72-L84)

A global bitset, defined as `bitmap_storage` in `bitmap.zig`, tracks the state of every 4 KiB frame. Each bit represents a page: `0` for free and `1` for used [src/kernel/bitmap.zig4-6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L4-L6) The current implementation supports up to 1 GiB of RAM using a static 32 KiB bitmap [src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L30-L32)

For Zig-idiomatic memory management, the `PageAllocator` struct wraps the low-level bitmap functions to provide a `std.mem.Allocator` interface [src/kernel/page_allocator.zig27-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L27-L37)

**Key Components:**

- **E820Store**: Copies and stabilizes the E820 memory map [src/kernel/E820Store.zig1-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L1-L13)
- **FrameAllocator**: Parses E820 entries and filters usable regions [src/kernel/frame_allocator.zig40-107](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L40-L107)
- **Bitmap**: Manages the allocation and deallocation of 4 KiB frames [src/kernel/bitmap.zig154-170](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L154-L170)
- **PageAllocator**: A thin wrapper for single-page allocations [src/kernel/page_allocator.zig18-121](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L18-L121)

For details, see [Physical Frame Allocator](/GlenMeehan/CadenzaOS/3.1-physical-frame-allocator).

Sources: [src/kernel/E820Store.zig1-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L1-L13)[src/kernel/frame_allocator.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/frame_allocator.zig#L1-L12)[src/kernel/bitmap.zig1-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/bitmap.zig#L1-L17)[src/kernel/page_allocator.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/page_allocator.zig#L1-L12)

---

## Virtual Memory and Address Translation

CadenzaOS operates in a higher-half virtual address space. The kernel is mapped starting at the `KERNEL_OFFSET` of `0xFFFFFF8000000000`[src/kernel/memory.zig14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L14) This design allows the kernel to reside in the upper portion of the 64-bit address space while leaving the lower portion available for user-mode processes.

The system provides `physToVirt` and `virtToPhys` helpers to perform direct-map conversions between physical and virtual addresses [src/kernel/memory.zig21-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L21-L28) Additionally, because the kernel is built in freestanding mode, `memory.zig` exports basic memory routines like `memcpy` and `memset` which are required by the Zig standard library and compiler intrinsics [src/kernel/memory.zig36-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L36-L52)

**Address Translation Logic**

```

```

Sources: [src/kernel/memory.zig14-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L28)

For details, see [Virtual Memory and Address Translation](/GlenMeehan/CadenzaOS/3.2-virtual-memory-and-address-translation).

Sources: [src/kernel/memory.zig1-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L1-L13)

---

## Memory Routines

The following table summarizes the core memory manipulation functions available within the kernel:

| Function | File | Description |
| --- | --- | --- |
| `physToVirt` | `memory.zig` | Converts a physical address to a higher-half virtual address [src/kernel/memory.zig21-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L21-L23) |
| `virtToPhys` | `memory.zig` | Converts a virtual address back to its physical counterpart [src/kernel/memory.zig26-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L26-L28) |
| `memcpy` | `memory.zig` | Byte-wise copy, exported for freestanding Zig [src/kernel/memory.zig36-42](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L36-L42) |
| `memset` | `memory.zig` | Byte-wise set, exported for freestanding Zig [src/kernel/memory.zig46-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L46-L52) |
| `eqlNoSimd` | `memory.zig` | Manual slice comparison without SIMD instructions [src/kernel/memory.zig60-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L60-L69) |
| `outb` / `inb` | `port_io.zig` | Low-level port I/O for hardware communication [src/kernel/port_io.zig8-24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L24) |

Sources: [src/kernel/memory.zig1-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L1-L70)[src/kernel/port_io.zig1-51](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L1-L51)