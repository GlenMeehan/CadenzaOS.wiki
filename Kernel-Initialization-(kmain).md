# Kernel Initialization (kmain)
Relevant source files
- [src/kernel/E820.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig)
- [src/kernel/boot_info.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig)
- [src/kernel/debug.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/debug.zig)
- [src/kernel/e820_test.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/e820_test.zig)
- [src/kernel/globals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/globals.zig)
- [src/kernel/kernel.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig)

The `kmain` function serves as the primary entry point for the CadenzaOS kernel after the bootloader hands over control. It is responsible for transitioning the system from a minimal boot state to a fully functional multitasking environment. This involves setting up a permanent stack, initializing memory management, probing the filesystem, configuring hardware interrupts, and launching the task scheduler.

### Stack Relocation and Early BSS

Upon entry, the kernel immediately relocates the stack to a dedicated 16 KiB array `kmain_stack` defined in the `.bss` section [src/kernel/kernel.zig77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L77-L77) This ensures the kernel operates on a safe, known memory region rather than the temporary stack provided by the bootloader. The relocation is performed using inline assembly to move the calculated `new_sp` into the `%%rsp` register [src/kernel/kernel.zig187-194](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L187-L194) Following relocation, early memory regions including the `heap_buffer` and `fs_ramdisk_buf` are zeroed out to ensure a clean state [src/kernel/kernel.zig200-201](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L200-L201)

### Memory Discovery and Allocation Setup

The kernel ingests hardware memory information through a multi-step pipeline to establish the physical frame allocator.

