# Boot Process
Relevant source files
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm)

The CadenzaOS boot process is a multi-stage sequence that transitions the system from a legacy BIOS environment into a 64-bit Long Mode kernel. This sequence handles hardware discovery, memory management initialization, and the restoration of the CodaFS filesystem before launching the multitasking scheduler.

### High-Level Boot Sequence

The boot sequence is divided into three primary phases:

1. **Stage 1 (MBR):** The first 512 bytes of the disk, responsible for loading Stage 2.
2. **Stage 2 (Bootloader):** A sophisticated 16-bit/32-bit assembly routine that prepares the CPU for 64-bit execution.
3. **Kernel Initialization (kmain):** The Zig-based entry point that initializes high-level system services.

#### Boot Flow Overview

The following diagram illustrates the transition from hardware reset to the operational kernel shell.

**Diagram: System Initialization Flow**

[Flowchart Diagram]

**Sources:**[src/stage2/stage2.asm1-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L1-L15)[src/kernel/kernel.zig168-178](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L168-L178)[src/kernel/kernel.zig201-220](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L201-L220)

---

### Stage 1 and Stage 2 Bootloader

The bootloader handles the "heavy lifting" of x86 architecture transitions. Stage 1 (MBR) is limited by the 512-byte sector size and exists solely to pull `stage2.asm` into memory. Stage 2 then performs critical hardware setup that cannot be easily done in 64-bit mode, such as BIOS `int 0x15` calls.

Key responsibilities of Stage 2:

- **Memory Discovery:** Uses BIOS E820 services to map physical RAM [src/stage2/stage2.asm70-98](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L70-L98)
- **Kernel Loading:** Reads the kernel binary from disk into physical address `0x100000` (1 MiB) using ATA PIO [src/stage2/stage2.asm188-203](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L188-L203)
- **Paging:** Sets up a 4-level page table (PML4, PDPT, PD) to provide identity mapping and the higher-half kernel mapping at `0xFFFFFFFF80000000`[src/stage2/stage2.asm33-36](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L33-L36)[src/stage2/stage2.asm217-255](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L217-L255)
- **Mode Switching:** Transitions from 16-bit Real Mode to 32-bit Protected Mode, and finally to 64-bit Long Mode [src/stage2/stage2.asm133-141](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L133-L141)

For detailed implementation of the assembly stages, see [Stage 1 and Stage 2 Bootloader](/GlenMeehan/CadenzaOS/2.1-stage-1-and-stage-2-bootloader).

**Sources:**[src/stage2/stage2.asm1-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L1-L15)[src/stage2/stage2.asm58-62](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L58-L62)

---

### Kernel Initialization (kmain)

Once the CPU enters `kernel_entry`, it is in 64-bit Long Mode. The kernel immediately relocates the stack to a safe region in the `.bss` section [src/kernel/kernel.zig178-188](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L178-L188) The `kmain` function then orchestrates the initialization of the Zig runtime and system-level drivers.

**Diagram: kmain Code Entity Mapping**

[Flowchart Diagram]

The initialization sequence follows a strict order to ensure dependencies are met:

1. **Memory Management:** The `E820Store` is ingested to initialize the `FrameAllocator` and its tracking `Bitmap`[src/kernel/kernel.zig250-265](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L250-L265)
2. **Interrupts:** The Interrupt Descriptor Table (IDT) is populated with stubs from `irq_stubs.asm` and the Programmable Interrupt Controller (PIC) is remapped [src/kernel/kernel.zig197-198](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L197-L198)[src/kernel/interrupts/irq_stubs.asm76-95](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L76-L95)
3. **Filesystem:** The kernel probes for a `CodaFs` signature on the disk. If found, it restores the system state; otherwise, it performs a `mkfs` to initialize the RAM-backed filesystem [src/kernel/kernel.zig204-225](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L204-L225)
4. **Multitasking:** The scheduler is initialized, and the shell is registered as the primary system task [src/kernel/kernel.zig325-335](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L325-L335)

For details on the kernel's early lifecycle, see [Kernel Initialization (kmain)](/GlenMeehan/CadenzaOS/2.2-kernel-initialization-(kmain)).

**Sources:**[src/kernel/kernel.zig5-12](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L5-L12)[src/kernel/kernel.zig178-220](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/kernel.zig#L178-L220)[src/kernel/interrupts/irq_stubs.asm1-7](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L1-L7)