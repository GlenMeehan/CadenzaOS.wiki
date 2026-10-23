# Stage 1 and Stage 2 Bootloader
Relevant source files
- [linker.ld](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/linker.ld)
- [src/boot/boot.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm)
- [src/stage2/stage2.asm](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm)

The CadenzaOS boot process is a multi-stage sequence designed to transition the system from a legacy BIOS environment into a modern 64-bit Long Mode kernel. This involves managing hardware constraints of the x86 architecture, probing system memory, and establishing the initial paging structures required for a higher-half kernel.

## Stage 1: The MBR (boot.asm)

The Stage 1 bootloader is a 512-byte Master Boot Record (MBR) located at the first sector of the boot disk. It is loaded by the BIOS at physical address `0x7C00`[src/boot/boot.asm5-9](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L5-L9)

### Responsibilities

- **Disk Loading**: It uses BIOS Interrupt `0x13` (CHS read) to load Stage 2 from the disk [src/boot/boot.asm19-27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L19-L27)
- **Memory Layout**: It loads 20 sectors (10 KiB) starting from Sector 2 into physical address `0x7E00`, immediately following the MBR [src/boot/boot.asm21-24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L21-L24)
- **Handoff**: Once the read is successful, it performs a near jump to `0x7E00` to begin Stage 2 execution [src/boot/boot.asm31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L31-L31)

**Sources:**[src/boot/boot.asm1-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L1-L41)

---

## Stage 2: Environment Preparation (stage2.asm)

Stage 2 is responsible for the heavy lifting of system initialization while still in Real Mode, before transitioning through Protected Mode to Long Mode.

### Phase 1: Real Mode Discovery

Before leaving Real Mode, the bootloader queries the BIOS for the system memory map using the `E820` interface.

- **Memory Probing**: It iterates through memory regions via `int 0x15, eax=0xE820`, storing the results in a buffer at `0x9000` (`E820_BUF`) [src/stage2/stage2.asm73-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L73-L89)
- **Entry Tracking**: The total number of memory entries is stored at `0x8FF8` (`MMAP_COUNT`) for the kernel to ingest later [src/stage2/stage2.asm92-93](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L92-L93)

### Phase 2: Protected Mode Transition

To access more than 1 MiB of memory and prepare for 64-bit mode, the CPU must first enter 32-bit Protected Mode.

- **GDT Installation**: A Global Descriptor Table (GDT) is defined with 32-bit and 64-bit segments and loaded via `lgdt`[src/stage2/stage2.asm105-111](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L105-L111)
- **A20 Line**: The A20 gate is enabled via the System Control Port A (`0x92`) to allow access to all physical memory [src/stage2/stage2.asm126-128](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L126-L128)
- **CR0 Switch**: Bit 0 of `CR0` is set to enable Protected Mode, followed by a far jump to flush the prefetch queue and load the 32-bit code selector (`0x08`) [src/stage2/stage2.asm136-141](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L136-L141)

### Phase 3: Kernel Loading (ATA PIO)

Once in 32-bit Protected Mode, the bootloader can no longer use BIOS interrupts. It uses a custom ATA PIO driver to load the kernel.

- **ATA Read**: The `ata_read_sector` function interacts with I/O ports (Command `0x20` for Read Sectors) to pull the kernel from disk [src/stage2/stage2.asm195-199](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L195-L199)
- **Load Address**: The kernel is loaded into physical memory at the 1 MiB mark (`KERNEL_LOAD_PHYS`) [src/stage2/stage2.asm27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L27-L27)

**Sources:**[src/stage2/stage2.asm1-203](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L1-L203)

---

## Transition to Long Mode

The final transition to 64-bit Long Mode requires the construction of a 4-level paging hierarchy and the initialization of SSE instructions.

### Page Table Construction

Stage 2 builds a minimal identity map and a higher-half mirror to support the kernel's execution at `0xFFFFFFFF80000000` (`KERNEL_OFFSET`) [src/stage2/stage2.asm26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L26-L26)

| Table Level | Physical Address | Mapping Responsibility |
| --- | --- | --- |
| **PML4** | `0x1000` | Maps Entry 0 (identity) and Entry 511 (higher-half) [src/stage2/stage2.asm34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L34-L34) |
| **PDPT** | `0x2000` | Page Directory Pointer Table [src/stage2/stage2.asm35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L35-L35) |
| **PD** | `0x3000` | Page Directory using 2 MiB large pages [src/stage2/stage2.asm36](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L36-L36) |

### The Boot Info Structure

Data collected during the boot process is packed into a `BOOT_INFO` structure at `0x7000` and passed to the kernel via the `RDI` register [src/stage2/stage2.asm52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L52-L52) This structure includes:

- Physical start/end addresses of the kernel [src/stage2/stage2.asm42-43](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L42-L43)
- The `E820` memory map address and entry count [src/stage2/stage2.asm46-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L46-L48)
- The address of the `PML4` table [src/stage2/stage2.asm49](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L49-L49)

### Sequence Diagram: Mode Transitions

This diagram illustrates the flow of control and mode changes from power-on to kernel entry.

```mermaid
sequenceDiagram
    participant B as "BIOS"
    participant S1 as "Stage_1_(boot.asm)"
    participant S2 as "Stage_2_(stage2.asm)"
    participant K as "Kernel_(kernel_entry)"
    Note over B,S1: "Real Mode (16-bit)"
    B->>S1: "Load MBR to 0x7C00"
    S1->>S2: "Load 20 sectors to 0x7E00"
    S1->>S2: "jmp 0x7E00"
    Note over S2: "E820 Memory Probing"
    S2->>S2: "Enable A20 & Load GDT"
    S2->>S2: "Set CR0.PE (Bit 0)"
    Note over S2: "Protected Mode (32-bit)"
    S2->>S2: "Load Kernel via ata_read_sector"
    S2->>S2: "Build PML4/PDPT/PD Tables"
    S2->>S2: "Set CR4.PAE & EFER.LME"
    S2->>S2: "Set CR3 (PML4_ADDR)"
    Note over S2: "Long Mode (64-bit)"
    S2->>K: "jmp KERNEL_OFFSET"
```

**Sources:**[src/stage2/stage2.asm1-203](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L1-L203)[src/boot/boot.asm1-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/boot/boot.asm#L1-L41)[linker.ld1-6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/linker.ld#L1-L6)

---

## Code Entity Mapping

The following diagram maps the logical boot phases to the specific assembly labels and constants defined in `stage2.asm`.

```

```

### Key Bootloader Constants

| Constant | Value | Description |
| --- | --- | --- |
| `E820_BUF` | `0x9000` | Destination for BIOS memory map [src/stage2/stage2.asm23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L23-L23) |
| `KERNEL_LOAD_PHYS` | `0x00100000` | Physical address where the kernel is loaded (1 MiB) [src/stage2/stage2.asm27](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L27-L27) |
| `EARLY_STACK_TOP` | `0x70000` | Temporary stack used during Stage 2 [src/stage2/stage2.asm30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L30-L30) |
| `PML4_ADDR` | `0x1000` | Physical base of the 64-bit page tables [src/stage2/stage2.asm34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L34-L34) |
| `BOOT_INFO_ADDR` | `0x7000` | Structure passed to the kernel in `RDI`[src/stage2/stage2.asm52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L52-L52) |
| `KERNEL_OFFSET` | `0xFFFFFF8000000000` | Higher-half virtual offset for kernel space [linker.ld4](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/linker.ld#L4-L4) |

**Sources:**[src/stage2/stage2.asm20-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/stage2/stage2.asm#L20-L52)[linker.ld4-6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/linker.ld#L4-L6)