# VGA Text Driver and UI Utilities
Relevant source files
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig)
- [src/kernel/security.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig)
- [src/kernel/ui/prompt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig)
- [src/kernel/vga.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig)

The **VGA Text Driver and UI Utilities** provide the fundamental output and user interaction layers for CadenzaOS. This subsystem manages the 80×25 text buffer, hardware cursor control, and basic security and prompt services used by the kernel and shell.

## VGA Text Driver (`vga.zig`)

The VGA driver is a synchronous, direct-access driver for the standard PC VGA text buffer located at physical address `0xB8000`[src/kernel/vga.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L19) It operates in 80×25 character mode where each cell occupies 2 bytes: one for the ASCII character and one for the 8-bit color attribute (4-bit background, 4-bit foreground) [src/kernel/vga.zig18-22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L18-L22)

### Core Functionality

The driver maintains a global state for the cursor position using `cursor_row` and `cursor_col`[src/kernel/vga.zig25-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L25-L26)

| Function | Description |
| --- | --- |
| `writeString` | Appends a string to the next available line, using cursor tracking [src/kernel/vga.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L34-L40) |
| `writeStringAt` | Writes a string at a specific (row, col) without modifying global cursor state [src/kernel/vga.zig44-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L44-L58) |
| `putChar` | Writes a single character, handles `\n`, horizontal wrapping, and triggers scrolling [src/kernel/vga.zig89-113](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L89-L113) |
| `scroll` | Shifts all rows upward by one and clears the bottom row with a space (fg=7, bg=0) [src/kernel/vga.zig122-141](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L122-L141) |
| `clearScreen` | Fills the buffer with spaces and resets the cursor to (0,0) [src/kernel/vga.zig62-73](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L62-L73) |
| `nextLine` | Searches for a fully blank row to place the cursor, or scrolls if the screen is full [src/kernel/vga.zig145-174](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L145-L174) |

### Hardware Cursor Control

The driver synchronizes the logical cursor position with the VGA hardware cursor via I/O ports `0x3D4` (Index Register) and `0x3D5` (Data Register) [src/kernel/vga.zig204-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L204-L212) It uses `outb` from `port_io.zig` to send the cursor position as two 8-bit values [src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L15)

### Debugging Helpers

- **`step(n: u8)`**: Renders a "STEP: XX" hex indicator at the top-right corner (column 72) for tracking early boot progress [src/kernel/vga.zig220-225](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L220-L225)
- **`hexDump(data, words_to_show)`**: Formats and prints a sequence of `u16` values to the screen, useful for inspecting disk sectors or memory regions [src/kernel/vga.zig228-242](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L228-L242)

### VGA Data Flow and Entities

This diagram maps the relationship between the high-level API and the low-level hardware registers.

```mermaid
flowchart LR
    subgraph subGraph2 ["Hardware Interface"]
        H["outb(0x3D4, index)"]
        I["outb(0x3D5, data)"]
    end
    subgraph subGraph1 ["Internal State"]
        E["cursor_row"]
        F["cursor_col"]
        G["updateCursorHardware()"]
    end
    subgraph subGraph0 ["High-Level API"]
        A["writeString()"]
        B["putChar()"]
        C["writeStringAt()"]
        D["VGA Memory #91;0xB8000#93;"]
    end
    A --> B
    C --> D
    B --> E
    B --> F
    E --> G
    F --> G
    G --> H
    G --> I
    B --> D
```

**Sources:**[src/kernel/vga.zig19-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L19-L212)[src/kernel/port_io.zig8-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/port_io.zig#L8-L15)

## UI Utilities (`prompt.zig`)

The `prompt.zig` module provides simple blocking interaction patterns. The primary function `confirm()` is used for critical system actions (e.g., deletions or policy changes) [src/kernel/ui/prompt.zig6-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L6-L26)

- **Logic**: It clears the `keyboard.last_char` buffer and enters a loop waiting for 'y' or 'n' [src/kernel/ui/prompt.zig11-22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L11-L22)
- **Efficiency**: While waiting for input, it executes the `hlt` instruction to pause the CPU and reduce power consumption until the next interrupt (likely a keyboard IRQ) occurs [src/kernel/ui/prompt.zig24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L24-L24)

### User Confirmation Flow

```mermaid
sequenceDiagram
    participant S as "Shell/Kernel"
    participant P as "prompt.confirm()"
    participant K as "keyboard.zig"
    participant V as "vga.zig"
    S->>P: "confirm(message)"
    P->>V: "writeString(message, 0x0E, 0)"
    P->>K: "last_char = 0"
    P->>P: "asm volatile (hlt)"
    K-->>P: "last_char updated via IRQ1"
    P->>V: "writeString('y', 0x0A, 0)"
    P-->>S: "return true"
    P->>V: "writeString('n', 0x0C, 0)"
    P-->>S: "return false"
```

**Sources:**[src/kernel/ui/prompt.zig6-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L6-L26)[src/kernel/vga.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L34-L40)

## Security and Pattern Matching (`security.zig`)

The `security.zig` module implements a basic traffic inspection mechanism to prevent common exploits during command processing or data ingestion.

### `inspectTraffic(data: []const u8)`

This function performs pattern matching against a set of `MaliciousPatterns`[src/kernel/security.zig9-14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L9-L14) If any pattern is found within the provided data slice using `std.mem.indexOf`, the function returns `false`, signaling that the traffic should be blocked [src/kernel/security.zig11](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L11-L11)

**Detected Patterns:**

1. **NOP Sleds**: Detects `\x90\x90\x90`, a common signature in buffer overflow exploits used to pad shellcode [src/kernel/security.zig5](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L5-L5)
2. **Path Traversal**: Detects `../../` sequences intended to escape restricted directory structures [src/kernel/security.zig6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L6-L6)

### Memory Utilities Supporting UI/Security

The `memory.zig` module provides the underlying byte-wise operations required for text manipulation and security checks:

- **`memcpy` / `memset`**: Exported for freestanding use to allow the compiler to move blocks of memory (e.g., during VGA scrolling) [src/kernel/memory.zig36-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L36-L52)
- **`eqlNoSimd`**: A simple byte-wise comparison used for verifying string equality without relying on SIMD instructions which might not be initialized [src/kernel/memory.zig60-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L60-L69)

**Sources:**[src/kernel/security.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L1-L15)[src/kernel/memory.zig31-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/memory.zig#L31-L70)