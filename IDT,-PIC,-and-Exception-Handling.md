# IDT, PIC, and Exception Handling
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/convert.zig)
- [src/kernel/drivers/mouse.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/mouse.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig)
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig)

This section documents the low-level interrupt infrastructure of CadenzaOS, covering the initialization of the Interrupt Descriptor Table (IDT), the remapping of the 8259A Programmable Interrupt Controller (PIC), and the unified assembly-to-Zig exception handling pipeline.

## Interrupt Descriptor Table (IDT)

The IDT is a 256-entry table that defines how the CPU responds to interrupts and exceptions in x86_64 Long Mode [src/kernel/idt.zig3-8](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L3-L8) Each entry is a 16-byte `IDTEntry` packed struct containing the handler's virtual address (split across `offset_low`, `offset_mid`, and `offset_high`), the code segment selector, and gate flags [src/kernel/idt.zig24-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L24-L32)

### IDT Configuration

The global `idt` array is 16-byte aligned as required by the CPU [src/kernel/idt.zig40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L40-L40) The `IDTR` structure holds the limit (size - 1) and the base address of this array [src/kernel/idt.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L34-L37)

| Field | Value in CadenzaOS | Description |
| --- | --- | --- |
| `cs_selector` | `0x08` | Kernel code segment [src/kernel/idt.zig100](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L100-L100) |
| `flags` | `0x8E` | Present, Ring 0, Interrupt Gate [src/kernel/idt.zig101](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L101-L101) |
| `vector range` | 0–31 | Reserved for CPU Exceptions [src/kernel/idt.zig54-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L54-L77) |
| `vector range` | 32–47 | Remapped Hardware IRQs [src/kernel/pic.zig23-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L23-L26) |

### Initialization Flow

1. **Gate Setup**: The `init()` function populates the first 15 exception gates using `setIDTEntry()`[src/kernel/idt.zig103-115](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L103-L115)
2. **Loading**: The `load_idt` assembly routine is called with the `IDTR` pointer to execute the `lidt` instruction [src/kernel/idt.zig121](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L121-L121)[src/kernel/arch_utils.s14-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L14-L16)
3. **IRQ Mapping**: Hardware interrupts are mapped starting at vector 32 using `setIrqHandler()`[src/kernel/idt.zig184-187](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L184-L187)

**Sources:**[src/kernel/idt.zig1-122](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L1-L122)[src/kernel/arch_utils.s1-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L1-L17)[src/kernel/pic.zig23-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L23-L26)

## Programmable Interrupt Controller (PIC)

CadenzaOS uses dual 8259A PICs. By default, the PIC maps hardware IRQs 0–7 to vectors 8–15, which conflicts with CPU exceptions (e.g., Double Fault). The `pic.zig` module remaps these to the 0x20–0x2F range [src/kernel/pic.zig8-9](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L8-L9)

### PIC Remapping Logic

The `remap()` function communicates with the Master (0x20/0x21) and Slave (0xA0/0xA1) PICs using Initialization Command Words (ICW) [src/kernel/pic.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L14-L17):

