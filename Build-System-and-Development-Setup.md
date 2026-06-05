# Build System and Development Setup
Relevant source files
- [build.sh](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh)
- [linker.ld](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld)
- [src/boot/boot.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/boot/boot.asm)

This page documents the build infrastructure of CadenzaOS, detailing the orchestration of the toolchain, the multi-stage compilation process, and the final construction of the bootable disk image. The build system is designed to transform high-level Zig code and low-level assembly into a higher-half x86_64 kernel, packaged within a raw disk image suitable for emulation or hardware deployment.

## Toolchain Requirements

CadenzaOS utilizes a diverse toolchain to handle the transition from 16-bit Real Mode to 64-bit Long Mode.

| Tool | Version/Requirement | Purpose |
| --- | --- | --- |
| **Zig** | `0.16.0` (Stable/Dev) | Kernel compilation, freestanding target support. |
| **NASM** | Latest | Assembling Stage 1 (MBR), Stage 2, and IRQ stubs. |
| **GNU as** | x86_64 | Assembling architecture utilities (`arch_utils.s`). |
| **GNU ld** | x86_64 | Final linking of kernel objects into ELF format. |
| **QEMU** | `qemu-system-x86_64` | System emulation and debugging. |

### Configuration

The primary configuration for the build environment is located in the `build.sh` script, where the path to the Zig compiler is defined [build.sh5-6](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L5-L6)

## Build Process Orchestration

The `build.sh` script manages the entire lifecycle of the OS image creation. It follows a 6-phase pipeline to ensure all dependencies are resolved and the disk layout is consistent.

### Build Pipeline Flow

The following diagram illustrates the data flow from source files to the final `disk.img`.

**Diagram: Build Pipeline and Artifact Generation**

[Flowchart Diagram]

Sources: [build.sh32-73](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L32-L73)[linker.ld1-44](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L1-L44)

### Key Build Phases

1. **Assembly**: The Stage 1 bootloader is assembled into a 512-byte flat binary [build.sh33-34](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L33-L34)
2. **Kernel Compilation**: The Zig kernel is compiled as a freestanding object. It uses `-mcmodel=kernel` and `-fPIC` to support the higher-half memory layout [build.sh38-40](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L38-L40)
3. **Linking**: `ld` combines the kernel object with assembly stubs. The `linker.ld` script ensures the kernel is linked at the virtual offset `0xFFFFFF8000000000` but loaded at physical address `0x100000` (1 MiB) [linker.ld4-6](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L4-L6)[build.sh45-47](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L45-L47)
4. **Configuration Injection**: The build script extracts the kernel entry point and size, writing them to `kernel_info.inc`[build.sh49-56](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L49-L56) This allows Stage 2 to know exactly how many sectors to load and where to jump.
5. **Disk Imaging**: `dd` is used to construct a 10MB raw image [build.sh63-65](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L63-L65)

## Disk Image Layout

The `disk.img` is a raw LBA-addressed file. The build system precisely places the components using `dd` with specific sector offsets.

| LBA Sector | Byte Offset | Content | Size |
| --- | --- | --- | --- |
| 0 | 0x0000 | **Stage 1 Bootloader (MBR)** | 512 Bytes |
| 1 | 0x0200 | **Stage 2 Bootloader** | 1024 Bytes (Truncated) |
| 3 | 0x0600 | **Kernel Binary** | Variable (Sectors calculated at build) |
| ~ | ~ | **CodaFS Partition** | Remainder of 10MB image |

Sources: [build.sh59-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L59-L60)[build.sh69-71](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L69-L71)[src/boot/boot.asm16-31](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/boot/boot.asm#L16-L31)

## Linker Configuration and Higher-Half Mapping

The `linker.ld` script is critical for the "Higher-Half" architecture of CadenzaOS. It defines the `KERNEL_OFFSET` at `0xFFFFFF8000000000`[linker.ld4](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L4-L4)

**Diagram: Memory Mapping Strategy**

[Flowchart Diagram]

The linker script also includes a safety assertion to ensure the kernel does not grow large enough to overwrite the RAM disk area in virtual memory:
`ASSERT(. < DISK_VIRT, "Error: Kernel has grown too large...")`[linker.ld42](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L42-L42)

Sources: [linker.ld4-10](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L4-L10)[linker.ld42](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/linker.ld#L42-L42)

## Running and Emulation

The `build.sh` script provides a shortcut for launching the OS in QEMU.

### Build and Run

```
./build.sh
```

This performs a clean build, deletes the old `disk.img` (triggering a fresh filesystem initialization by the kernel), and launches QEMU [build.sh25-29](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L25-L29)

### Run Only

```
./build.sh run
```

This launches QEMU using the existing `disk.img`, preserving the state of the CodaFS filesystem and any saved "Habits" or telemetry data [build.sh13-23](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L13-L23)

### QEMU Configuration

The system is launched with the following parameters [build.sh76-78](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L76-L78):

- `-m 1024`: 1 GB of RAM.
- `-drive format=raw,file=$IMG,cache=directsync`: Ensures disk writes are synchronous to simulate hardware persistence.
- `-vga std`: Standard VGA text mode support.
- `-no-reboot -no-shutdown`: Keeps the window open on triple faults or ACPI shutdowns for debugging.

Sources: [build.sh19-21](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L19-L21)[build.sh76-78](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/build.sh#L76-L78)