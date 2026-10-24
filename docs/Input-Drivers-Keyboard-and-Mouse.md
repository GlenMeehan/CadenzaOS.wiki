# Input Drivers: Keyboard and Mouse
Relevant source files
- [src/kernel/drivers/mouse.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig)
- [src/kernel/fs/block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig)
- [src/kernel/inputs/key_event.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/key_event.zig)
- [src/kernel/inputs/keyboard.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig)
- [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig)

This page documents the input subsystem of CadenzaOS, focusing on the PS/2 keyboard and mouse drivers. The system utilizes a `RingBuffer` to bridge the gap between high-frequency hardware interrupts and the asynchronous consumption of input by the shell and terminal.

## Keyboard Driver

The keyboard driver in `src/kernel/inputs/keyboard.zig` implements a PS/2 Set 1 scancode processor. It handles the conversion of raw hardware bytes into meaningful `KeyEvent` structures, managing modifier states (Shift, Ctrl, Alt) and multi-byte extended sequences.

### Scancode Processing Flow

When a key is pressed or released, the hardware generates a scancode. The driver distinguishes between *make* (press) and *break* (release) codes. In Set 1, a break code is typically the make code ORed with `0x80`[src/kernel/inputs/keyboard.zig11-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L11-L15)

The driver uses a state machine to handle extended keys:

1. **Prefix Detection**: Scancodes starting with `0xE0` trigger the `extended` flag [src/kernel/inputs/keyboard.zig161-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L161-L164)
2. **Modifier Tracking**: The `updateModifiers` function maintains the global state of `shift_down`, `ctrl_down`, and `alt_down`[src/kernel/inputs/keyboard.zig101-103](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L101-L103)
3. **ASCII Mapping**: Raw codes are looked up in `KEYMAP` or `KEYMAP_SHIFTED`[src/kernel/inputs/keyboard.zig27-95](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L27-L95)
4. **Buffering**: Valid characters are pushed into a `RingBuffer` to be read by the kernel's terminal [src/kernel/inputs/keyboard.zig197-198](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L197-L198)

### Keyboard Logic Entity Map

This diagram maps the logical keyboard processing steps to the specific code entities in `keyboard.zig`.

Title: Keyboard Input Data Flow

Sources: [src/kernel/inputs/keyboard.zig113-159](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L113-L159)[src/kernel/inputs/key_event.zig8-11](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/key_event.zig#L8-L11)

### Key Mapping and Modifiers

The driver supports standard US QWERTY layouts through static tables.

| Table | Purpose | Scancode Range |
| --- | --- | --- |
| `KEYMAP` | Standard lowercase and numbers | 0x00 - 0x7F |
| `KEYMAP_SHIFTED` | Uppercase and symbols (!, @, #, etc.) | 0x00 - 0x7F |

Special handling is provided for `Ctrl` combinations. If `ctrl_down` is true, the character is masked with `0x1F` to produce standard control characters (e.g., Ctrl-C becomes `0x03`) [src/kernel/inputs/keyboard.zig191-192](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L191-L192)

Sources: [src/kernel/inputs/keyboard.zig27-95](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L27-L95)[src/kernel/inputs/keyboard.zig187-195](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L187-L195)

---

## Mouse Driver

The mouse driver in `src/kernel/drivers/mouse.zig` initializes the PS/2 auxiliary port and configures the device for "Streaming Mode." In this mode, the mouse automatically sends 3-byte packets to the controller whenever movement or button clicks occur.

### Initialization Sequence

The `initMouse()` function performs a handshake with the 8042 PS/2 controller [src/kernel/drivers/mouse.zig58-81](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L58-L81):

1. **Enable Port**: Sends `0xA8` to port `0x64` to enable the auxiliary device [src/kernel/drivers/mouse.zig59-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L59-L61)
2. **Enable IRQ12**: Reads the controller configuration byte (command `0x20`), sets bit 1, and writes it back via command `0x60`[src/kernel/drivers/mouse.zig63-72](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L63-L72)
3. **Default State**: Sends `0xF6` to the mouse to reset sampling rates and resolution [src/kernel/drivers/mouse.zig74-76](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L74-L76)
4. **Enable Streaming**: Sends `0xF4` to tell the mouse to start sending data [src/kernel/drivers/mouse.zig78-80](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L78-L80)

### PS/2 Controller Communication

The driver interacts with the controller through two primary I/O ports:

- **0x64**: Status Register (Read) / Command Register (Write) [src/kernel/drivers/mouse.zig9](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L9-L9)
- **0x60**: Data Port (Read/Write) [src/kernel/drivers/mouse.zig10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L10-L10)

Title: PS/2 Mouse Controller Interface

Sources: [src/kernel/drivers/mouse.zig22-45](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L22-L45)[src/kernel/drivers/mouse.zig58-81](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig#L58-L81)

---

## Input Buffering: The RingBuffer

To prevent dropping inputs during heavy CPU load, CadenzaOS employs a circular queue (`RingBuffer`) for keyboard characters.

### Implementation Details

The `RingBuffer` is a fixed-size array of 64 bytes [src/kernel/inputs/keyboard.zig119-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L119-L122)

- **push(ch)**: Increments the `head` pointer. If the buffer is full (head + 1 == tail), the character is dropped to maintain buffer integrity [src/kernel/inputs/keyboard.zig126-135](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L126-L135)
- **pop()**: Increments the `tail` pointer and returns the character. Returns `null` if the buffer is empty [src/kernel/inputs/keyboard.zig137-145](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L137-L145)

This mechanism decouples the Interrupt Service Routine (ISR) from the Terminal UI. The ISR only performs the `push` operation [src/kernel/inputs/keyboard.zig197](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L197-L197) while the Shell/Terminal task polls `readChar()` at its own cadence [src/kernel/inputs/keyboard.zig153-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L153-L155)

Sources: [src/kernel/inputs/keyboard.zig117-155](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/keyboard.zig#L117-L155)