- **ICW1**: Starts initialization mode [src/kernel/pic.zig31-33](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L31-L33)
- **ICW2**: Sets the vector offsets (e.g., 0x20 for Master, 0x28 for Slave) [src/kernel/pic.zig35-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L35-L37)
- **ICW3**: Configures the cascade (Slave connected to Master's IRQ2) [src/kernel/pic.zig39-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L39-L41)
- **ICW4**: Sets 8086/88 mode [src/kernel/pic.zig43-45](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L43-L45)

### IRQ Masking

Interrupts are enabled individually via `unmaskIrq(irq)`. This performs a bitwise AND on the PIC data port to clear the mask bit for the specific IRQ line, allowing the signal to reach the CPU [src/kernel/pic.zig55-65](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L55-L65)

**Sources:**[src/kernel/pic.zig1-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L1-L66)

## Exception Handling Pipeline

Exceptions follow a path from hardware-triggered stubs to a unified Zig-level handler that provides diagnostic information.

### Assembly Stubs and Normalization

Because some x86 exceptions push an error code onto the stack while others do not, `irq_stubs.asm` provides normalization stubs.

- **No Error Code**: Stubs like `exception0_asm` (Divide by Zero) push a dummy `0` and then the exception number [src/kernel/interrupts/irq_stubs.asm157-160](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L157-L160)
- **With Error Code**: Stubs like `exception13_asm` (General Protection Fault) only push the exception number, as the CPU has already pushed the error code [src/kernel/interrupts/irq_stubs.asm202-205](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L202-L205)

All stubs then jump to `exception_common`, which saves general-purpose registers (RAX, RCX, RDX, RSI, RDI, R8-R11) and ensures 16-byte stack alignment before calling the Zig wrapper [src/kernel/interrupts/irq_stubs.asm216-235](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L216-L235)

### Zig Exception Handler

The `exceptionHandlerWrapper` receives a pointer to the stack frame [src/kernel/idt.zig168](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L168-L168) It extracts the exception number and error code to call `exceptionHandler`, which:

1. Clears the screen to a "Red Screen of Death" (blue background, red foreground) [src/kernel/idt.zig129](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L129-L129)
2. Prints the exception name from the `exception_names` table [src/kernel/idt.zig136-138](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L136-L138)
3. Displays the hexadecimal error code using `conv.toHex`[src/kernel/idt.zig140-141](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L140-L141)
4. Enters an infinite `cli; hlt` loop to halt the system [src/kernel/idt.zig143-145](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L143-L145)

### Interrupt Data Flow

The following diagram illustrates the flow from a CPU Exception to the high-level Zig handler.

```mermaid
flowchart TD
    subgraph Zig_Space_idt_zig_ ["Zig_Space_(idt.zig)"]
        G["exceptionHandlerWrapper()"]
        H["exceptionHandler()"]
        I["vga.clearScreen(15, 4)"]
        J["asm_cli_hlt"]
    end
    subgraph Assembly_Space_irq_stubs_asm_ ["Assembly_Space_(irq_stubs.asm)"]
        C["exception14_asm"]
        D["exception_common"]
        E["push_registers"]
        F["call_exceptionHandlerWrapper"]
    end
    subgraph Hardware_Space
        A["CPU_Exception_(e.g._Page_Fault)"]
        B["IDT_Gate_(Vector_14)"]
    end
    A --> B
    B --> C
    C --> D
    D --> E
    E --> F
    F --> G
    G --> H
    H --> I
    I --> J
```

**Sources:**[src/kernel/interrupts/irq_stubs.asm157-252](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L157-L252)[src/kernel/idt.zig128-172](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L128-L172)

## Code Entity Map

The relationship between system components and the code entities that implement them is detailed below.

### Hardware Control and Remapping

This diagram bridges the physical PIC hardware and IDT configuration to the Zig initialization logic.

```mermaid
flowchart LR
    subgraph arch_utils_s ["arch_utils.s"]
        A1["load_idt(ptr)"]
    end
    subgraph idt_zig ["idt.zig"]
        I1["init()"]
        I2["setIDTEntry()"]
        I3["setIrqHandler()"]
        I4["IDTEntry_(packed_struct)"]
    end
    subgraph pic_zig ["pic.zig"]
        P1["remap(master_offset, slave_offset)"]
        P2["unmaskIrq(irq)"]
    end
    I1 --> I2
    I1 --> A1
    I3 --> I2
    P1 -.-> I3
```

**Sources:**[src/kernel/pic.zig1-66](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/pic.zig#L1-L66)[src/kernel/idt.zig1-187](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L1-L187)[src/kernel/arch_utils.s11-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L11-L16)

### Register and Context Management

Key structures and macros used to preserve system state during transitions and task switches.

| Entity | File | Role |
| --- | --- | --- |
| `PUSH_REGS` | `irq_stubs.asm` | Macro saving R15-R8, RDI, RSI, RBX, RDX, RCX, RAX, RBP [src/kernel/interrupts/irq_stubs.asm46-62](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L46-L62) |
| `switch_tasks` | `arch_utils.s` | Saves current registers to `old_stack` and loads `new_stack` for cooperative multitasking [src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L21-L61) |
| `InterruptContext` | `scheduler.zig` | Packed struct matching the hardware interrupt frame + manual register push [src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38) |
| `exception_names` | `idt.zig` | String table for human-readable fault reporting [src/kernel/idt.zig54-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L54-L77) |
| `IDTR` | `idt.zig` | Packed struct containing IDT limit and base address [src/kernel/idt.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L34-L37) |

**Sources:**[src/kernel/interrupts/irq_stubs.asm46-62](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/interrupts/irq_stubs.asm#L46-L62)[src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/arch_utils.s#L21-L61)[src/kernel/scheduler.zig25-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L25-L38)[src/kernel/idt.zig34-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/idt.zig#L34-L77)