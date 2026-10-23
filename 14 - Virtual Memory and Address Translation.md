# Virtual Memory and Address Translation
Relevant source files
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig)
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig)

Virtual memory in CadenzaOS is implemented as a higher-half kernel, where the kernel and its associated data structures are mapped into the upper portion of the 64-bit virtual address space. This architecture ensures that the kernel remains consistently accessible regardless of the user-space context while protecting the lower-half address space for application use.

## The Higher-Half Mapping

CadenzaOS utilizes a specific offset to map physical memory into the virtual address space. This offset, defined as `KERNEL_OFFSET`, is set to `0xFFFFFF8000000000`[src/kernel/memory.zig14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L14) This mapping allows the kernel to reference physical memory directly by adding this constant to any physical address.

### Key Memory Regions

The kernel reserves specific virtual address ranges for critical subsystems:

| Region | Virtual Address | Size | Description |
| --- | --- | --- | --- |
| **Kernel Offset** | `0xFFFFFF8000000000` | N/A | Base for higher-half mapping [src/kernel/memory.zig14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L14) |
| **RAM Disk** | `0xFFFFFF8001000000` | 4 MiB | Backing storage for the CodaFS RAM disk [src/kernel/kernel.zig64-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L64-L65) |
| **VGA Buffer** | `0xB8000` (Physical) | 4000 bytes | Identity mapped for early kernel output [src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L19) |

### RAM Disk Mapping

The CodaFS RAM disk is anchored at a fixed virtual address defined by `RAMDISK_VIRT_ADDR`[src/kernel/kernel.zig64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L64-L64) The kernel treats this region as a fixed-size array of bytes via `fs_ramdisk_buf`[src/kernel/kernel.zig68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L68-L68) which provides the block device backend for the filesystem before or in lieu of ATA disk access.

**Sources:**[src/kernel/memory.zig14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L14)[src/kernel/kernel.zig64-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L64-L68)[src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L19)

## Address Translation Helpers

To manage the transition between physical and virtual addresses, `memory.zig` provides two primary helper functions. These functions perform simple arithmetic based on the `KERNEL_OFFSET`.

- **`physToVirt(phys: usize) -> usize`**: Converts a physical address to a higher-half virtual address by adding the `KERNEL_OFFSET`[src/kernel/memory.zig21-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L21-L23)
- **`virtToPhys(virt: usize) -> usize`**: Converts a higher-half virtual address back to its physical counterpart by subtracting the `KERNEL_OFFSET`[src/kernel/memory.zig26-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L26-L28)

### Translation Logic Diagram

This diagram illustrates the flow of address conversion between the physical hardware space and the kernel's virtual space.

**Address Conversion Flow**

```

```

**Sources:**[src/kernel/memory.zig21-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L21-L28)

## Freestanding Memory Routines

Because CadenzaOS is built in freestanding mode (without a standard C library), the Zig compiler and the `std` library require manual implementations of basic memory manipulation functions. These are exported so the linker can resolve them when the compiler generates implicit calls for operations like struct copying or array initialization.

- **`memcpy`**: A simple byte-wise copy from source to destination [src/kernel/memory.zig36-42](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L36-L42)
- **`memset`**: Fills a block of memory with a specific byte value [src/kernel/memory.zig46-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L46-L52)
- **`memmove`**: Handles overlapping memory regions by checking the relative positions of the destination and source pointers [src/kernel/kernel.zig89-106](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L89-L106)
- **`eqlNoSimd`**: A utility for element-by-element comparison of slices without using SIMD instructions, ensuring compatibility across different CPU states [src/kernel/memory.zig60-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L60-L69)

### Code Entity Mapping: Memory Operations

This diagram bridges the functional requirements of the freestanding environment to the specific implementations in the codebase.

**Freestanding Implementation Mapping**

```

```

**Sources:**[src/kernel/memory.zig34-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L34-L69)[src/kernel/kernel.zig89-106](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L89-L106)

## Implementation Details

### Data Flow in Memory Initialization

During `kmain`, the kernel initializes the RAM disk and early heap. The `fs_ramdisk_buf` is mapped directly to the `RAMDISK_VIRT_ADDR` using `@ptrFromInt`[src/kernel/kernel.zig68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L68-L68)

1. **BSS Clearing**: The kernel uses `@memset` to zero-initialize the `heap_buffer` and the `fs_ramdisk_buf`[src/kernel/kernel.zig200-201](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L200-L201)
2. **Pointer Anchoring**: The global variable `fs_ramdisk_buf` is a pointer to an array of size `RAMDISK_SIZE` (4 MiB) [src/kernel/kernel.zig65-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L65-L68)
3. **VGA Access**: The VGA text buffer is accessed via a volatile pointer at physical address `0xB8000`[src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L19)

**Memory Subsystem Interaction**

```

```

**Sources:**[src/kernel/kernel.zig57-71](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L57-L71)[src/kernel/kernel.zig200-201](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L200-L201)[src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L19)[src/kernel/memory.zig14-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L14-L28)