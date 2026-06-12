# Syscall Gateway and System Utilities
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig)
- [src/kernel/panic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/system.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

This section documents the primary interface between user-space tasks and the kernel, as well as the low-level utility modules used for system control, error handling, and data conversion. The syscall gateway provides a controlled entry point into kernel logic, specifically for I/O and telemetry updates, while the system utilities manage hardware-level power states and diagnostic output.

## 1. Syscall Gateway

The syscall gateway is implemented in `syscall.zig`. It provides a centralized dispatch mechanism for tasks to request services from the kernel. CadenzaOS utilizes a simple `call()` function that takes a `SyscallID` and two 64-bit arguments.

### Syscall Dispatch Logic

The `call()` function [src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L14-L63) serves as the primary dispatcher. It uses a switch statement to route requests based on the `SyscallID` enum [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12)

| ID | Name | Description | Arguments |
| --- | --- | --- | --- |
| `0` | `WRITE_TEXT` | Outputs text to the VGA buffer. | `arg1`: Pointer, `arg2`: Length |
| `1` | `GET_TEMPO` | Returns the current `ConductorState`. | N/A |
| `2` | `RECORD_HABIT` | Updates the Markov transition table. | `arg1`: Prev ID, `arg2`: Curr ID |

### Safety Fence and Learning

The `RECORD_HABIT` syscall [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61) includes a safety fence. Because the internal `transition_table` is sized for specific command ranges, the gateway rejects any index `16` or higher [src/kernel/syscall.zig33-35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L33-L35)

If valid, it performs the following:

1. **Surprise Calculation**: It calculates the "surprise" value by subtracting the current sequence score from the top score in that row [src/kernel/syscall.zig41-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L41-L48)
2. **Anomaly Detection**: An anomaly is flagged if the surprise exceeds 100 and the current score is low (< 40) [src/kernel/syscall.zig52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L52-L52)
3. **Learning**: It increments the habit weight in `conductor.transition_table` by 10, capped at `65525`[src/kernel/syscall.zig56-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L56-L58)

### Data Flow: Syscall to Kernel Subsystems

The following diagram illustrates how a syscall propagates through the gateway to internal kernel state.

**Syscall Dispatch Flow**

```mermaid
flowchart TD
    subgraph subGraph1 ["Kernel Space"]
        VGA["vga.writeString()"]
        Cond["conductor.current_state"]
        Habit["conductor.transition_table"]
        Fence["p_raw & c_raw < 16?"]
        Calc["Calculate Surprise"]
        Update["Weight += 10"]
        Reject["Return 0"]
    end
    subgraph subGraph0 ["User Space / Task"]
        Task["Task/Shell"]
        Gateway["syscall.call()"]
    end
    Task --> Gateway
    Gateway --> VGA
    Gateway --> Cond
    Gateway --> Habit
    Habit --> Fence
    Fence --> Calc
    Calc --> Update
    Fence --> Reject
```

Sources: [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12)[src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L14-L63)[src/kernel/conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L16-L16)[src/kernel/syscall.zig33-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L33-L58)

---

## 2. System Power Control

The `system.zig` module provides non-returning functions to control the machine's power state. These functions interact directly with I/O ports to communicate with the chipset or legacy controllers.

### Shutdown and Reboot Implementation

- **`shutdown()`**: Targets QEMU/Bochs specifically by writing `0x2000` to the ACPI I/O port `0x604`[src/kernel/system.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L14-L17)
- **`reboot()`**: Attempts a modern reset via the Reset Control Register (`0xCF9`) using flags `0x02` (request) and `0x06` (full system reset) [src/kernel/system.zig27-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L27-L32) It provides a legacy fallback via the keyboard controller (port `0x64`, command `0xFE`) [src/kernel/system.zig35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L35-L35)

Both functions terminate in an infinite `hlt` loop to ensure the CPU does not execute trailing garbage if the hardware fails to respond [src/kernel/system.zig20-22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L20-L22)[src/kernel/system.zig38-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L38-L40)

Sources: [src/kernel/system.zig1-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L1-L41)

---

## 3. Kernel Panic (Red Screen of Death)

The `panic.zig` module overrides the standard Zig panic handler to provide a "Red Screen" diagnostic interface.

### Panic Procedure

When `panic()` is invoked [src/kernel/panic.zig15-19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L15-L19):

1. **Visual Feedback**: The entire VGA text buffer at `0xB8000` is filled with white-on-red spaces (`0x4F20`) [src/kernel/panic.zig21-28](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L21-L28)
2. **Diagnostics**: The panic message and the return address (converted to hex via `convert.toHex`) are printed to the center of the screen using `vga.writeStringAt`[src/kernel/panic.zig31-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L31-L41)
3. **CPU Lock**: The system enters a `cli; hlt` loop, disabling interrupts and halting the processor to prevent further state corruption [src/kernel/panic.zig44-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L44-L46)

Sources: [src/kernel/panic.zig1-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L1-L48)

---

## 4. Freestanding Utilities

Because CadenzaOS is a freestanding kernel, it cannot rely on the standard library's formatting or parsing tools. `convert.zig` provides essential numeric conversion utilities.

### Conversion Functions

- **`toHex(T, value, buf)`**: Converts an integer to a fixed-width uppercase hexadecimal string without the `0x` prefix [src/kernel/convert.zig22-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L22-L58) It uses bit-shifting and nibble extraction based on the bit-width of type `T`[src/kernel/convert.zig38-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L38-L54)
- **`u32ToStr(buf, value)`** & **`u64ToStr(buf, value)`**: Convert unsigned integers to decimal ASCII strings by repeatedly performing modulo 10 operations and writing into the provided buffer from right to left [src/kernel/convert.zig66-82](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L66-L82)[src/kernel/convert.zig104-120](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L104-L120)
- **`strToU32(s)`**: Parses a decimal ASCII string into a `u32`. It returns `error.InvalidDigit` if a non-numeric character is encountered [src/kernel/convert.zig90-102](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L90-L102)

### Utility Relationship Diagram

This diagram maps the logical conversion needs to the specific functions provided in the `convert.zig` module.

**Utility Mapping**

```mermaid
flowchart LR
    subgraph convert_zig ["convert.zig"]
        toHex["toHex()"]
        u32ToStr["u32ToStr()"]
        u64ToStr["u64ToStr()"]
        strToU32["strToU32()"]
    end
    subgraph subGraph0 ["Data Types"]
        U64["u64 / usize"]
        U32["u32"]
        STR["ASCII String"]
    end
    U64 --> toHex
    U32 --> u32ToStr
    U64 --> u64ToStr
    STR --> strToU32
    toHex --> STR
    u32ToStr --> STR
    u64ToStr --> STR
```

Sources: [src/kernel/convert.zig1-121](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L1-L121)

---

## 5. Summary Table of Key Entities

| File | Entity | Role |
| --- | --- | --- |
| `syscall.zig` | `SyscallID` | Enum defining supported kernel entry points (WRITE_TEXT, GET_TEMPO, RECORD_HABIT). |
| `system.zig` | `shutdown()` | ACPI-based poweroff (Port 0x604) for virtualized environments. |
| `system.zig` | `reboot()` | Dual-path reset (Reset Control Register 0xCF9 and Keyboard Controller). |
| `panic.zig` | `panic()` | Critical error handler with VGA red-screen output and `cli+hlt` loop. |
| `convert.zig` | `toHex()` | Freestanding integer-to-hexadecimal converter using nibble shifting. |
| `arch_utils.s` | `load_idt` | Assembly wrapper for the `lidt` instruction using `%rdi` as pointer. |
| `arch_utils.s` | `switch_tasks` | Assembly routine for context switching (saves/restores 15 registers). |

Sources: [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12)[src/kernel/system.zig14-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L14-L41)[src/kernel/panic.zig15-19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L15-L19)[src/kernel/convert.zig22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig#L22-L22)[src/kernel/arch_utils.s14-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L14-L16)[src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L21-L61)