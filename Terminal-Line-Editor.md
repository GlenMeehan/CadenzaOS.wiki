# Terminal Line Editor
Relevant source files
- [src/kernel/inputs/keyboard.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig)
- [src/kernel/terminal.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig)

The **Terminal Line Editor** provides the core interactive interface for CadenzaOS, managing the transition between raw keyboard interrupts and high-level shell command processing. It implements a dual-mode rendering system (Canvas vs. Stream), a character processing pipeline with control sequence support, and a history management system using a ring buffer.

### Rendering Modes: Canvas vs. Stream

The editor dynamically switches between two rendering strategies based on the cursor's position and the length of the input. This ensures that features like "Ghost Text" (predictive suggestions) work seamlessly on a single line while maintaining stability when the input overflows or the screen scrolls.

| Mode | Condition | Behavior |
| --- | --- | --- |
| **Canvas** | `cursor_row == canvas_row` and `prompt_start + line_len < 79` | High-fidelity rendering. The entire line is cleared and redrawn with real text followed by "Ghost" (predicted) text. |
| **Stream** | `cursor_row != canvas_row` or `line_len` reaches right boundary | Fallback mode. Uses standard hardware VGA `putChar` calls. Ghost text is disabled to prevent visual artifacts during wrapping. |

**Sources:**[src/kernel/terminal.zig7-14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L7-L14)[src/kernel/terminal.zig78-88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L78-L88)

### Shell API and Task Synchronization

The terminal exposes a high-level API to `shell.zig`. Because the shell runs as a task, the terminal editor integrates with the `scheduler` to prevent busy-waiting while the system is idle.

- **`startNewLine(row, prompt)`**: Resets the internal state and anchors the "Canvas" to a specific row [src/kernel/terminal.zig223-231](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L223-L231)
- **`takeLine()`**: The primary blocking call for the shell. It polls the keyboard ring buffer and, if no full line is ready, it sets the shell task state to `.Ready` and calls `scheduler.manager.yield()` to allow other tasks to run [src/kernel/terminal.zig139-160](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L139-L160)
- **`consumeLine()`**: Resets `line_ready` and buffer pointers after a command has been processed [src/kernel/terminal.zig172-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L172-L177)

**Sources:**[src/kernel/terminal.zig139-177](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L139-L177)[src/kernel/terminal.zig223-231](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L223-L231)

### Character Pipeline and Control Sequences

The `processChar()` function acts as the entry point for ASCII characters, while `handleKeyEvent()` processes complex control sequences and special keys.

#### Key Event Handling Logic

**Input Processing Flow**

```

```

**Sources:**[src/kernel/terminal.zig94-133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L94-L133)[src/kernel/inputs/keyboard.zig190-202](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L190-L202)

#### Supported Control Sequences

The editor supports several standard Unix-like shortcuts defined in `handleKeyEvent`:

- **Ctrl-A / Ctrl-E**: Move cursor to start/end of the line [src/kernel/terminal.zig204-205](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L204-L205)
- **Ctrl-U / Ctrl-K**: Kill (delete) text to the start or end of the line [src/kernel/terminal.zig206-207](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L206-L207)
- **Arrows (Up/Down)**: Navigate the history ring buffer [src/kernel/terminal.zig214-215](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L214-L215)
- **Tab**: Triggered as a special key to potentially invoke completion [src/kernel/terminal.zig216](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L216-L216)

**Sources:**[src/kernel/terminal.zig200-221](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L200-L221)

### Redraw Sequence and Ghost Text

When in **Canvas Mode**, every keystroke triggers `redrawLine()`. This ensures that the visual state matches the logical `line_buffer` and any predictions from the Conductor.

1. **`clearCanvasRegion()`**: Wipes the current row from `prompt_start` to the end of the screen [src/kernel/terminal.zig326-333](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L326-L333)
2. **`drawRealTextOnCanvas()`**: Iterates through `line_buffer` and writes characters to VGA memory [src/kernel/terminal.zig335-343](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L335-L343)
3. **`drawGhostText()`**: If an `external_predictor` is set (the Shell's Markov engine), it retrieves a suggestion and renders it in a different color (typically light gray) starting at the end of the real text [src/kernel/terminal.zig345-364](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L345-L364)
4. **`setCursorToLogical()`**: Updates the hardware VGA cursor to match `cursor_pos`, ensuring the cursor sits on the "real" text, not the ghost text [src/kernel/terminal.zig366-371](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L366-L371)

**Sources:**[src/kernel/terminal.zig313-371](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L313-L371)

### History Management

The editor maintains a circular buffer of previous commands to allow for rapid re-entry.

- **`MAX_HISTORY`**: Set to 32 entries [src/kernel/terminal.zig27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L27-L27)
- **`commitHistory()`**: Copies the current `line_buffer` into the `history` array at the `history_head` index and advances the head [src/kernel/terminal.zig179-198](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L179-L198)
- **`loadHistoryLine(idx)`**: When the user presses Up/Down, the editor saves the current "in-progress" line into `saved_line` (if not already browsing) and replaces the active `line_buffer` with the historical entry [src/kernel/terminal.zig290-311](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L290-L311)

**Sources:**[src/kernel/terminal.zig49-59](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L49-L59)[src/kernel/terminal.zig179-198](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L179-L198)[src/kernel/terminal.zig290-311](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L290-L311)

### Technical Entity Mapping

The following diagram bridges the high-level editor concepts to the specific variables and functions in the implementation.

**Terminal Editor Entity Map**

```

```

**Sources:**[src/kernel/terminal.zig33-59](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L33-L59)[src/kernel/terminal.zig94-133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L94-L133)[src/kernel/terminal.zig313-324](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L313-L324)

### Keyboard Integration

The terminal does not talk to the hardware directly. Instead, `irq1_handler` in `irupts.zig` calls `keyboard.handleScancode()`, which pushes ASCII values into a `RingBuffer`. The terminal then drains this buffer during its `takeLine()` loop.

| Component | Responsibility | Code Reference |
| --- | --- | --- |
| **RingBuffer** | Thread-safe queue between IRQ and Task | [src/kernel/inputs/keyboard.zig121-146](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L121-L146) |
| **handleScancode** | Set 1 Scancode → ASCII translation | [src/kernel/inputs/keyboard.zig159-204](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L159-L204) |
| **pollKeyboard** | Drains RingBuffer into Terminal | [src/kernel/terminal.zig164-170](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L164-L170) |

**Sources:**[src/kernel/inputs/keyboard.zig121-204](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L121-L204)[src/kernel/terminal.zig164-170](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L164-L170)