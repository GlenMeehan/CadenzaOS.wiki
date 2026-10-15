## Purpose

CadenzaOS is a 64-bit operating system built in Zig for bare-metal x86-64, featuring kernel-level behavioral intelligence, adaptive security, and a custom extent-based filesystem. Used for low-level systems research and OS development.

## Key Technologies

Zig, x86-64 Assembly (NASM), GNU Binutils, QEMU, VESA VBE, ATA Block Devices

## Top-Level Structure

- `src/boot/` - 16-bit real mode bootloader
- `src/stage2/` - Protected/long mode setup stage
- `src/kernel/` - Core kernel logic and coordination
- `src/kernel/fs/` - CodaFS filesystem and ATA driver
- `src/kernel/interrupts/` - Interrupt stubs and handlers
- `userland/` - User-space applications and binaries
- `build.sh` - Build orchestration and disk imaging
- `linker.ld` - Higher-half kernel memory layout

## Key Concepts

- CodaFS: Extent-based custom filesystem with embedded superblocks.
- The Conductor: Kernel state machine managing system policy and tempo.
- The Composer: Markov chain engine for command prediction and ghost text.
- SystemPolicy: Operational modes (ADMIN, DEV, GAMING) driving security.
- SpaceManager: Extent allocator for tracking disk block ranges.
- IoEvent: Telemetry recording I/O cycle latency via `rdtsc`.
- Unreal Mode: Hybrid 16-bit mode with 4 GiB segment access limits.
- Higher-Half Kernel: Virtual memory mapping starting at `0xFFFFFF8000000000`.
- E820: BIOS physical memory map discovery structure.
- Scratch Page: Physical page at `0x7000` for binary loading and IPC.