1. **E820 Ingestion**: The `E820Store` module copies the BIOS memory map from the `BootInfo` structure (located at physical address `0x7000`) into a stable kernel buffer [src/kernel/E820Store.zig55-74](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L55-L74)
2. **Safe Access**: `E820.zig` provides a safe, bounds-checked interface to these entries [src/kernel/E820.zig49-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig#L49-L55)
3. **Frame Allocator Initialization**: The kernel uses these entries to initialize the `FrameAllocator` and its tracking `Bitmap`.
4. **Memory Reservation**: The kernel marks critical regions as "reserved" in the bitmap to prevent them from being allocated to tasks. This includes:

- The kernel image and stack.
- Page tables (`PAGE_TABLE_BYTES`) [src/kernel/kernel.zig44](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L44-L44)
- The RAM disk (`RAMDISK_SIZE`) [src/kernel/kernel.zig65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L65-L65)

**Kernel Memory Initialization Flow**

| Component | Code Entity | Responsibility |
| --- | --- | --- |
| **Boot Info** | `BootInfo`[src/kernel/boot_info.zig16-27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig#L16-L27) | Raw physical pointers from bootloader at `0x7000`. |
| **Memory Store** | `E820Store`[src/kernel/E820Store.zig25-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L25-L26) | Internalizes E820 table to `.bss` via `copyFromBootInfo`. |
| **Map Interface** | `E820`[src/kernel/E820.zig15-20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig#L15-L20) | Provides `E820Entry` structures and iterator. |
| **Allocator** | `FrameAllocator` | Manages physical page frames based on `E820` usable regions. |

**Sources:**[src/kernel/kernel.zig185-201](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L185-L201)[src/kernel/E820Store.zig1-74](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820Store.zig#L1-L74)[src/kernel/boot_info.zig1-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/boot_info.zig#L1-L40)[src/kernel/E820.zig1-56](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/E820.zig#L1-L56)

### Filesystem Probe and Restore Pipeline

CadenzaOS attempts to restore the system state from the disk before falling back to a fresh initialization.

1. **Disk Probing**: The kernel uses the ATA driver to check for an existing CodaFS signature at `PARTITION_START_LBA`[src/kernel/kernel.zig206](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L206-L206)
2. **Mount/Restore**: If a filesystem is found, the kernel mounts it. If the `FLAG_DIRTY` bit is set in the superblock, it triggers a recovery sequence.
3. **RAM Disk Synchronization**: The CodaFS instance is backed by the `fs_ramdisk_buf` at the fixed virtual address `0xFFFFFF8001000000`[src/kernel/kernel.zig64-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L64-L68)
4. **Early Heap**: A `FixedBufferAllocator` is initialized using the 4 MiB `heap_buffer` to provide the `allocator` used during the remainder of the boot process [src/kernel/kernel.zig57-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L57-L61)

**Sources:**[src/kernel/kernel.zig57-71](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L57-L71)[src/kernel/kernel.zig206-220](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L206-L220)

### Hardware and Interrupt Configuration

Before multitasking can begin, the kernel must configure the CPU's interrupt handling capabilities.

- **IDT Setup**: The Interrupt Descriptor Table is initialized via `idt.init()`, registering exception stubs and IRQ handlers [src/kernel/kernel.zig204](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L204-L204)
- **PIC Remapping**: The 8259A Programmable Interrupt Controllers are remapped to avoid conflicts with CPU exceptions.
- **Driver Registration**: Handlers for the PIT (Timer), Keyboard, and Mouse are registered using assembly stubs (e.g., `irq0_stub`, `irq1_stub`, `irq12_stub`) [src/kernel/kernel.zig46-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L46-L48)
- **Interrupt Enable**: Hardware interrupts are enabled within task contexts (like the shell) using the `sti` instruction [src/kernel/kernel.zig148](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L148-L148)

**Sources:**[src/kernel/kernel.zig46-50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L46-L50)[src/kernel/kernel.zig204](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L204-L204)[src/kernel/idt.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L1-L20)

### Transition to Task Scheduler

The final phase of `kmain` is the transition from a single-threaded execution flow to the round-robin scheduler.

1. **Task Registration**: The kernel registers initial tasks, including the Shell.
2. **Shell Wrapper**: A wrapper function `shellTaskWrapper` is used to launch the `shell.run` loop within a managed task context, ensuring `sti` is called to enable interrupts for the task [src/kernel/kernel.zig146-157](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L146-L157)
3. **Scheduler Start**: The kernel invokes the scheduler's initialization, which performs the first context switch to the highest-priority "Ready" task.

**System Initialization to Scheduler Transition**

```mermaid
flowchart TD
    subgraph Multitasking
        I["scheduler.registerCurrentThreadAsTask()"]
        J["scheduler.registerStaticTask(shellTaskWrapper)"]
        K["scheduler.yield()"]
    end
    subgraph subGraph1 ["Memory & FS"]
        E["E820Store.init()"]
        F["FrameAllocator Init"]
        G["ata.checkFileSystem()"]
        H["CodaFs.mount()"]
    end
    subgraph subGraph0 ["Early Init"]
        A["kernel_entry()"]
        B["kmain()"]
        C["Relocate Stack (kmain_stack)"]
        D["idt.init()"]
    end
    A --> B
    B --> C
    C --> D
    D --> E
    E --> F
    F --> G
    G --> H
    H --> I
    I --> J
    J --> K
```

**Sources:**[src/kernel/kernel.zig146-157](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L146-L157)[src/kernel/kernel.zig175-180](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L175-L180)[src/kernel/scheduler.zig1-30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L1-L30)

### Early Debugging and Panic Handling

CadenzaOS provides a kernel-local `panic` handler that renders a "Red Screen of Death" via the VGA driver. It captures the error message and the return address of the failure, then halts the CPU using `cli; hlt`[src/kernel/kernel.zig116-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L116-L142)

For early bring-up, the `debug.zig` and `e820_test.zig` modules provide raw memory inspection tools to verify the BIOS E820 table before the full memory management system is online. `debug.dumpFirstEntries` reads directly from physical address `0x0009_0000`[src/kernel/debug.zig26-73](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/debug.zig#L26-L73) while `e820_test.zig` provides diagnostic printing for the `E820Entry` structures [src/kernel/e820_test.zig24-39](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/e820_test.zig#L24-L39)

**Sources:**[src/kernel/kernel.zig116-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/kernel.zig#L116-L142)[src/kernel/debug.zig1-73](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/debug.zig#L1-L73)[src/kernel/e820_test.zig1-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/e820_test.zig#L1-L40)