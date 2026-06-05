# IDT, PIC, and Exception Handling
Relevant source files
- [src/kernel/arch_utils.s](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s)
- [src/kernel/convert.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/convert.zig)
- [src/kernel/drivers/mouse.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/drivers/mouse.zig)
- [src/kernel/fs/coda_file.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig)
- [src/kernel/idt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm)

This section documents the low-level interrupt infrastructure of CadenzaOS, covering the initialization of the Interrupt Descriptor Table (IDT), the remapping of the 8259A Programmable Interrupt Controller (PIC), and the unified assembly-to-Zig exception handling pipeline.

## Interrupt Descriptor Table (IDT)

The IDT is a 256-entry table that defines how the CPU responds to interrupts and exceptions in x86_64 Long Mode [src/kernel/idt.zig7-8](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L7-L8) Each entry is a 16-byte `IDTEntry` packed struct containing the handler's virtual address (split across `offset_low`, `offset_mid`, and `offset_high`), the code segment selector, and gate flags [src/kernel/idt.zig24-32](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L24-L32)

### IDT Configuration

The global `idt` array is 16-byte aligned as required by the CPU [src/kernel/idt.zig40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L40-L40) The `IDTR` structure holds the limit (size - 1) and the base address of this array [src/kernel/idt.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L34-L37)

| Field | Value in CadenzaOS | Description |
| --- | --- | --- |
| `cs_selector` | `0x08` | Kernel code segment [src/kernel/idt.zig100](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L100-L100) |
| `flags` | `0x8E` | Present, Ring 0, Interrupt Gate [src/kernel/idt.zig101](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L101-L101) |
| `vector range` | 0–31 | Reserved for CPU Exceptions [src/kernel/idt.zig54-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L54-L77) |
| `vector range` | 32–47 | Remapped Hardware IRQs [src/kernel/pic.zig23-25](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L23-L25) |

### Initialization Flow

1. **Gate Setup**: The `init()` function populates the first 15 exception gates using `setIDTEntry()`[src/kernel/idt.zig103-115](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L103-L115)
2. **Loading**: The `load_idt` assembly routine is called with the `IDTR` pointer to execute the `lidt` instruction [src/kernel/idt.zig121](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L121-L121)[src/kernel/arch_utils.s14-16](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L14-L16)
3. **IRQ Mapping**: Hardware interrupts are mapped starting at vector 32 using `setIrqHandler()`[src/kernel/idt.zig184-187](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L184-L187)

**Sources:**[src/kernel/idt.zig1-122](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L1-L122)[src/kernel/arch_utils.s1-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L1-L17)

## Programmable Interrupt Controller (PIC)

CadenzaOS uses dual 8259A PICs. By default, the PIC maps hardware IRQs 0–7 to vectors 8–15, which conflicts with CPU exceptions (e.g., Double Fault). The `pic.zig` module remaps these to the 0x20–0x2F range [src/kernel/pic.zig8-9](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L8-L9)

### PIC Remapping Logic

The `remap()` function communicates with the Master (0x20/0x21) and Slave (0xA0/0xA1) PICs using Initialization Command Words (ICW) [src/kernel/pic.zig14-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L14-L17):

- **ICW1**: Starts initialization mode [src/kernel/pic.zig32-33](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L32-L33)
- **ICW2**: Sets the vector offsets (0x20 for Master, 0x28 for Slave) [src/kernel/pic.zig35-37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L35-L37)
- **ICW3**: Configures the cascade (Slave connected to Master's IRQ2) [src/kernel/pic.zig40-41](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L40-L41)
- **ICW4**: Sets 8086/88 mode [src/kernel/pic.zig44-45](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L44-L45)

### IRQ Masking

Interrupts are enabled individually via `unmaskIrq(irq)`. This performs a bitwise AND on the PIC data port to clear the mask bit for the specific IRQ line [src/kernel/pic.zig55-65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L55-L65)

**Sources:**[src/kernel/pic.zig1-66](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L1-L66)

## Exception Handling Pipeline

Exceptions follow a path from hardware-triggered stubs to a unified Zig-level handler that provides diagnostic information.

### Assembly Stubs and Normalization

Because some x86 exceptions push an error code onto the stack while others do not, `irq_stubs.asm` provides normalization stubs.

- **No Error Code**: Stubs like `exception0_asm` push a dummy `0` and then the exception number [src/kernel/interrupts/irq_stubs.asm108-111](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L108-L111)
- **With Error Code**: Stubs like `exception13_asm` (GPF) only push the exception number, as the CPU has already pushed the error code [src/kernel/interrupts/irq_stubs.asm153-156](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L153-L156)

All stubs then jump to `exception_common`, which saves general-purpose registers using the `PUSH_REGS` logic and ensures 16-byte stack alignment before calling the Zig wrapper [src/kernel/interrupts/irq_stubs.asm167-186](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L167-L186)

### Zig Exception Handler

The `exceptionHandlerWrapper` receives a pointer to the saved stack frame [src/kernel/idt.zig168](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L168-L168) It extracts the exception number and error code to call `exceptionHandler`, which:

1. Clears the screen to a "Red Screen of Death" (blue/red VGA colors) [src/kernel/idt.zig129](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L129-L129)
2. Prints the exception name from the `exception_names` table [src/kernel/idt.zig136-138](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L136-L138)
3. Displays the hexadecimal error code [src/kernel/idt.zig141](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L141-L141)
4. Enters an infinite `cli; hlt` loop to halt the system [src/kernel/idt.zig143-145](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L143-L145)

### Interrupt Data Flow

The following diagram illustrates the flow from a CPU Exception to the high-level Zig handler.

[Flowchart Diagram]

**Sources:**[src/kernel/interrupts/irq_stubs.asm100-204](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L100-L204)[src/kernel/idt.zig128-173](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L128-L173)

## Code Entity Map

The relationship between system components and the code entities that implement them is detailed below.

### Hardware Control and Remapping

This diagram bridges the physical PIC hardware and the BIOS memory map to the Zig initialization logic.

[Flowchart Diagram]

**Sources:**[src/kernel/pic.zig1-66](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/pic.zig#L1-L66)[src/kernel/idt.zig1-187](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L1-L187)[src/kernel/arch_utils.s1-17](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L1-L17)[src/stage2/stage2.asm23-160](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/stage2/stage2.asm#L23-L160)

### Register and Context Management

Key structures and macros used to preserve system state during transitions.

| Entity | File | Role |
| --- | --- | --- |
| `PUSH_REGS` | `irq_stubs.asm` | Macro saving RAX, RCX, RDX, RBX, RSI, RDI, R8-R11 [src/kernel/interrupts/irq_stubs.asm45-59](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L45-L59) |
| `switch_tasks` | `arch_utils.s` | Saves current registers to `old_rsp` and loads `new_rsp` for multitasking [src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L21-L61) |
| `exception_names` | `idt.zig` | String table for human-readable fault reporting [src/kernel/idt.zig54-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L54-L77) |
| `IDTR` | `idt.zig` | Packed struct used by `lidt` instruction [src/kernel/idt.zig34-37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L34-L37) |

**Sources:**[src/kernel/interrupts/irq_stubs.asm45-59](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/interrupts/irq_stubs.asm#L45-L59)[src/kernel/arch_utils.s21-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/arch_utils.s#L21-L61)[src/kernel/idt.zig34-77](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/idt.zig#L34-L77)