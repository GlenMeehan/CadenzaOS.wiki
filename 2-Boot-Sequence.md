# Boot Sequence
Relevant source files
- [src/boot/boot.asm](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm)

The CadenzaOS boot sequence is a multi-stage process that transitions the system from the initial 16-bit BIOS environment to a 64-bit higher-half Zig kernel. This process involves hardware initialization, memory map detection, the transition through Protected and Long modes, and finally the handoff to the kernel's initialization logic.

### High-Level Boot Flow

The following diagram illustrates the progression from physical hardware to the kernel shell.

**Boot Sequence Overview**

```

```

**Sources:**[src/boot/boot.asm5-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm#L5-L10)[src/stage2/stage2.asm3-11](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L3-L11)[src/kernel/kernel.zig185-188](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L185-L188)[src/kernel/kernel.zig194-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L194-L212)

---

### Stage 1: The MBR (boot.asm)

The BIOS loads the first 512-byte sector of the disk into memory at address `0x7C00`. This stage is written in 16-bit x86 assembly. Its primary responsibility is to use BIOS Interrupt `0x13` to load the larger Stage 2 bootloader from the sectors immediately following the MBR.

- **Load Address:**`0x7C00`[src/boot/boot.asm16](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm#L16-L16)
- **Action:** Reads 20 sectors (10 KiB) from the disk into memory at `0x7E00`[src/boot/boot.asm22-29](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm#L22-L29)
- **Handoff:** Jumps to `0x7E00` to begin Stage 2 execution [src/boot/boot.asm31](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm#L31-L31)

For details, see [Stage 1 and Stage 2 Bootloaders](/GlenMeehan/CadenzaOS/2.1-stage-1-and-stage-2-bootloaders).

---

### Stage 2: Mode Transition and Kernel Loading (stage2.asm)

Stage 2 handles the complex transition from 16-bit Real Mode to 64-bit Long Mode. It performs critical hardware discovery and prepares the environment for the Zig kernel.

**Stage 2 Responsibilities:**

1. **Memory Mapping:** Queries the BIOS via `E820` to determine the physical memory layout, storing it at `E820_BUF`[src/stage2/stage2.asm7-9](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L7-L9)[src/stage2/stage2.asm33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L33-L33)
2. **Graphics Init:** Initializes VESA graphics mode based on `GRAPHICS_MODE_SEL` or falls back to VGA text mode [src/stage2/stage2.asm51-56](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L51-L56)
3. **Kernel Loading:** Reads the kernel binary from disk into physical memory at `KERNEL_LOAD_PHYS` (1 MiB) [src/stage2/stage2.asm37](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L37-L37)[src/stage2/stage2.asm154-156](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L154-L156)
4. **Paging:** Sets up a minimal 4-level page table (`PML4_ADDR`, `PDPT_ADDR`, `PD_ADDR`) to identity map low memory and mirror the kernel to `KERNEL_OFFSET`[src/stage2/stage2.asm36-49](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L36-L49)
5. **Long Mode:** Activates paging and enters 64-bit mode before enabling SSE [src/stage2/stage2.asm10-11](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L10-L11)
6. **Boot Info:** Populates a `BOOT_INFO_ADDR` structure at `0x7000` to pass hardware metadata to the kernel via the `RDI` register [src/stage2/stage2.asm59-73](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L59-L73)

For details, see [Stage 1 and Stage 2 Bootloaders](/GlenMeehan/CadenzaOS/2.1-stage-1-and-stage-2-bootloaders).

**Stage 2 Code Entity Mapping**

```

```

**Sources:**[src/stage2/stage2.asm156](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L156-L156)[src/stage2/stage2.asm33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L33-L33)[src/stage2/stage2.asm51](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L51-L51)[src/stage2/stage2.asm45](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L45-L45)[src/stage2/stage2.asm73](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L73-L73)[src/stage2/stage2.asm36](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm#L36-L36)

---

### Kernel Initialization (kmain)

Once the kernel entry point is reached, the system is in 64-bit mode with a higher-half mapping. The kernel, written in Zig, takes over to initialize high-level subsystems.

**Initialization Phases:**

- **Serial Init:** Immediately initializes the UART serial driver to capture early boot logs [src/kernel/kernel.zig196](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L196-L196)
- **Stack Pivot:** The kernel uses a dedicated 16 KiB array `kmain_stack` in the `.bss` section [src/kernel/kernel.zig83](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L83-L83)
- **Memory Management:** Initializes the `fba` (FixedBufferAllocator) for early heap needs and sets up the `bm` (bitmap) for frame allocation [src/kernel/kernel.zig66](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L66-L66)[src/kernel/kernel.zig9-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L9-L10)
- **Hardware Abstraction:** Sets up the `idt` (Interrupt Descriptor Table), remaps the `pic`, and probes for `ata` disk devices [src/kernel/kernel.zig26-28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L26-L28)[src/kernel/kernel.zig39](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L39-L39)
- **Filesystem:** Mounts `fs_global` (CodaFS) using either the `RAMDISK_VIRT_ADDR` or physical ATA [src/kernel/kernel.zig70-77](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L70-L77)
- **Multitasking:** Initializes the `scheduler` and launches the interactive `shell` via `shellTaskWrapper`[src/kernel/kernel.zig40](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L40-L40)[src/kernel/kernel.zig154-160](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L154-L160)

For details, see [Kernel Initialization (kmain)](/GlenMeehan/CadenzaOS/2.2-kernel-initialization-(kmain)).

**Kernel Entry Mapping**

```

```

**Sources:**[src/kernel/kernel.zig185](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L185-L185)[src/kernel/kernel.zig194](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L194-L194)[src/kernel/kernel.zig83](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L83-L83)[src/kernel/kernel.zig66](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L66-L66)[src/kernel/kernel.zig154](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L154-L154)[src/kernel/kernel.zig45](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L45-L45)[src/kernel/kernel.zig26](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L26-L26)[src/kernel/kernel.zig77](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L77-L77)

---

**Sources:**

- [src/boot/boot.asm](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/boot/boot.asm)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/stage2/stage2.asm)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig)