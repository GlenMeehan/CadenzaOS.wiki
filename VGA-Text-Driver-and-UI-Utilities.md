# VGA Text Driver and UI Utilities
Relevant source files
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/memory.zig)
- [src/kernel/security.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/security.zig)
- [src/kernel/ui/prompt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig)

The **VGA Text Driver and UI Utilities** provide the fundamental output and user interaction layers for CadenzaOS. This subsystem manages the 80×25 text buffer, hardware cursor control, and basic security and prompt services used by the kernel and shell.

## VGA Text Driver (`vga.zig`)

The VGA driver is a synchronous, direct-access driver for the standard PC VGA text buffer located at physical address `0xB8000`[src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L19-L19) It operates in 80×25 character mode where each cell occupies 2 bytes: one for the ASCII character and one for the 8-bit color attribute (4-bit background, 4-bit foreground) [src/kernel/vga.zig18-22](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L18-L22)

### Core Functionality

The driver maintains a global state for the cursor position using `cursor_row` and `cursor_col`[src/kernel/vga.zig25-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L25-L26)

| Function | Description |
| --- | --- |
| `writeString` | Appends a string to the next available line, using cursor tracking [src/kernel/vga.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L34-L40) |
| `writeStringAt` | Writes a string at a specific (row, col) without modifying global cursor state [src/kernel/vga.zig44-58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L44-L58) |
| `putChar` | Writes a single character, handles `\n`, horizontal wrapping, and triggers scrolling [src/kernel/vga.zig89-113](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L89-L113) |
| `scroll` | Shifts all rows upward by one and clears the bottom row [src/kernel/vga.zig122-141](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L122-L141) |
| `clearScreen` | Fills the buffer with spaces and resets the cursor to (0,0) [src/kernel/vga.zig62-73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L62-L73) |

### Hardware Cursor Control

The driver synchronizes the logical cursor position with the VGA hardware cursor via I/O ports `0x3D4` (Index Register) and `0x3D5` (Data Register) [src/kernel/vga.zig204-212](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L204-L212)

### Debugging Helpers

- **`step(n: u8)`**: Renders a "STEP: XX" hex indicator at the top-right corner (column 72) for tracking early boot progress [src/kernel/vga.zig220-225](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L220-L225)
- **`hexDump(data, words_to_show)`**: Formats and prints a sequence of `u16` values to the screen, useful for inspecting disk sectors or memory regions [src/kernel/vga.zig228-242](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L228-L242)

### VGA Data Flow and Entities

This diagram maps the relationship between the high-level API and the low-level hardware registers.

[Flowchart Diagram]

**Sources:**[src/kernel/vga.zig19-212](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L19-L212)

## UI Utilities (`prompt.zig`)

The `prompt.zig` module provides simple blocking interaction patterns. The primary function `confirm()` is used for critical system actions (e.g., deletions or policy changes) [src/kernel/ui/prompt.zig6-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L6-L26)

- **Logic**: It clears the `keyboard.last_char` buffer and enters a loop waiting for 'y' or 'n' [src/kernel/ui/prompt.zig11-22](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L11-L22)
- **Efficiency**: While waiting for input, it executes the `hlt` instruction to pause the CPU and reduce power consumption until the next interrupt (likely a keyboard IRQ) occurs [src/kernel/ui/prompt.zig24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L24-L24)

### User Confirmation Flow

```mermaid
sequenceDiagram
    participant S as Shell/Kernel
    participant P as prompt.confirm()
    participant K as keyboard.zig
    participant V as vga.zig
    S->>P: confirm("Delete file?")
    P->>V: writeString(message, Yellow)
    P->>K: last_char = 0
    P->>P: asm volatile ("hlt")
    K-->>P: last_char updated via IRQ1
    P->>V: writeString("y", Green)
    P-->>S: return true
    P->>V: writeString("n", Red)
    P-->>S: return false
```

**Sources:**[src/kernel/ui/prompt.zig6-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L6-L26)[src/kernel/vga.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vga.zig#L34-L40)

## Security and Pattern Matching (`security.zig`)

The `security.zig` module implements a basic traffic inspection mechanism to prevent common exploits during command processing or data ingestion.

### `inspectTraffic(data: []const u8)`

This function performs pattern matching against a set of `MaliciousPatterns`[src/kernel/security.zig9-14](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/security.zig#L9-L14) If any pattern is found within the provided data slice, the function returns `false`, signaling that the traffic should be blocked.

**Detected Patterns:**

1. **NOP Sleds**: Detects `\x90\x90\x90`, a common signature in buffer overflow exploits used to pad shellcode [src/kernel/security.zig5](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/security.zig#L5-L5)
2. **Path Traversal**: Detects `../../` sequences intended to escape restricted directory structures [src/kernel/security.zig6](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/security.zig#L6-L6)

### Memory Utilities Supporting UI/Security

The `memory.zig` module provides the underlying byte-wise operations required for text manipulation and security checks:

- **`memcpy` / `memset`**: Exported for freestanding use to allow the compiler to move blocks of memory (e.g., during VGA scrolling) [src/kernel/memory.zig36-52](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/memory.zig#L36-L52)
- **`eqlNoSimd`**: A simple byte-wise comparison used for verifying string equality without relying on SIMD instructions which might not be initialized [src/kernel/memory.zig60-69](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/memory.zig#L60-L69)

**Sources:**[src/kernel/security.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/security.zig#L1-L15)[src/kernel/memory.zig31-70](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/memory.zig#L31-L70)