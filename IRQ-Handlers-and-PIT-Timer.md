# IRQ Handlers and PIT Timer
Relevant source files
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig)

This page provides a detailed technical overview of the interrupt service routines (ISRs) and timer configuration within CadenzaOS. The primary logic for handling hardware interrupts resides in `irupts.zig`, which manages the Programmable Interval Timer (PIT), keyboard input, and PS/2 mouse packet assembly.

## PIT Configuration and Timing

The Programmable Interval Timer (PIT) is the heartbeat of the system. It is configured to generate a periodic interrupt (IRQ0) that drives the system clock, the task scheduler's time-keeping, and the uptime display.

### PIT Initialization

The function `init_pit` sets up the Intel 8253/8254 PIT chip. It operates by dividing the base oscillator frequency of 1.193182 MHz by a calculated divisor to achieve the target frequency (typically 100 Hz in CadenzaOS) [src/kernel/irupts.zig96-107](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L96-L107)

1. **Command Register (0x43)**: The PIT is set to Channel 0, Access Mode (lobyte/hibyte), and Square Wave Mode (0x36) [src/kernel/irupts.zig102](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L102-L102)
2. **Data Port (0x40)**: The 16-bit divisor is sent in two 8-bit writes (low byte followed by high byte) [src/kernel/irupts.zig105-106](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L105-L106)

### The Sleep Mechanism

CadenzaOS provides a `sleep` function that utilizes the `hlt` instruction to yield the CPU while waiting for a specific number of PIT ticks to elapse [src/kernel/irupts.zig153-158](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L153-L158) This prevents busy-waiting from consuming 100% of CPU cycles during idle periods.

**Sources:**

- [src/kernel/irupts.zig96-107](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L96-L107) (`init_pit` implementation)
- [src/kernel/irupts.zig153-158](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L153-L158) (`sleep` implementation)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig#L8-L15) (`outb` implementation)

## IRQ0: Timer Handler

The `irq0_handler` is triggered every time the PIT finishes a cycle. It is responsible for global state synchronization and visual telemetry.

### Execution Flow

1. **Clock Increment**: The global `ticks` variable is incremented [src/kernel/irupts.zig29](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L29-L29)
2. **Scheduler Sync**: The scheduler's internal tick counter (`scheduler.manager.ticks`) is updated to match the global clock [src/kernel/irupts.zig30](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L30-L30)
3. **Uptime Telemetry**: Every 100 ticks (1 second), the handler calculates the elapsed minutes and seconds and renders them directly to the VGA text buffer at the top-right of the screen [src/kernel/irupts.zig34-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L34-L60)
4. **End of Interrupt (EOI)**: An EOI signal (0x20) is sent to the Master PIC command port (0x20) to allow subsequent interrupts [src/kernel/irupts.zig63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L63-L63)

### IRQ0 Data Flow and Code Entities

The following diagram illustrates how `irq0_handler` bridges the hardware PIT to the system software state.

**IRQ0 System Integration**

[Flowchart Diagram]

**Sources:**

- [src/kernel/irupts.zig27-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L27-L64) (`irq0_handler` logic)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig#L8-L15) (`outb` for EOI)

## IRQ1: Keyboard Handler

The `irq1_handler` manages raw input from the PS/2 keyboard. It acts as a bridge between the I/O port and the high-level keyboard driver.

1. **Scancode Acquisition**: The handler reads a single byte from the keyboard data port (0x60) using `inb`[src/kernel/irupts.zig72](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L72-L72)
2. **Dispatch**: The scancode is passed immediately to `keyboard.handleScancode` for translation into characters or control events [src/kernel/irupts.zig73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L73-L73)
3. **EOI**: A signal is sent to the Master PIC [src/kernel/irupts.zig76](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L76-L76)

**Sources:**

- [src/kernel/irupts.zig70-84](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L70-L84) (`irq1_handler` implementation)
- [src/kernel/port_io.zig18-24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig#L18-L24) (`inb` for port 0x60)

## IRQ12: Mouse Handler

The `irq12_handler` handles the PS/2 mouse. Unlike the keyboard, the mouse sends data in multi-byte packets (typically 3 bytes), requiring the handler to maintain state between interrupts.

### Packet Assembly

The handler uses static variables (`mouse_index`, `mouse_packet`) to accumulate data across three consecutive interrupts [src/kernel/irupts.zig90-92](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L90-L92)

| Byte Index | Description | Code Representation |
| --- | --- | --- |
| 0 | Flags (Buttons, Overflow, Sign) | `mouse_packet[0]` |
| 1 | X-Movement (Delta X) | `mouse_packet[1]` |
| 2 | Y-Movement (Delta Y) | `mouse_packet[2]` |

### Implementation Details

- **Data Reading**: Reads a byte from port 0x60 [src/kernel/irupts.zig117](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L117-L117)
- **Coordinate Conversion**: Once 3 bytes are collected, the raw bytes for X and Y are bitcast to signed 8-bit integers (`i8`) to determine movement direction [src/kernel/irupts.zig129-130](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L129-L130)
- **Telemetry**: The current delta values and a debug interrupt counter are written to the VGA display [src/kernel/irupts.zig112-144](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L112-L144)
- **Cascaded EOI**: Since the mouse is on the Slave PIC (IRQ12), the EOI must be sent to both the Slave PIC (0xA0) and the Master PIC (0x20) [src/kernel/irupts.zig147-148](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L147-L148)

**Mouse Packet Processing Flow**

[Flowchart Diagram]

**Sources:**

- [src/kernel/irupts.zig110-149](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L110-L149) (`irq12_handler` implementation)
- [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig#L8-L15) (`outb` for dual EOI)

## Summary of I/O Port Usage

The interrupt handlers interact with several legacy x86 hardware ports via the `port_io.zig` abstraction.

| Port | Direction | Function | Usage in `irupts.zig` |
| --- | --- | --- | --- |
| **0x20** | Out | Master PIC Command | Sending EOI for IRQ0, IRQ1, IRQ12 [src/kernel/irupts.zig63-148](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L63-L148) |
| **0x40** | Out | PIT Channel 0 Data | Setting timer divisor [src/kernel/irupts.zig105-106](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L105-L106) |
| **0x43** | Out | PIT Command Reg | Setting PIT mode [src/kernel/irupts.zig102](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L102-L102) |
| **0x60** | In | PS/2 Data Port | Reading keyboard/mouse bytes [src/kernel/irupts.zig72-117](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L72-L117) |
| **0xA0** | Out | Slave PIC Command | Sending EOI for IRQ12 [src/kernel/irupts.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L147-L147) |

**Sources:**

- [src/kernel/irupts.zig1-159](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/irupts.zig#L1-L159)
- [src/kernel/port_io.zig1-51](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/port_io.zig#L1-L51)