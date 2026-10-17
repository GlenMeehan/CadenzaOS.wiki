## Purpose

CadenzaOS is a 64-bit experimental bare-metal operating system built from scratch in Zig for x86-64 hardware, featuring integrated behavioral security and a custom filesystem. It serves as a platform for low-level systems research and custom kernel development.

## Key Technologies

Zig 0.16.0, x86-64 Assembly (NASM), QEMU, VESA Framebuffer, ATA PIO, APIC, PIC

## Top-Level Structure

- `src/boot/` — Stage 1 bootloader sector
- `src/stage2/` — Long mode setup loader
- `src/kernel/kernel.zig` — Main boot orchestration module
- `src/kernel/shell.zig` — Interactive line-oriented shell
- `src/kernel/fs/coda_fs.zig` — Extent-based CodaFS filesystem
- `src/kernel/scheduler.zig` — Preemptive task scheduler
- `src/kernel/conductor.zig` — Behavioral telemetry manager
- `src/kernel/config.zig` — Centralized kernel configuration
- `build.sh` — Packaging and build pipeline

## Key Concepts

- CodaFs: Custom extent-based filesystem with superblock and RAM disk backing.
- Conductor: State machine tracking command velocity and system latency.
- Composer: Markov chain engine for command prediction and habit persistence.
- SystemPolicy: Operational safety presets (`ADMIN`, `DEV`, `GAMING`).
- CommandID: Compact `u8` enum representing recognized shell operations.
- FixedBufferAllocator: Dedicated 64KB per-command scratch buffer for allocations.
- Scratch Page: Physical memory page (`0x7000`) for inter-process byte communication.
- Syscall Interface: Software interrupt gateway via `int $0x80`.
- TaskState: Lifecycle states for tasks (`Ready`, `Running`, `Suspended`, `Dead`).
- FrameAllocator: Physical memory bitmap allocator managing reserved ranges.
- APIC: Advanced Programmable Interrupt Controller for timer and hardware IRQs.