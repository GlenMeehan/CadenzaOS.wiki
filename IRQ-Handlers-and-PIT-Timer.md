# IRQ Handlers and PIT Timer
Relevant source files
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig)
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig)

This page provides a detailed technical overview of the interrupt service routines (ISRs) and timer configuration within CadenzaOS. The primary logic for handling hardware interrupts resides in `irupts.zig`, which manages the Programmable Interval Timer (PIT), keyboard input, and PS/2 mouse packet assembly, as well as the preemptive scheduler handoff.

## PIT Configuration and Timing

The Programmable Interval Timer (PIT) is the heartbeat of the system. It is configured to generate a periodic interrupt (IRQ0) that drives the system clock, the task scheduler's time-keeping, and the uptime display.

### PIT Initialization

The function `init_pit` sets up the Intel 8253/8254 PIT chip. It operates by dividing the base oscillator frequency of 1.193182 MHz by a calculated divisor to achieve the target frequency (typically 100 Hz in CadenzaOS) [src/kernel/irupts.zig112-123](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L112-L123)

1. **Command Register (0x43)**: The PIT is set to Channel 0, Access Mode (lobyte/hibyte), and Square Wave Mode (0x36) [src/kernel/irupts.zig118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L118-L118)
2. **Data Port (0x40)**: The 16-bit divisor is sent in two 8-bit writes (low byte followed by high byte) [src/kernel/irupts.zig121-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L121-L122)

### The Sleep Mechanism

CadenzaOS provides a `sleep` function that utilizes the `hlt` instruction to yield the CPU while waiting for a specific number of PIT ticks to elapse [src/kernel/irupts.zig169-174](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L169-L174) This prevents busy-waiting from consuming 100% of CPU cycles during idle periods.

**Sources:**

- [src/kernel/irupts.zig112-123](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L112-L123) (`init_pit` implementation)
- [src/kernel/irupts.zig169-174](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L169-L174) (`sleep` implementation)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L15) (`outb` implementation)

## IRQ0: Timer Handler

The `irq0_handler` is triggered every time the PIT finishes a cycle. It is responsible for global state synchronization, visual telemetry, and task preemption.

### Execution Flow

1. **Clock Increment**: The global `ticks` variable is incremented [src/kernel/irupts.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L29-L29)
2. **Scheduler Sync**: The scheduler's internal tick counter (`scheduler.manager.ticks`) is updated to match the global clock [src/kernel/irupts.zig30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L30-L30)
3. **Uptime Telemetry**: Every 100 ticks (1 second), the handler calculates elapsed minutes and seconds and renders them to the VGA text buffer at the top-right [src/kernel/irupts.zig34-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L34-L60)
4. **Task Wakeup**: The handler iterates through `scheduler.manager.tasks`. If a task is in the `.Suspended` state and the current `ticks` count has reached its `wake_tick`, the task state is set to `.Ready`[src/kernel/irupts.zig64-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L64-L70)
5. **Preemption**: If `scheduler.manager.yield_enabled` is true, the handler calls `scheduler.manager.yield()` to force a context switch [src/kernel/irupts.zig73-75](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L73-L75)
6. **End of Interrupt (EOI)**: An EOI signal (0x20) is sent to the Master PIC command port (0x20) [src/kernel/irupts.zig79](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L79-L79)

### IRQ0 Data Flow and Code Entities

The following diagram illustrates how `irq0_handler` bridges the hardware PIT to the system software state and the multitasking engine.

**IRQ0 System Integration**

**Sources:**

- [src/kernel/irupts.zig27-80](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L27-L80) (`irq0_handler` logic)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L15) (`outb` for EOI)

## IRQ1: Keyboard Handler

The `irq1_handler` manages raw input from the PS/2 keyboard. It acts as a bridge between the I/O port and the high-level keyboard driver.

1. **Scancode Acquisition**: The handler reads a single byte from the keyboard data port (0x60) using `inb`[src/kernel/irupts.zig88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L88-L88)
2. **Dispatch**: The scancode is passed immediately to `keyboard.handleScancode` for translation into characters or control events [src/kernel/irupts.zig89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L89-L89)
3. **EOI**: A signal is sent to the Master PIC [src/kernel/irupts.zig92](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L92-L92)

**Sources:**

- [src/kernel/irupts.zig86-100](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L86-L100) (`irq1_handler` implementation)
- [src/kernel/port_io.zig18-24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L18-L24) (`inb` for port 0x60)

## IRQ12: Mouse Handler

The `irq12_handler` handles the PS/2 mouse. Unlike the keyboard, the mouse sends data in multi-byte packets (3 bytes), requiring the handler to maintain state between interrupts.

### Packet Assembly

The handler uses static variables (`mouse_index`, `mouse_packet`) to accumulate data across three consecutive interrupts [src/kernel/irupts.zig106-108](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L106-L108)

| Byte Index | Description | Code Representation |
| --- | --- | --- |
| 0 | Flags (Buttons, Overflow, Sign) | `mouse_packet[0]` |
| 1 | X-Movement (Delta X) | `mouse_packet[1]` |
| 2 | Y-Movement (Delta Y) | `mouse_packet[2]` |

### Implementation Details

- **Data Reading**: Reads a byte from port 0x60 [src/kernel/irupts.zig133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L133-L133)
- **Coordinate Conversion**: Once 3 bytes are collected, the raw bytes for X and Y are bitcast to signed 8-bit integers (`i8`) to determine movement direction [src/kernel/irupts.zig145-146](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L145-L146)
- **Telemetry**: The current delta values and a debug interrupt counter are written to the VGA display [src/kernel/irupts.zig128-159](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L128-L159)
- **Cascaded EOI**: Since the mouse is on the Slave PIC (IRQ12), the EOI must be sent to both the Slave PIC (0xA0) and the Master PIC (0x20) [src/kernel/irupts.zig163-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L163-L164)

**Mouse Packet Processing Flow**

**Sources:**

- [src/kernel/irupts.zig126-165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L126-L165) (`irq12_handler` implementation)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L15) (`outb` for dual EOI)

## Summary of I/O Port Usage

The interrupt handlers interact with legacy x86 hardware ports via the `port_io.zig` abstraction.

| Port | Direction | Function | Usage in `irupts.zig` |
| --- | --- | --- | --- |
| **0x20** | Out | Master PIC Command | Sending EOI for IRQ0, IRQ1, IRQ12 [src/kernel/irupts.zig79-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L79-L164) |
| **0x40** | Out | PIT Channel 0 Data | Setting timer divisor [src/kernel/irupts.zig121-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L121-L122) |
| **0x43** | Out | PIT Command Reg | Setting PIT mode [src/kernel/irupts.zig118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L118-L118) |
| **0x60** | In | PS/2 Data Port | Reading keyboard/mouse bytes [src/kernel/irupts.zig88-133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L88-L133) |
| **0xA0** | Out | Slave PIC Command | Sending EOI for IRQ12 [src/kernel/irupts.zig163](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L163-L163) |

**Sources:**

- [src/kernel/irupts.zig1-174](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/irupts.zig#L1-L174)
- [src/kernel/port_io.zig1-51](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L1-L51)