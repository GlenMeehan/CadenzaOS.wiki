# User Interface & Drivers
Relevant source files

- [src/kernel/console.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/console.zig)
- [src/kernel/framebuffer.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/framebuffer.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig)

CadenzaOS provides a multi-tiered user interface and driver stack designed to bridge bare-metal input/output facilities with interactive user workflows, behavioral intelligence, and administrative routines. The stack coordinates line editing, command execution, console multiplexing across serial and display hardware, graphics acceleration via VESA framebuffers, and low-level PS/2 input device parsing.

The following architecture diagram maps the major natural language subsystems to their concrete code entities within the codebase:

[Flowchart Diagram]

Sources: `[src/kernel/shell.zig:1-35]`, `[src/kernel/console.zig:1-55]`, `[src/kernel/framebuffer.zig:1-125]`

---

## 6.1 Shell & Command Reference

The CadenzaOS shell provides a line-oriented interactive command environment initialized during the kernel bootstrap phase [src/kernel/shell.zig#1-160](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig#L1-L160). It operates without dynamic memory allocation beyond a fixed-buffer allocator (`std.heap.FixedBufferAllocator`), tokenizing input lines into arrays of argument slices (`[][]const u8`) [src/kernel/shell.zig:85-87]`.

Commands are statically registered in an array containing metadata such as command names, descriptions, function pointers, unique `CommandID` enumerations, and argument requirements [src/kernel/shell.zig:92-131]. The shell integrates tightly with the behavioral intelligence layer (the Conductor and Composer) to track command invocation history, detect anomalies, and enforce system policies [src/kernel/shell.zig:79-130]. Confirmation prompts and interactive queries are handled through separate utility routines located in `src/kernel/ui/prompt.zig`.

For deep technical details, implementation specifics of the `shell.run` loop, argument parsing logic, and the complete command registry, see [Shell & Command Reference](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/6.1?branch=main).

Sources: `[src/kernel/shell.zig:1-160]`, `[src/kernel/ui/prompt.zig:1-50]`

---

## 6.2 Terminal & Console Output

Console output across CadenzaOS is managed through a unified console multiplexer (`src/kernel/console.zig`) that broadcasts strings and characters simultaneously to both display hardware and the serial diagnostic port `[src/kernel/console.zig:19-37]`. Terminal line editing, cursor positioning, and ghost text rendering (driven by the Composer's predictive Markov model) are coordinated in `src/kernel/terminal.zig`.

Depending on the boot configuration, the hardware backend switches between legacy VGA text mode (`src/kernel/vga.zig`) and the serial driver (`src/kernel/drivers/serial.zig`) for remote debugging and headless logging. Concurrency safety is maintained via interrupt-safe spinlocks (`irupts.IrqSpinLock`) around console write transactions `[src/kernel/console.zig:17]`.

For details on terminal line editing algorithms, ghost text rendering, and VGA/serial multiplexing internals, see [Terminal & Console Output](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/6.2?branch=main).

Sources: `[src/kernel/console.zig:1-55]`, `[src/kernel/vga.zig:1-100]`, `[src/kernel/drivers/serial.zig:1-80]`

---

## 6.3 Framebuffer Graphics, Fonts & Splash

When VESA graphics modes are negotiated during the boot pipeline, CadenzaOS transitions from legacy text output to a linear framebuffer renderer (`src/kernel/framebuffer.zig`) [src/kernel/framebuffer.zig:1-125]. Characters and UI primitives are rendered using an embedded 8x16 bitmap font (`src/kernel/font.zig`), mapping character rows and columns directly to pixel coordinates in 24-bit or 32-bit colour spaces.

The framebuffer subsystem implements a VGA-compatible 16-colour palette mapped to 24-bit RGB values `[src/kernel/framebuffer.zig:64-81]`, supporting pixel plotting (`plotPixel`), text scrolling, and bitmap image drawing for system logo and splash screen assets.

For implementation details regarding VESA mode configuration, color packing (`packColor`), font glyph expansion, and splash screen rendering, see [Framebuffer Graphics, Fonts & Splash](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/6.3?branch=main).

Sources: `[src/kernel/framebuffer.zig:1-196]`, `[src/kernel/font.zig:1-50]`

---

## 6.4 Input Devices (Keyboard & Mouse)

Low-level hardware interaction with user input peripherals is handled via PS/2 controller drivers. Keyboard management translates raw PS/2 scancodes into structured `key_event` models, handling modifier states (Shift, Ctrl, Alt) and special keys.

Mouse packet assembly reconstructs movement deltas and button states to maintain cursor tracking coordinates. These input streams feed directly into the terminal and shell subsystems to support interactive typing and navigation.

For detailed scancode translation tables, interrupt handling routines, and cursor state machine logic, see [Input Devices (Keyboard & Mouse)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/6.4?branch=main).

Sources: `[src/kernel/inputs/keyboard]`