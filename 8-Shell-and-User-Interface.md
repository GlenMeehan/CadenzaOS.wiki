# Shell and User Interface
Relevant source files
- [src/kernel/boot_info.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/boot_info.zig)
- [src/kernel/font.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/font.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig)
- [src/kernel/terminal.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig)

The Shell and User Interface layer of CadenzaOS provides the primary human-machine interface, combining a traditional command-line environment with predictive behavioral intelligence. This layer bridges the low-level kernel subsystems (Filesystem, Scheduler, Conductor) and the physical display/input hardware.

The interface is centered around **The Composer**, a predictive shell that utilizes Markov habit learning to suggest commands, and a custom terminal line editor capable of rendering "ghost text" predictions directly on the VGA canvas.

### System Architecture Overview

The UI layer follows a hierarchical structure where the Shell orchestrates high-level logic, the Terminal manages line-editing state, and the VGA driver handles hardware-level character output.

**Interface Component Hierarchy**

```

```

**Sources:**

- [src/kernel/shell.zig1-33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L1-L33)
- [src/kernel/terminal.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L1-L15)
- [src/kernel/vga.zig1-14](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L1-L14)
- [src/kernel/vga.zig23-25](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L23-L25)

---

### 8.1 The Composer Shell

The Composer is the central command processor. Unlike standard shells, it is deeply integrated with the `Conductor` to enforce system policies and track behavioral entropy. It manages a static registry of commands ranging from filesystem operations (`ls`, `cd`, `edit`) to system vitals and task spawning.

**Key Features:**

- **Command Dispatch:** Tokenizes input using `parseArgs`[src/kernel/shell.zig136-166](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L136-L166) and validates it against a `Command` registry [src/kernel/shell.zig91-130](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L91-L130)
- **Policy Enforcement:** Checks command velocity and anomaly status before execution within the `run()` loop.
- **Task Spawning:** Interfaces with the scheduler to launch named tasks like `taskA` or `taskB` via the `task_registry`[src/kernel/shell.zig39-47](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L39-L47)
- **State Persistence:** Periodically saves shell and habit state to `composer.dat` via `saveComposer()`.
- **Command Buffering:** Uses a dedicated 64KB `FixedBufferAllocator` (`cmd_fba`) [src/kernel/shell.zig84-85](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L84-L85) for command execution to avoid heap fragmentation.

For details, see [The Composer Shell (shell.zig)](/GlenMeehan/CadenzaOS/8.1-the-composer-shell-(shell.zig)).

**Sources:**

- [src/kernel/shell.zig91-130](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L91-L130) (Command Registry)
- [src/kernel/shell.zig39-47](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L39-L47) (Task Registry)
- [src/kernel/shell.zig84-85](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L84-L85) (Command Buffer)

---

### 8.2 Predictive Input and Ghost Text

CadenzaOS features a proactive input system. The shell provides a `shellPredictor` callback to the terminal, which calculates the most likely next command based on Markov transition weights.

**Predictive Logic Flow**

```

```

The system also monitors **Command Velocity**. If a user enters commands faster than a specific tick delta (calculated via `current_command_tick - last_command_tick`[src/kernel/shell.zig55-56](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L55-L56)), the shell triggers an entropy check, potentially locking the system for 5 seconds if the current `SystemPolicy` is set to `ADMIN`.

For details, see [Predictive Input: Ghost Text and Command Velocity](/GlenMeehan/CadenzaOS/8.2-predictive-input:-ghost-text-and-command-velocity).

**Sources:**

- [src/kernel/terminal.zig65-72](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L65-L72) (Predictor Hook Definition)
- [src/kernel/shell.zig55-56](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L55-L56) (Command Tick Tracking)

---

### 8.3 Terminal Line Editor

The terminal subsystem (`terminal.zig`) manages the interactive line buffer. It supports two distinct rendering modes:

1. **Canvas Mode:** Used for the active input line on the current row. It allows for "ghost text" overlays and advanced editing via `redrawLine()`. It is active when the cursor is on the `canvas_row`[src/kernel/terminal.zig79-87](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L79-L87)
2. **Stream Mode:** A fallback for when text wraps or the screen scrolls, ensuring compatibility with standard VGA hardware scrolling [src/kernel/terminal.zig89-91](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L89-L91)

It maintains a `MAX_HISTORY` of 32 entries [src/kernel/terminal.zig28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L28-L28) and integrates with the `scheduler` by yielding the CPU (`scheduler.manager.yield()`) inside `takeLine()` while waiting for keyboard input to prevent busy-waiting [src/kernel/terminal.zig151-175](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L151-L175)

For details, see [Terminal Line Editor (terminal.zig)](/GlenMeehan/CadenzaOS/8.3-terminal-line-editor-(terminal.zig)).

**Sources:**

- [src/kernel/terminal.zig28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L28-L28) (MAX_HISTORY)
- [src/kernel/terminal.zig151-175](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L151-L175) (takeLine Scheduler Yield)
- [src/kernel/terminal.zig79-91](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L79-L91) (Rendering Modes)

---

### 8.4 VGA Driver and UI Utilities

The foundation of the UI is a minimal VGA text-mode driver (`vga.zig`) targeting the `0xB8000` memory region [src/kernel/vga.zig21](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L21-L21) It provides a synchronous API for character output, screen scrolling, and hardware cursor manipulation via I/O ports.

If the `graphics_mode` flag is set [src/kernel/vga.zig25](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L25-L25) the driver delegates rendering to `framebuffer.zig`, which uses an IBM 8x16 bitmap font [src/kernel/font.zig1-17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/font.zig#L1-L17) to render glyphs in VESA modes.

**Core UI Components:**

| Component | File | Purpose |
| --- | --- | --- |
| **VGA Driver** | `vga.zig` | 80x25 text buffer management and hardware cursor control [src/kernel/vga.zig27-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L27-L32) |
| **Framebuffer** | `framebuffer.zig` | VESA graphics rendering, delegating from VGA driver [src/kernel/vga.zig42-45](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L42-L45) |
| **Font** | `font.zig` | 8x16 VGA bitmap font data for graphics mode [src/kernel/font.zig9-12](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/font.zig#L9-L12) |
| **Prompts** | `ui/prompt.zig` | Synchronous "Yes/No" confirmation dialogs using `confirm()`. |
| **Converters** | `convert.zig` | Freestanding integer-to-string/hex helpers (`toHex`, `u32ToStr`, `strToU32`). |

For details, see [VGA Text Mode, Framebuffer, and UI Utilities](/GlenMeehan/CadenzaOS/8.4-vga-text-mode-framebuffer-and-ui-utilities).

**Sources:**

- [src/kernel/vga.zig21-32](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vga.zig#L21-L32) (VGA Buffer and Trackers)
- [src/kernel/font.zig1-17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/font.zig#L1-L17) (Font Metadata)
- [src/kernel/boot_info.zig29-34](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/boot_info.zig#L29-L34) (VESA Boot Info)
- [src/kernel/terminal.zig16-17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/terminal.zig#L16-L17) (VGA and Convert imports)