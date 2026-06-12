# Interrupt and Hardware Abstraction Layer
Relevant source files
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig)

The Interrupt and Hardware Abstraction Layer (HAL) in CadenzaOS provides the foundational infrastructure for managing CPU exceptions, hardware interrupts, and low-level I/O communication. It serves as the bridge between the high-level kernel logic (such as the scheduler and filesystem) and the x86_64 processor and its peripherals.

### Core Components

The HAL is divided into three primary functional areas:

1. **Interrupt Infrastructure**: Management of the Interrupt Descriptor Table (IDT) and the Programmable Interrupt Controller (PIC).
2. **Timing and Scheduling Sync**: The Programmable Interval Timer (PIT) provides the heartbeat for system uptime and task preemption.
3. **Input Device Drivers**: Drivers for PS/2 peripherals (Keyboard and Mouse) that transform raw hardware signals into system events.

### System Interrupt Architecture

The interrupt flow begins with a hardware signal or CPU exception, which is routed through the IDT to assembly stubs. These stubs normalize the stack frame before calling into Zig-level handlers. A key feature of the CadenzaOS interrupt architecture is the **Preemptive Handoff Engine**, where `irq0_stub` captures the current execution context and passes it to the scheduler to allow task switching [src/kernel/interrupts/irq_stubs.asm86-132](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L132)

#### Interrupt Entity Mapping

The following diagram illustrates the relationship between hardware vectors, assembly stubs, and the Zig handlers.

**Diagram: Interrupt Routing Flow**

```mermaid
flowchart LR
    subgraph subGraph2 ["Zig Space (idt.zig / irupts.zig / scheduler.zig)"]
        G["exceptionHandlerWrapper"]
        H["irq0_handler"]
        I["preempt_handler"]
        J["keyboard.handleScancode"]
    end
    subgraph subGraph1 ["Assembly Space (irq_stubs.asm / arch_utils.s)"]
        D["exception14_asm"]
        E["irq0_stub"]
        F["irq1_stub"]
    end
    subgraph subGraph0 ["Hardware/CPU Space"]
        A["CPU Exception (e.g. Page Fault)"]
        B["PIC IRQ0 (Timer)"]
        C["PIC IRQ1 (Keyboard)"]
    end
    A --> D
    B --> E
    C --> F
    D --> G
    E --> H
    E --> I
    F --> J
```

**Sources:**[src/kernel/idt.zig103-114](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L103-L114)[src/kernel/interrupts/irq_stubs.asm86-112](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L86-L112)[src/kernel/irupts.zig27-31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L27-L31)[src/kernel/irupts.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L86-L89)

---

### 4.1 IDT, PIC, and Exception Handling

The IDT is the central dispatch table for all interrupts. In CadenzaOS, it is configured as a 256-entry table [src/kernel/idt.zig40-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L40-L48) The system uses the 8259A PIC to map hardware IRQs to vectors starting at `0x20` to avoid conflicts with CPU exceptions.

- **IDT Setup**: Defines `IDTEntry` and `IDTR` structures for x86_64 Long Mode [src/kernel/idt.zig24-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L24-L37)
- **Assembly Stubs**: Provides `PUSH_REGS` and `POP_REGS` macros to preserve the CPU state during transitions [src/kernel/interrupts/irq_stubs.asm46-80](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L46-L80)
- **Exception Handling**: Captures faults like "General Protection Fault" or "Page Fault" and triggers a "Red Screen" panic via `exceptionHandler`[src/kernel/idt.zig128-146](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L128-L146)

For implementation details on IDT entry construction and PIC initialization, see **[IDT, PIC, and Exception Handling](/GlenMeehan/CadenzaOS/4.1-idt-pic-and-exception-handling)**.

---

### 4.2 IRQ Handlers and PIT Timer

The Programmable Interval Timer (PIT) is configured to trigger IRQ0 at a specific frequency (typically 100Hz) [src/kernel/irupts.zig112-123](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L112-L123) This serves as the system heartbeat.

- **Uptime Tracking**: The `irq0_handler` increments a global `ticks` counter and updates the VGA uptime display every 100 ticks [src/kernel/irupts.zig27-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L27-L60)
- **Scheduler Synchronization**: The timer handler updates `scheduler.manager.ticks` and wakes up tasks whose `wake_tick` has expired [src/kernel/irupts.zig30-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L30-L70)
- **Preemption**: If `yield_enabled` is true, the timer handler triggers a context switch via `scheduler.manager.yield()`[src/kernel/irupts.zig73-75](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L73-L75)
- **Busy Waiting**: A `sleep(ticks)` function provides a low-level `hlt` loop for precise timing [src/kernel/irupts.zig169-174](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L169-L174)

For details on the PIT configuration and the primary IRQ handlers, see **[IRQ Handlers and PIT Timer](/GlenMeehan/CadenzaOS/4.2-irq-handlers-and-pit-timer)**.

---

### 4.3 Input Drivers: Keyboard and Mouse

CadenzaOS interacts with the 8042 PS/2 Controller to manage user input. These drivers handle the low-level port I/O required to initialize devices and process their data streams.

- **Keyboard Driver**: Processes Set 1 scancodes from port `0x60`[src/kernel/irupts.zig88-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L88-L89) It manages modifier states and translates scancodes into ASCII characters.
- **Mouse Driver**: The `irq12_handler` assembles 3-byte packets from the PS/2 auxiliary port to calculate relative movement (`dx`, `dy`) and provides debug output to the VGA buffer [src/kernel/irupts.zig126-165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L126-L165)

**Diagram: Hardware I/O Abstraction**

```mermaid
flowchart LR
    subgraph Subsystems
        KB_LOGIC["keyboard.handleScancode"]
        MS_PKT["mouse_packet #91;3#93;u8"]
    end
    subgraph subGraph1 ["HAL Logic (irupts.zig)"]
        KBD["irq1_handler"]
        MS["irq12_handler"]
    end
    subgraph subGraph0 ["Hardware Ports"]
        P60["Port 0x60 (Data)"]
        P64["Port 0x64 (Status/Cmd)"]
    end
    P60 --> KBD
    P60 --> MS
    KBD --> KB_LOGIC
    MS --> MS_PKT
```

**Sources:**[src/kernel/irupts.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L86-L89)[src/kernel/irupts.zig106-108](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L106-L108)[src/kernel/irupts.zig132-137](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L132-L137)

For details on scancode translation and PS/2 packet assembly, see **[Input Drivers: Keyboard and Mouse](/GlenMeehan/CadenzaOS/4.3-input-drivers:-keyboard-and-mouse)**.

---

### Low-Level Port I/O

The system abstracts x86 `in` and `out` instructions through a `port_io.zig` utility. This allows the kernel to communicate with hardware registers using standard Zig function calls.

| Port | Purpose | Code Entity |
| --- | --- | --- |
| `0x20` | Master PIC Command | `io.outb(0x20, 0x20)` (EOI) [src/kernel/irupts.zig79](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L79-L79) |
| `0x40/0x43` | PIT Timer | `init_pit`[src/kernel/irupts.zig118-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L118-L122) |
| `0x60` | PS/2 Data Port | `io.inb(0x60)`[src/kernel/irupts.zig88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L88-L88) |
| `0xA0` | Slave PIC Command | `io.outb(0xA0, 0x20)` (EOI) [src/kernel/irupts.zig163](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L163-L163) |

**Sources:**[src/kernel/irupts.zig79-163](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L79-L163)[src/kernel/irupts.zig112-123](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L112-L123)