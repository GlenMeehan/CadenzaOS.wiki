# Telemetry, Syscall Gateway, and System Policies
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/panic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/system.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

This section provides an overview of the CadenzaOS "Conductor" telemetry system, the unified syscall gateway, and the system policy framework. These components form a feedback loop that allows the kernel to adjust its behavior based on real-time hardware performance and user interaction patterns.

### System Harmony Overview

The relationship between these subsystems is defined by the **Conductor-Composer** pattern. The Conductor monitors system "Tempo" (hardware latency), while the Composer (Shell) adapts its behavior based on the active **System Policy** and telemetry data.

| Subsystem | Primary Role | Key File |
| --- | --- | --- |
| **Telemetry** | Monitors hardware cycles and disk latency via `rdtsc`. | [src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L26) |
| **Conductor** | Evaluates telemetry to transition between system states. | [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L23) |
| **Syscall Gateway** | Provides a controlled interface for tasks to interact with the kernel. | [src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12) |
| **System Policy** | Governs safety rails and shell aggressiveness (ADMIN/DEV/GAMING). | [src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L109-L118) |

---

## 8.1 Conductor and Vitals Telemetry

The telemetry system provides the raw data necessary for CadenzaOS to sense its own performance. The `Vitals` structure tracks monotonic counters, including `disk_cycles`, `total_cycles`, and `last_read_latency`[src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L26) The `update()` function utilizes the `rdtsc` instruction to capture high-resolution CPU cycle counts and stores them in the `current_vitals` global instance [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L37-L55)

The **Conductor** acts as the system's "pulse check." It evaluates these vitals against specific thresholds defined in cycles:

- **Optimal**: Normal operation; allows the Composer to perform disk-intensive saves [src/kernel/conductor.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L86-L89)
- **Discordant**: Triggered at `DISCORDANCE_THRESHOLD` (10M cycles); defers non-essential disk updates [src/kernel/conductor.zig37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L37-L37)[src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L64-L69)
- **Critical**: Triggered at `CRITICAL_THRESHOLD` (50M cycles); forces the system into `ADMIN` policy for safety [src/kernel/conductor.zig38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L38-L38)[src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L53-L63)

The Conductor also manages the "aging" of user habit data via `decayHabits()`, which reduces Markov chain weights in the `transition_table` by 10% every `DECAY_INTERVAL` (100 ticks) to ensure the system adapts to changing user behavior [src/kernel/conductor.zig31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L31-L31)[src/kernel/conductor.zig104-115](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L104-L115)

For details, see [Conductor and Vitals Telemetry](/GlenMeehan/CadenzaOS/8.1-conductor-and-vitals-telemetry).

**Sources:**[src/kernel/vitals.zig1-56](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L1-L56)[src/kernel/conductor.zig1-143](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L1-L143)

---

## 8.2 Syscall Gateway and System Utilities

The `syscall.zig` module provides a centralized entry point for task-level interaction with the kernel. It uses a `SyscallID` enum to dispatch requests through the `call()` function [src/kernel/syscall.zig8-14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L14)

### Gateway Architecture

The gateway enforces a "safety fence" on Markov table indices, rejecting any `RECORD_HABIT` request where indices are 16 or higher [src/kernel/syscall.zig31-35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L31-L35)

| Syscall | Purpose | Implementation |
| --- | --- | --- |
| `WRITE_TEXT` | Outputs strings to the VGA buffer via `vga.writeString`. | [src/kernel/syscall.zig16-21](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L16-L21) |
| `GET_TEMPO` | Returns the current `ConductorState` (Optimal/Discordant/Critical). | [src/kernel/syscall.zig22-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L22-L25) |
| `RECORD_HABIT` | Updates `transition_table` weights and detects surprises/anomalies. | [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61) |

This section also encompasses low-level system utilities:

- **system.zig**: Power control via ACPI port `0x604` for `shutdown()` and Reset Control Register `0xCF9` for `reboot()`[src/kernel/system.zig12-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L12-L41)
- **panic.zig**: The "red-screen" handler that prints a banner, optional `ret_addr`, and enters a `cli; hlt` loop [src/kernel/panic.zig15-47](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L15-L47)
- **convert.zig**: Freestanding utilities like `toHex` and `u32ToStr` for string formatting.

For details, see [Syscall Gateway and System Utilities](/GlenMeehan/CadenzaOS/8.2-syscall-gateway-and-system-utilities).

**Sources:**[src/kernel/syscall.zig1-64](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L1-L64)[src/kernel/system.zig1-42](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/system.zig#L1-L42)[src/kernel/panic.zig1-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/panic.zig#L1-L48)

---

## 8.3 System Policies and Entropy Checking

System Policies define the operational constraints of the OS. There are three primary presets defined in `config.zig`: `ADMIN`, `DEV`, and `GAMING`[src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L109-L118) These policies are intended to be stored in the CodaFS superblock, allowing the system's "personality" to persist across reboots.

The policy framework interacts with the Conductor's feedback loop via `policy_ptr`[src/kernel/conductor.zig41-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L41-L46) If the Conductor detects a `Critical` hardware state in `evaluateTempo()`, it directly overwrites the pointed-to policy to `ADMIN`[src/kernel/conductor.zig58-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L58-L60)

This transition enables stricter safety rails in the shell, such as:

- **Entropy Checking**: Monitoring command velocity (checkEntropy) to prevent rapid-fire execution.
- **Anomalous Command Detection**: Using the `is_anomaly` flag from the `RECORD_HABIT` syscall to trigger the Critic confirmation prompt [src/kernel/syscall.zig52-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L52-L60)

For details, see [System Policies and Entropy Checking](/GlenMeehan/CadenzaOS/8.3-system-policies-and-entropy-checking).

**Sources:**[src/kernel/conductor.zig41-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L41-L63)[src/kernel/syscall.zig52-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L52-L60)

---

## Code Entity Map: Telemetry and Policy Flow

This diagram illustrates how hardware-level telemetry flows through the Conductor to influence high-level System Policies and the Syscall Gateway.

### Telemetry Feedback Loop

```mermaid
flowchart TD
    subgraph Policy_Framework
        PolicyPtr["policy_ptr_SystemPolicy"]
    end
    subgraph Logic_Engine_conductor_zig
        Eval["evaluateTempo()"]
        State["ConductorState_Optimal_Discordant_Critical"]
        Decay["decayHabits()"]
    end
    subgraph Kernel_Telemetry_vitals_zig
        Vitals["Vitals_Struct"]
        Update["update()"]
    end
    subgraph Hardware_Space
        RDTSC["rdtsc_instruction"]
    end
    RDTSC --> Update
    Update --> Vitals
    Vitals --> Eval
    Eval --> State
    State --> PolicyPtr
    PolicyPtr --> Eval
```

**Sources:**[src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L37-L55)[src/kernel/conductor.zig19-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L25)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)

### Syscall Dispatch Mapping

```mermaid
flowchart LR
    subgraph Kernel_Subsystems
        VGA["vga.writeString"]
        Cond["conductor.current_state"]
        Markov["conductor.transition_table"]
    end
    subgraph Syscall_Gateway_syscall_zig
        ID["SyscallID_Enum"]
        Dispatch["switch(id)"]
    end
    subgraph User_Task_Space
        Call["syscall.call(id, arg1, arg2)"]
    end
    Call --> ID
    ID --> Dispatch
    Dispatch --> VGA
    Dispatch --> Cond
    Dispatch --> Markov
```

**Sources:**[src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12)[src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L14-L63)[src/kernel/conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L16-L16)