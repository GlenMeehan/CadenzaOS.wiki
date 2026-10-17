# Boot Pipeline
Relevant source files

- [linker.ld](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/linker.ld)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/kernel.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm)

## Purpose and Scope

This section outlines the boot sequence of CadenzaOS, tracing execution from the Master Boot Record (MBR) and `stage2.asm` through the higher-half linker layout (`linker.ld`), hardware configuration handoff via `BootInfo`, and final initialization in `kernel.zig`'s `kmain()`. As a parent page, this document provides a high-level architectural overview; detailed implementation details are available in the linked child pages.

Sources: `src/kernel/kernel.zig:1-51`, `src/stage2/stage2.asm:1-54`, `linker.ld:1-50`

---

## Boot Sequence Architecture

The following diagram illustrates the major phases of the CadenzaOS boot pipeline from raw hardware reset to kernel execution, associating system roles with explicit source files and entry symbols.

[Flowchart Diagram]

Sources: `src/stage2/stage2.asm:1-180`, `src/kernel/kernel.zig:1-51`, `linker.ld:1-10`

---

## 2.1 Stage1/Stage2 Bootloader & Linker Layout

The bootstrap process begins in 16-bit real mode via the MBR, loading `src/stage2/stage2.asm`. To read the kernel image from disk without 16-bit segment limitations, stage 2 transitions briefly into Unreal Mode by loading a flat 4 GiB data descriptor into segment registers while retaining 16-bit real mode instruction execution [src/stage2/stage2.asm#151-180](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L151-L180)

During this phase, stage 2 queries the BIOS for physical memory layout using `INT 15h, E820` and collects VESA VBE mode configurations for graphical rendering. It then builds early page tables (PML4, PDPT, PD, PT) covering both identity maps and higher-half mappings, enables PAE and Long Mode via CR4 and EFER MSR, and jumps into 64-bit long mode. The higher-half kernel layout is governed by `linker.ld`, which links code at virtual address `0xFFFFFF8000000000` while loading physically at `0x00100000` (1 MiB) [linker.ld#1-21](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/linker.ld#L1-L21)

For detailed implementation instructions, see [Stage1/Stage2 Bootloader & Linker Layout](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/2.1?branch=main).

Sources: `src/stage2/stage2.asm:1-766`, `linker.ld:1-50`

---

## 2.2 Kernel Initialization (kmain)

Upon entering 64-bit long mode, execution transfers to `kernel_entry` and subsequently into `kmain()` within `src/kernel/kernel.zig`. Early execution sets up freestanding runtime support, initializes the fixed-buffer bootstrap heap allocator (`heap_buffer`), discovers physical memory frames via the bitmap allocator, and establishes permanent kernel and task stacks [src/kernel/kernel.zig#71-116](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/kernel.zig#L71-L116)

`kmain()` proceeds to probe and mount storage devices, initialize the RAM-backed CodaFS instance (`fs_global`), configure the local APIC and interrupt descriptor table (`idt.zig`), start timer subsystems, register default tasks, and finally hand off control to the interactive user shell loop via `shell.run()`[src/kernel/kernel.zig#1-51](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/kernel.zig#L1-L51)

For detailed initialization phases, see [Kernel Initialization (kmain)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/2.2?branch=main).

Sources: `src/kernel/kernel.zig:1-192`

---

## 2.3 Boot Info & E820 Memory Map

Hardware enumeration data collected during the 16-bit bootloader phases is organized into a shared `BootInfo` structure located at `0x7000`[src/stage2/stage2.asm#8-52](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/stage2/stage2.asm#L8-L52) This structure includes memory map entry counts, framebuffer descriptors, and disk parameters.

When the kernel initializes, the raw structures are parsed by `boot_info.zig`, `E820.zig`, and `E820Store.zig` to construct a reliable physical memory map. This map dictates which memory ranges are available for the frame allocator versus those reserved for hardware, MMIO, or ACPI structures. Debug helpers and test suites (`e820_test.zig`) validate these structures during early boot.

For a comprehensive breakdown of memory structures, see [Boot Info & E820 Memory Map](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/2.3?branch=main).

Sources: `src/kernel/boot_info.zig`, `src/kernel/E820.zig`, `src/kernel/E820Store.zig`, `src/kernel/e820_test.zig`