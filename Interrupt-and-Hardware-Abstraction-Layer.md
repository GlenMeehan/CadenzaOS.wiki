# Interrupt and Hardware Abstraction Layer
Relevant source files
- [src/kernel/drivers/mouse.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig)
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig)
- [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig)

The Interrupt and Hardware Abstraction Layer (HAL) in CadenzaOS provides the foundational infrastructure for managing CPU exceptions, hardware interrupts, and low-level I/O communication. It serves as the bridge between the high-level kernel logic (such as the scheduler and filesystem) and the x86_64 processor and its peripherals.

### Core Components

The HAL is divided into three primary functional areas:

1. **Interrupt Infrastructure**: Management of the Interrupt Descriptor Table (IDT) and the Programmable Interrupt Controller (PIC).
2. **Timing and Scheduling Sync**: The Programmable Interval Timer (PIT) provides the heartbeat for system uptime and task preemption.
3. **Input Device Drivers**: Drivers for PS/2 peripherals (Keyboard and Mouse) that transform raw hardware signals into system events.

### System Interrupt Architecture

The interrupt flow begins with a hardware signal or CPU exception, which is routed through the IDT to assembly stubs. These stubs normalize the stack frame before calling into Zig-level handlers.

#### Interrupt Entity Mapping

The following diagram illustrates the relationship between hardware vectors, assembly stubs, and the Zig handlers.

**Diagram: Interrupt Routing Flow**

[Flowchart Diagram]

**Sources:**[src/kernel/idt.zig103-114](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L103-L114)[src/kernel/irupts.zig27-31](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L27-L31)[src/kernel/irupts.zig70-73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L70-L73)

---

### 4.1 IDT, PIC, and Exception Handling

The IDT is the central dispatch table for all interrupts. In CadenzaOS, it is configured as a 256-entry table [src/kernel/idt.zig40-48](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L40-L48) The system uses the 8259A PIC to map hardware IRQs to vectors starting at `0x20` to avoid conflicts with CPU exceptions [src/kernel/pic.zig23-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L23-L26)

- **IDT Setup**: Defines `IDTEntry` and `IDTR` structures for x86_64 Long Mode [src/kernel/idt.zig24-37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L24-L37)
- **PIC Remapping**: Moves IRQ vectors to offsets `0x20` (Master) and `0x28` (Slave) [src/kernel/pic.zig26-50](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L26-L50)
- **Exception Handling**: Captures faults like "General Protection Fault" or "Page Fault" and triggers a "Red Screen" panic [src/kernel/idt.zig128-146](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L128-L146)

For implementation details on IDT entry construction and PIC initialization, see **[IDT, PIC, and Exception Handling](/GlenMeehan/CadenzaOS/4.1-idt-pic-and-exception-handling)**.

---

### 4.2 IRQ Handlers and PIT Timer

The Programmable Interval Timer (PIT) is configured to trigger IRQ0 at a specific frequency (default 100Hz) [src/kernel/irupts.zig96-107](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L96-L107) This serves as the system heartbeat.

- **Uptime Tracking**: The `irq0_handler` increments a global `ticks` counter and updates the VGA uptime display every 100 ticks [src/kernel/irupts.zig27-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L27-L60)
- **Scheduler Synchronization**: The timer handler keeps the `scheduler.manager.ticks` in sync to facilitate task yielding and sleep management [src/kernel/irupts.zig30](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L30-L30)
- **Busy Waiting**: A `sleep(ticks)` function provides a low-level `hlt` loop for precise timing before the scheduler is fully active [src/kernel/irupts.zig153-158](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L153-L158)

For details on the PIT configuration and the primary IRQ handlers, see **[IRQ Handlers and PIT Timer](/GlenMeehan/CadenzaOS/4.2-irq-handlers-and-pit-timer)**.

---

### 4.3 Input Drivers: Keyboard and Mouse

CadenzaOS interacts with the 8042 PS/2 Controller to manage user input. These drivers handle the low-level port I/O required to initialize devices and process their data streams.

- **Keyboard Driver**: Processes Set 1 scancodes from port `0x60`[src/kernel/irupts.zig71-73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L71-L73) It manages modifier states (Shift, Ctrl) and translates scancodes into ASCII characters via a mapping table.
- **Mouse Driver**: Initializes the auxiliary PS/2 port and enables streaming mode [src/kernel/drivers/mouse.zig58-81](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig#L58-L81) The `irq12_handler` assembles 3-byte packets to calculate relative movement (`dx`, `dy`) [src/kernel/irupts.zig110-144](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L110-L144)

**Diagram: Hardware I/O Abstraction**

[Flowchart Diagram]

**Sources:**[src/kernel/drivers/mouse.zig34-45](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig#L34-L45)[src/kernel/irupts.zig70-73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L70-L73)[src/kernel/irupts.zig116-122](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L116-L122)

For details on scancode translation and PS/2 packet assembly, see **[Input Drivers: Keyboard and Mouse](/GlenMeehan/CadenzaOS/4.3-input-drivers:-keyboard-and-mouse)**.

---

### Low-Level Port I/O

The system abstracts x86 `in` and `out` instructions through a `port_io.zig` utility (referenced throughout the HAL). This allows the kernel to communicate with hardware registers using standard Zig function calls.

| Port | Purpose | Code Entity |
| --- | --- | --- |
| `0x20/0x21` | Master PIC | `MASTER_CMD` / `MASTER_DATA`[src/kernel/pic.zig14-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L14-L15) |
| `0x40/0x43` | PIT Timer | `init_pit`[src/kernel/irupts.zig102-105](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L102-L105) |
| `0x60/0x64` | PS/2 Controller | `waitWrite` / `waitRead`[src/kernel/drivers/mouse.zig22-30](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig#L22-L30) |
| `0xA0/0xA1` | Slave PIC | `SLAVE_CMD` / `SLAVE_DATA`[src/kernel/pic.zig16-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L16-L17) |

**Sources:**[src/kernel/pic.zig13-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L13-L17)[src/kernel/irupts.zig100-106](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L100-L106)[src/kernel/drivers/mouse.zig8-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig#L8-L10)