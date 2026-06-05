# Telemetry, Syscall Gateway, and System Policies
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig)

This section provides an overview of the CadenzaOS "Conductor" telemetry system, the unified syscall gateway, and the system policy framework. These components form a feedback loop that allows the kernel to adjust its behavior based on real-time hardware performance and user interaction patterns.

### System Harmony Overview

The relationship between these subsystems is defined by the **Conductor-Composer** pattern. The Conductor monitors system "Tempo" (hardware latency), while the Composer (Shell) adapts its behavior based on the active **System Policy** and telemetry data.

| Subsystem | Primary Role | Key File |
| --- | --- | --- |
| **Telemetry** | Monitors hardware cycles and disk latency via `rdtsc`. | [src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L14-L26) |
| **Conductor** | Evaluates telemetry to transition between system states. | [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L19-L23) |
| **Syscall Gateway** | Provides a controlled interface for tasks to interact with the kernel. | [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L8-L12) |
| **System Policy** | Governs safety rails and shell aggressiveness (ADMIN/DEV/GAMING). | [src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L109-L118) |

---

## 8.1 Conductor and Vitals Telemetry

The telemetry system provides the raw data necessary for CadenzaOS to sense its own performance. The `Vitals` structure tracks monotonic counters, including `disk_cycles` and `last_read_latency`[src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L14-L26) The `update()` function utilizes the `rdtsc` instruction to capture high-resolution CPU cycle counts [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L37-L55)

The **Conductor** acts as the system's "pulse check." It evaluates these vitals against specific thresholds:

- **Optimal**: Normal operation.
- **Discordant**: Triggered at 10M cycles; defers non-essential disk writes [src/kernel/conductor.zig37](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L37-L37)
- **Critical**: Triggered at 50M cycles; forces the system into `ADMIN` policy for safety [src/kernel/conductor.zig38](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L38-L38)[src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L53-L63)

The Conductor also manages the "aging" of user habit data via `decayHabits()`, which reduces Markov chain weights by 10% every 100 ticks to ensure the system adapts to changing user behavior [src/kernel/conductor.zig104-115](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L104-L115)

For details, see [Conductor and Vitals Telemetry](/GlenMeehan/CadenzaOS/8.1-conductor-and-vitals-telemetry).

**Sources:**[src/kernel/vitals.zig1-56](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L1-L56)[src/kernel/conductor.zig1-143](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L1-L143)

---

## 8.2 Syscall Gateway and System Utilities

The `syscall.zig` module provides a centralized entry point for user-space (or task-level) interaction with the kernel. It uses a `SyscallID` enum to dispatch requests [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L8-L12)

### Gateway Architecture

The gateway enforces a "safety fence" on Markov table indices to prevent out-of-bounds access [src/kernel/syscall.zig31-35](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L31-L35)

| Syscall | Purpose | Implementation |
| --- | --- | --- |
| `WRITE_TEXT` | Outputs strings to the VGA buffer. | [src/kernel/syscall.zig16-21](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L16-L21) |
| `GET_TEMPO` | Returns the current `ConductorState`. | [src/kernel/syscall.zig22-25](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L22-L25) |
| `RECORD_HABIT` | Updates Markov weights and checks for anomalies. | [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L26-L61) |

This section also encompasses low-level system utilities found in `system.zig` (shutdown/reboot), `panic.zig` (the "red-screen" handler), and `convert.zig` (string formatting) [src/kernel/syscall.zig1-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L1-L64)

For details, see [Syscall Gateway and System Utilities](/GlenMeehan/CadenzaOS/8.2-syscall-gateway-and-system-utilities).

**Sources:**[src/kernel/syscall.zig1-64](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L1-L64)[src/kernel/config.zig72-98](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L72-L98)

---

## 8.3 System Policies and Entropy Checking

System Policies define the operational constraints of the OS. There are three primary presets defined in `config.zig`: `ADMIN`, `DEV`, and `GAMING`[src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L109-L118) These policies are stored in the CodaFS superblock, allowing the system's "personality" to persist across reboots.

The policy framework interacts with the Conductor's feedback loop. If the Conductor detects a `Critical` hardware state, it directly overwrites the `current_policy` to `ADMIN`[src/kernel/conductor.zig58-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L58-L60) This transition enables stricter safety rails in the shell, such as entropy checking (velocity monitoring) to prevent command injection or accidental rapid-fire execution.

For details, see [System Policies and Entropy Checking](/GlenMeehan/CadenzaOS/8.3-system-policies-and-entropy-checking).

**Sources:**[src/kernel/config.zig105-125](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L105-L125)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L83)

---

## Code Entity Map: Telemetry and Policy Flow

This diagram illustrates how hardware-level telemetry flows through the Conductor to influence high-level System Policies and the Syscall Gateway.

### Telemetry Feedback Loop

[Flowchart Diagram]

**Sources:**[src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L37-L55)[src/kernel/conductor.zig19-25](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L19-L25)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L83)[src/kernel/config.zig109-124](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L109-L124)

### Syscall Dispatch Mapping

[Flowchart Diagram]

**Sources:**[src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L8-L12)[src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L14-L63)[src/kernel/conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L16-L16)