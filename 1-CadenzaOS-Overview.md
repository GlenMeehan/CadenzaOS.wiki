# CadenzaOS Overview
Relevant source files
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig)
- [src/kernel/globals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/globals.zig)

CadenzaOS is a 64-bit operating system built from scratch in [Zig 0.16.0](https://ziglang.org/), running on bare-metal x86-64 hardware [README.md7-8](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L7-L8) It is designed with a focus on architectural clarity, a custom extent-based filesystem (CodaFS), and a human-centric "Conductor" system that monitors system health and predicts user input through a Markov-chain-based shell called The Composer [README.md1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L1-L15)

The system transitions from a legacy BIOS environment through a multi-stage bootloader into a higher-half 64-bit kernel [src/kernel/kernel.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L1-L10) It implements preemptive multitasking, a modern Local APIC (LAPIC) and I/O APIC interrupt pipeline, and a policy-driven security model [README.md29-33](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L29-L33)

## Design Philosophy

The architecture of CadenzaOS is built around three core pillars:

1. **Predictive Interaction**: The kernel doesn't just execute commands; it learns from them. The `Composer` shell uses Markov chains to provide ghost-text suggestions and detect anomalous behavior [README.md26-28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L26-L28)
2. **Behavioral Intelligence**: The `Conductor` subsystem monitors I/O latency and command velocity, shifting the system state between `Optimal`, `Discordant`, and `Critical` to protect system integrity [README.md24-25](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L24-L25)
3. **Deterministic Storage**: CodaFS utilizes extent-based allocation and write-through integrity to ensure that the filesystem remains consistent even across unexpected shutdowns [README.md57-61](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L57-L61)

## System Architecture

The following diagram illustrates the relationship between the major kernel subsystems and their corresponding code entities.

### Kernel Subsystem Map

```

```

**Sources:**[src/kernel/kernel.zig1-50](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/kernel.zig#L1-L50)[src/kernel/shell.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/shell.zig#L1-L10)[src/kernel/fs/coda_fs.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/fs/coda_fs.zig#L1-L20)[src/kernel/config.zig132-153](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L132-L153)[src/kernel/scheduler.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/scheduler.zig#L1-L10)

## Key Subsystems

### 1. The Conductor & The Composer

The `Conductor` is the system's behavioral monitor, implemented as a kernel-level state machine [README.md24-25](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L24-L25) It tracks `Vitals` such as I/O latency and command input velocity [src/kernel/vitals.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/vitals.zig#L1-L10) If a user inputs commands too quickly (velocity entropy), the system triggers policy-based restrictions [README.md65-66](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L65-L66) The `Composer` shell provides predictive ghost-text and anomaly detection [README.md26-28](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L26-L28)

### 2. CodaFS (Adaptive Filesystem)

CodaFS is a custom extent-based filesystem. It tracks space using the `coda_sm.zig` Space Manager [README.md57-61](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L57-L61) It supports a "Policy-Aware Superblock" that stores the system's current `SystemPolicy` (`ADMIN`, `DEV`, or `GAMING`) [src/kernel/config.zig105-118](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L105-L118)

### 3. Preemptive Scheduler

The kernel implements a round-robin scheduler that supports up to 8 simultaneous tasks, defined by `max_tasks`[src/kernel/config.zig147](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L147-L147) It uses a 100Hz PIT frequency to provide a 10ms "tick" for context switching, configured in the `timer` struct [src/kernel/config.zig160-166](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L160-L166)

### 4. Memory Management

CadenzaOS identifies usable physical memory via the BIOS E820 map, which is then managed by a bitmap-based frame allocator [src/kernel/bitmap.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/bitmap.zig#L1-L10) The kernel initializes a global `kernel_allocator` and `fs_global` instance for dynamic needs [src/kernel/config.zig187-195](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L187-L195)[src/kernel/globals.zig9-17](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/globals.zig#L9-L17)

## Hardware & Software Interface

The kernel interacts with hardware through a set of drivers and abstraction layers, supporting both legacy 8259 PIC and modern APIC architectures via the `use_apic` toggle [src/kernel/config.zig167-173](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L167-L173)

### Hardware Interaction Flow

```

```

**Sources:**[src/kernel/drivers/ata.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/drivers/ata.zig#L1-L15)[README.md47-54](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/README.md?plain=1#L47-L54)[src/kernel/config.zig160-173](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/config.zig#L160-L173)[src/kernel/apic.zig1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/src/kernel/apic.zig#L1-L10)

## Child Pages

For detailed technical information on specific components, refer to the following sections:

- **[Getting Started: Building and Running](/GlenMeehan/CadenzaOS/1.1-getting-started:-building-and-running)**: Step-by-step guide to building CadenzaOS from source and running it in QEMU. Covers the `build.sh` script, toolchain requirements (Zig 0.16.0, NASM, binutils), and disk image creation. For details, see [Getting Started: Building and Running](/GlenMeehan/CadenzaOS/1.1-getting-started:-building-and-running).
- **[Repository Layout and Configuration](/GlenMeehan/CadenzaOS/1.2-repository-layout-and-configuration)**: Describes the directory structure and the role of `config.zig` as the central parameter hub for compile-time and runtime constants (e.g., `fs_global`, `kernel_allocator`). For details, see [Repository Layout and Configuration](/GlenMeehan/CadenzaOS/1.2-repository-layout-and-configuration).

---

**Sources:**

- `README.md`: [1-112](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-112)
- `src/kernel/kernel.zig`: [1-100](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-100)
- `src/kernel/config.zig`: [1-198](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-198)
- `src/kernel/globals.zig`: [1-20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-20)
- `src/kernel/apic.zig`: [1-20](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-20)
- `src/kernel/vitals.zig`: [1-10](https://github.com/GlenMeehan/CadenzaOS/blob/41a58ae9/1-10)