# Boot Process
Relevant source files
- [src/boot/boot.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm)

The CadenzaOS boot process is a multi-stage sequence that transitions the system from a legacy BIOS environment into a 64-bit Long Mode kernel. This sequence handles hardware discovery, memory management initialization, and the restoration of the CodaFS filesystem before launching the multitasking scheduler.

### High-Level Boot Sequence

The boot sequence is divided into three primary phases:

1. **Stage 1 (MBR):** The first 512 bytes of the disk, responsible for loading Stage 2 [src/boot/boot.asm5-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L5-L10)
2. **Stage 2 (Bootloader):** A sophisticated 16-bit/32-bit assembly routine that prepares the CPU for 64-bit execution [src/stage2/stage2.asm3-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L3-L15)
3. **Kernel Initialization (kmain):** The Zig-based entry point that initializes high-level system services [src/kernel/kernel.zig3-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L3-L12)

#### Boot Flow Overview

The following diagram illustrates the transition from hardware reset to the operational kernel shell.

**Diagram: System Initialization Flow**

```mermaid
flowchart TD
    subgraph subGraph2 ["Kernel Space (64-bit)"]
        KENTRY["kernel_entry (kernel.zig)"]
        KMAIN["kmain()"]
        MEM["Memory & IDT Init"]
        FS["CodaFS Mount/Restore"]
        SCHED["Scheduler Start"]
        SHELL["The Composer (Shell)"]
    end
    subgraph subGraph1 ["Bootloader Space (Real/Protected/Long Mode)"]
        S2["Stage 2 (stage2.asm)"]
        E820["E820 Memory Probing"]
        GDT["GDT & Protected Mode"]
        KLOAD["ATA Kernel Loading (1 MiB)"]
        PAGET["Page Table Construction"]
        LMODE["Long Mode Transition"]
    end
    subgraph subGraph0 ["Firmware Space"]
        BIOS["BIOS (POST)"]
        MBR["Stage 1 (boot.asm)"]
    end
    BIOS --> MBR
    MBR --> S2
    S2 --> E820
    E820 --> GDT
    GDT --> KLOAD
    KLOAD --> PAGET
    PAGET --> LMODE
    LMODE --> KENTRY
    KENTRY --> KMAIN
    KMAIN --> MEM
    MEM --> FS
    FS --> SCHED
    SCHED --> SHELL
```

**Sources:**[src/boot/boot.asm1-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L1-L10)[src/stage2/stage2.asm1-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L1-L15)[src/kernel/kernel.zig175-185](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L175-L185)[src/kernel/kernel.zig203-230](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L203-L230)

---

### Stage 1 and Stage 2 Bootloader

The bootloader handles the "heavy lifting" of x86 architecture transitions. Stage 1 (MBR) is limited by the 512-byte sector size and exists solely to pull `stage2.asm` into memory from disk using BIOS interrupt `0x13`[src/boot/boot.asm19-31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L19-L31) Stage 2 then performs critical hardware setup that cannot be easily done in 64-bit mode, such as BIOS `int 0x15` calls.

Key responsibilities of Stage 2:

- **Memory Discovery:** Uses BIOS E820 services to map physical RAM and stores the count at `MMAP_COUNT`[src/stage2/stage2.asm70-98](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L70-L98)
- **Kernel Loading:** Reads the kernel binary from disk into physical address `0x00100000` (1 MiB) using ATA PIO [src/stage2/stage2.asm188-203](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L188-L203)
- **Paging:** Sets up a 4-level page table (PML4, PDPT, PD) to provide identity mapping and the higher-half kernel mapping at `0xFFFFFFFF80000000`[src/stage2/stage2.asm33-36](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L33-L36)[src/stage2/stage2.asm217-255](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L217-L255)
- **Mode Switching:** Transitions from 16-bit Real Mode to 32-bit Protected Mode, and finally to 64-bit Long Mode [src/stage2/stage2.asm133-141](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L133-L141)

For detailed implementation of the assembly stages, see [Stage 1 and Stage 2 Bootloader](/GlenMeehan/CadenzaOS/2.1-stage-1-and-stage-2-bootloader).

**Sources:**[src/boot/boot.asm16-31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L16-L31)[src/stage2/stage2.asm1-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L1-L15)[src/stage2/stage2.asm58-62](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L58-L62)

---

### Kernel Initialization (kmain)

Once the CPU enters `kernel_entry`, it is in 64-bit Long Mode. The kernel immediately relocates the stack to `kmain_stack`, a safe region in the `.bss` section [src/kernel/kernel.zig77-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L77-L78)[src/kernel/kernel.zig185-194](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L185-L194) The `kmain` function then orchestrates the initialization of the Zig runtime and system-level drivers.

**Diagram: kmain Code Entity Mapping**

```mermaid
flowchart LR
    subgraph Files
        K_FILE["kernel.zig"]
        IDT_FILE["idt.zig"]
        FA_FILE["frame_allocator.zig"]
        ATA_FILE["drivers/ata.zig"]
        SCHED_FILE["scheduler.zig"]
    end
    subgraph subGraph0 ["Initialization Steps"]
        S1["Stack Relocation"]
        KMAIN["kmain()"]
        IDT["IDT Setup"]
        PMM["Physical Memory Manager"]
        FS_PROBE["CodaFS Probe"]
        SCHED["Round-Robin Scheduler"]
    end
    S1 --> KMAIN
    KMAIN --> IDT
    KMAIN --> PMM
    KMAIN --> FS_PROBE
    KMAIN --> SCHED
    KMAIN -.-> K_FILE
    IDT -.-> IDT_FILE
    PMM -.-> FA_FILE
    FS_PROBE -.-> ATA_FILE
    SCHED -.-> SCHED_FILE
```

The initialization sequence follows a strict order to ensure dependencies are met:

1. **Memory Management:** The `E820Store` is ingested to initialize the `FrameAllocator` and its tracking `Bitmap`[src/kernel/kernel.zig9-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L9-L10)
2. **Interrupts:** The Interrupt Descriptor Table (IDT) is populated and the Programmable Interrupt Controller (PIC) is remapped [src/kernel/kernel.zig204-205](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L204-L205)[src/kernel/kernel.zig28-29](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L28-L29)
3. **Filesystem:** The kernel probes for a `CodaFs` signature on the disk via `AtaBlockDevice`. If found, it restores the system state; otherwise, it performs a `mkfs` to initialize the RAM-backed filesystem [src/kernel/kernel.zig206-225](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L206-L225)
4. **Multitasking:** The `scheduler` is initialized, and the `shellTaskWrapper` is registered to launch the interactive shell [src/kernel/kernel.zig146-157](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L146-L157)[src/kernel/kernel.zig310-320](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L310-L320)

For details on the kernel's early lifecycle, see [Kernel Initialization (kmain)](/GlenMeehan/CadenzaOS/2.2-kernel-initialization-(kmain)).

**Sources:**[src/kernel/kernel.zig5-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L5-L12)[src/kernel/kernel.zig185-225](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L185-L225)[src/stage2/stage2.asm39-50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L39-L50)