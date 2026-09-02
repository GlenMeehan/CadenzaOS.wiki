# Memory Management
Relevant source files
- [src/kernel/E820Store.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig)
- [src/kernel/apic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig)
- [src/kernel/bitmap.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig)
- [src/kernel/frame_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/frame_allocator.zig)
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig)
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig)
- [src/kernel/page_allocator.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/port_io.zig)

CadenzaOS implements a multi-tier memory management strategy designed to transition from BIOS-provided physical memory maps to a structured virtual address space. The system relies on a physical frame allocator backed by a bitmap to track 4 KiB pages and uses a higher-half kernel mapping for virtual memory.

### Memory Hierarchy Overview

The memory stack begins with hardware discovery via the E820 map, which is then processed into usable regions. These regions are managed by a bitset where each bit represents a physical frame. Above this, virtual memory utilities provide address translation, dynamic page mapping, and a `std.mem.Allocator` interface for the kernel.

Title: Memory Management Layers

```

```

**Sources:**

- [src/kernel/bitmap.zig1-17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L1-L17)
- [src/kernel/memory.zig1-14](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L1-L14)
- [src/kernel/frame_allocator.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/frame_allocator.zig#L1-L12)
- [src/kernel/page_allocator.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig#L1-L12)

---

### Physical Memory: E820, Frame Allocator, and Bitmap

The foundation of CadenzaOS memory management is the discovery of physical RAM. During boot, Stage 2 detects memory and the kernel later copies these entries into `E820Store.zig`[src/kernel/E820Store.zig3-13](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig#L3-L13) The `FrameAllocator` then parses this table via `parseUsableMemory` to identify usable RAM (Type 1) while avoiding BIOS reserved areas and memory holes below 1 MiB [src/kernel/frame_allocator.zig72-88](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/frame_allocator.zig#L72-L88)

Once usable regions are identified, they are managed by a static 32 KiB bitmap named `bitmap_storage`[src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L30-L32) This bitmap supports up to 1 GiB of RAM, tracking each 4 KiB frame with a single bit (0 for free, 1 for used) [src/kernel/bitmap.zig4-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L4-L15) During initialization, the kernel marks its own code, stacks, and the bitmap's own storage as "used" via `markUsedRange` to prevent the `allocFrame` function from overwriting vital system data [src/kernel/bitmap.zig97-117](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L97-L117) The allocator also supports `allocContiguous` for scenarios requiring multiple adjacent physical pages [src/kernel/bitmap.zig203-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L203-L212)

For details, see [Physical Memory: E820, Frame Allocator, and Bitmap](/GlenMeehan/CadenzaOS/3.1-physical-memory:-e820-frame-allocator-and-bitmap).

Title: Physical Frame Allocation Logic

```mermaid
sequenceDiagram
    participant K as "kernel.zig"
    participant ES as "E820Store.zig"
    participant FA as "frame_allocator.zig"
    participant BM as "bitmap.zig"
    K->>ES: "init()"
    Note over ES: "Copies entries to static table"
    K->>FA: "FrameAllocator.parseUsableMemory()"
    FA->>FA: "Filter Type 1 > 1MB"
    K->>BM: "init(regions)"
    BM->>BM: "markFree(page_index)"
    K->>BM: "markUsedRange(start, end)"
    Note over BM: "bitmap_storage tracks ~262,144 pages"
    K->>BM: "allocFrame()"
    BM-->>K: "returns phys_addr"
```

**Sources:**

- [src/kernel/E820Store.zig55-74](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig#L55-L74)
- [src/kernel/frame_allocator.zig72-106](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/frame_allocator.zig#L72-L106)
- [src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L30-L32)
- [src/kernel/bitmap.zig65-89](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L65-L89)
- [src/kernel/bitmap.zig154-159](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L154-L159)
- [src/kernel/bitmap.zig203-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L203-L212)

---

### Virtual Memory and Address Translation

CadenzaOS operates in a higher-half virtual address space. The kernel is mapped at the `KERNEL_OFFSET` of `0xFFFFFF8000000000`[src/kernel/memory.zig15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L15-L15) This allows the kernel to access physical memory through a direct-map offset, simplifying address translation.

The `memory.zig` module provides core primitives `physToVirt` and `virtToPhys` for translation [src/kernel/memory.zig21-29](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L21-L29) It also implements `mapPage`, which navigates the x86_64 4-level page hierarchy (PML4, PDPT, PD, PT), dynamically allocating intermediate tables using the bitmap allocator if they are missing [src/kernel/memory.zig103-158](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L103-L158) This mechanism is critical for mapping MMIO regions like the LAPIC and IOAPIC at fixed virtual addresses beyond the 1GB huge page coverage [src/kernel/apic.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig#L7-L12)

The `PageAllocator` struct in `page_allocator.zig` provides a `std.mem.Allocator` wrapper around the physical frame allocator [src/kernel/page_allocator.zig27-37](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig#L27-L37) This allocator is restricted to single-page allocations [src/kernel/page_allocator.zig59-60](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig#L59-L60)

For details, see [Virtual Memory and Address Translation](/GlenMeehan/CadenzaOS/3.2-virtual-memory-and-address-translation).

| Entity | Definition / Value | File |
| --- | --- | --- |
| `KERNEL_OFFSET` | `0xFFFFFF8000000000` | [src/kernel/memory.zig15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L15-L15) |
| `PAGE_SIZE` | `4096` bytes | [src/kernel/bitmap.zig24](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L24-L24) |
| `physToVirt` | `phys + KERNEL_OFFSET` | [src/kernel/memory.zig22](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L22-L22) |
| `virtToPhys` | `virt - KERNEL_OFFSET` | [src/kernel/memory.zig27](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L27-L27) |
| `mapPage` | 4-level page table mapper | [src/kernel/memory.zig103](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L103-L103) |
| `PageAllocator` | `std.mem.Allocator` interface | [src/kernel/page_allocator.zig18](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig#L18-L18) |
| `LAPIC_VIRT_BASE` | `0xFFFFFF8100000000` | [src/kernel/apic.zig11](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig#L11-L11) |

**Sources:**

- [src/kernel/memory.zig15-158](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L15-L158)
- [src/kernel/page_allocator.zig1-37](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/page_allocator.zig#L1-L37)
- [src/kernel/bitmap.zig24](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L24-L24)
- [src/kernel/apic.zig7-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig#L7-L12)

---

### Low-Level Memory Operations

Because CadenzaOS runs in a freestanding environment, it provides its own implementations of standard memory routines. The kernel exports `memcpy` and `memset` so the Zig compiler and linker can resolve these symbols for built-in operations [src/kernel/memory.zig37-53](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L37-L53) It also includes `eqlNoSimd`, a simple byte-wise comparison utility [src/kernel/memory.zig61-70](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L61-L70)

For hardware interaction, `port_io.zig` provides assembly wrappers for `inb`, `outb`, `inw`, and `outw` to communicate with I/O ports [src/kernel/port_io.zig7-43](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/port_io.zig#L7-L43)

Title: Low-Level Memory and I/O Primitives

```mermaid
flowchart TD
    subgraph Hardware_Control
        PIO["port_io.zig (outb/inb)"]
        IDT["idt.zig (setGate)"]
        APIC["apic.zig (lapicWrite)"]
    end
    subgraph memory_zig ["memory.zig"]
        MC["memcpy"]
        MS["memset"]
        EQ["eqlNoSimd"]
        FTLB["flushTlb (invlpg)"]
    end
    MC --> MS
    FTLB --> APIC
    PIO --> IDT
```

**Sources:**

- [src/kernel/memory.zig37-70](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L37-L70)
- [src/kernel/memory.zig161-167](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/memory.zig#L161-L167)
- [src/kernel/port_io.zig7-43](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/port_io.zig#L7-L43)
- [src/kernel/idt.zig178-187](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L178-L187)
- [src/kernel/apic.zig25-31](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig#L25-L31)