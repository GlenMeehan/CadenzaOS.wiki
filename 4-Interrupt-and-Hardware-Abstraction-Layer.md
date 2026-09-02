# Interrupt and Hardware Abstraction Layer
Relevant source files
- [src/kernel/E820Store.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig)
- [src/kernel/bitmap.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig)
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig)

The Interrupt and Hardware Abstraction Layer (HAL) in CadenzaOS provides the low-level foundation for interacting with x86_64 hardware. It manages the CPU's response to external events (IRQs) and internal faults (exceptions), while providing a clean interface for I/O port communication and memory address translation.

### Architectural Overview

The HAL is structured as a series of layers that transition from raw assembly stubs to high-level Zig logic. The system uses a 256-entry Interrupt Descriptor Table (IDT) to route vectors to their respective handlers [src/kernel/idt.zig39-48](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L39-L48)

Hardware interrupts are managed by either the legacy 8259A Programmable Interrupt Controller (PIC) or the Advanced Programmable Interrupt Controller (APIC). The choice is governed by the `use_apic` configuration toggle [src/kernel/irupts.zig80-84](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L80-L84)

#### Data Flow: Hardware to Kernel logic

Title: Hardware Interrupt Flow

```

```

Sources: [src/kernel/idt.zig83-93](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L83-L93)[src/kernel/irupts.zig29-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L29-L32)[src/kernel/interrupts/irq_stubs.asm91-110](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm#L91-L110)[src/kernel/irupts.zig92-95](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L92-L95)

---

### IDT, PIC, APIC, and Exception Handling

The core of the interrupt system is defined in `idt.zig`, which manages the 256-entry table required for Long Mode [src/kernel/idt.zig3-14](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L3-L14)

- **IDT Setup**: The kernel installs handlers for the first 32 CPU exceptions (e.g., Page Faults, General Protection Faults) using `setIDTEntry`[src/kernel/idt.zig99-114](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L99-L114) It uses kernel code segment selector `0x08` for exceptions [src/kernel/idt.zig100](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L100-L100) and `0x18` for general gates [src/kernel/idt.zig179](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L179-L179)
- **Assembly Stubs**: `irq_stubs.asm` provides the entry points that save the CPU state. For `irq0_stub` and `isr80_stub`, it pushes all 15 general-purpose registers to the stack before calling Zig logic [src/kernel/interrupts/irq_stubs.asm91-107](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm#L91-L107)[src/kernel/interrupts/irq_stubs.asm139-155](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm#L139-L155)
- **APIC Integration**: The system supports modern APIC-based interrupt delivery. Handlers check `config.timer.use_apic` to determine whether to send End of Interrupt (EOI) to the Local APIC or the legacy PIC [src/kernel/irupts.zig80-84](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L80-L84)
- **Exception Handling**: When a fault occurs, the assembly stubs (`exceptionN_asm`) push a dummy error code if necessary and the vector number [src/kernel/interrupts/irq_stubs.asm202-255](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm#L202-L255) The system then invokes `exceptionHandlerWrapper` which prints diagnostic info to the VGA buffer [src/kernel/idt.zig128-146](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L128-L146)

For details, see [IDT, PIC, APIC, and Exception Handling](/GlenMeehan/CadenzaOS/4.1-idt-pic-apic-and-exception-handling).

---

### IRQ Handlers: Timer, Keyboard, and Mouse

The `irupts.zig` file contains the primary logic for hardware-driven events. These handlers are the "heartbeat" of the OS.

- **Timer (IRQ0)**: Driven by the Programmable Interval Timer (PIT) at a frequency configured via `init_pit`[src/kernel/irupts.zig123-134](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L123-L134) The handler increments a global `ticks` counter [src/kernel/irupts.zig23-31](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L23-L31) updates a VGA uptime display every 100 ticks [src/kernel/irupts.zig36-62](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L36-L62) wakes suspended tasks whose `wake_tick` has passed [src/kernel/irupts.zig66-72](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L66-L72) and triggers preemptive task switching via `scheduler.manager.yield()`[src/kernel/irupts.zig75-77](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L75-L77)
- **Keyboard (IRQ1)**: Reads scancodes from port `0x60` and passes them to the input subsystem via `keyboard.handleScancode`[src/kernel/irupts.zig92-95](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L92-L95)
- **Mouse (IRQ12)**: Handles the 3-byte PS/2 mouse protocol, accumulating bytes into `mouse_packet` until a full update is ready for processing and cursor rendering [src/kernel/irupts.zig137-169](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L137-L169)

For details, see [IRQ Handlers: Timer, Keyboard, and Mouse](/GlenMeehan/CadenzaOS/4.2-irq-handlers:-timer-keyboard-and-mouse).

---

### Device Drivers and Port I/O

The Hardware Abstraction Layer provides a unified way to communicate with peripheral hardware using `port_io.zig` primitives.

- **Port I/O**: The kernel uses `io.inb` for byte reads [src/kernel/irupts.zig94](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L94-L94)`io.outb` for byte writes [src/kernel/irupts.zig84](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L84-L84) and `outw` for word-sized operations.
- **Storage (ATA)**: The ATA driver uses PIO (Programmed I/O) to transfer data between the disk and memory, interacting with command and data registers via port I/O.
- **Serial Communication**: A UART driver provides serial output (COM1) for debugging and logging, acting as a secondary output for the `console.zig` fan-out layer.

Title: Port I/O Abstraction Map

```

```

Sources: [src/kernel/irupts.zig94](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L94-L94)[src/kernel/irupts.zig138](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L138-L138)[src/kernel/irupts.zig129-133](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L129-L133)[src/kernel/irupts.zig84](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L84-L84)

For details, see [Device Drivers: ATA, Keyboard, Mouse, and Serial](/GlenMeehan/CadenzaOS/4.3-device-drivers:-ata-keyboard-mouse-and-serial).

---

### Memory Abstraction

The HAL provides critical address translation and allocation helpers to bridge physical and virtual memory.

- **Physical Discovery**: The kernel copies bootloader-provided E820 entries into a safe, static `table` in `E820Store.zig`[src/kernel/E820Store.zig25-26](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig#L25-L26) This table is then used by the frame allocator to identify usable RAM [src/kernel/E820Store.zig55-74](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig#L55-L74)
- **Page Allocation**: `bitmap.zig` tracks 4 KiB physical frames using a 32 KiB bitset [src/kernel/bitmap.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L30-L32) It provides `allocFrame` to find the first free page [src/kernel/bitmap.zig154-159](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L154-L159) and `allocContiguous` for multi-page requests [src/kernel/bitmap.zig203-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L203-L212)
- **Address Translation**: The kernel uses `physToVirt` and `virtToPhys` helpers to manage the higher-half mapping (starting at `0xFFFFFF8000000000`).

Sources: [src/kernel/E820Store.zig55-74](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/E820Store.zig#L55-L74)[src/kernel/bitmap.zig154-159](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L154-L159)[src/kernel/bitmap.zig203-212](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L203-L212)[src/kernel/irupts.zig1-187](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/irupts.zig#L1-L187)[src/kernel/idt.zig1-187](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/idt.zig#L1-L187)[src/kernel/interrupts/irq_stubs.asm1-297](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/interrupts/irq_stubs.asm#L1-L297)