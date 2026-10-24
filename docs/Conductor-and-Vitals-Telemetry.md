# Conductor and Vitals Telemetry
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

The Conductor and Vitals subsystems provide the telemetry-driven heartbeat of CadenzaOS. By monitoring hardware performance metrics—specifically disk latency—the Conductor manages the system's state machine, transitioning between Optimal, Discordant, and Critical states to ensure system stability and policy enforcement.

## Vitals Monitoring

The `Vitals` struct acts as a centralized repository for lightweight runtime metrics [src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L26) These metrics are updated by hardware drivers and the Conductor to provide a real-time snapshot of system performance without the overhead of heavy synchronization [src/kernel/vitals.zig3-6](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L3-L6)

### The Vitals Struct

| Field | Type | Description |
| --- | --- | --- |
| `disk_cycles` | `u64` | Total disk I/O cycles since boot [src/kernel/vitals.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L16-L16) |
| `boot_timestamp` | `u64` | Timestamp captured during early boot [src/kernel/vitals.zig19](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L19-L19) |
| `last_read_latency` | `u64` | Latency of the most recent disk read in CPU cycles [src/kernel/vitals.zig22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L22-L22) |
| `total_cycles` | `u64` | Global CPU cycle count [src/kernel/vitals.zig25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L25-L25) |

### Telemetry Updates

The global `current_vitals` instance is updated via the `update()` function [src/kernel/vitals.zig30-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L30-L37) This function uses the `rdtsc` instruction via inline assembly to capture high-resolution CPU cycles and stores them in `total_cycles`[src/kernel/vitals.zig42-48](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L42-L48)

**Sources:**[src/kernel/vitals.zig14-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L55)

## The Conductor

The Conductor is the system's health arbiter. It analyzes telemetry data from `vitals.zig` and manages the `ConductorState` state machine [src/kernel/conductor.zig18-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L18-L23)

### Conductor State Machine

The system transitions through three states based on `last_read_latency` thresholds:

1. **Optimal**: Low latency; all features (including disk-intensive AI/Markov updates) are enabled [src/kernel/conductor.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L20-L20)
2. **Discordant**: Latency exceeds `DISCORDANCE_THRESHOLD` (10M cycles). The system defers non-essential disk updates (e.g., Markov brain sync) [src/kernel/conductor.zig21-37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L21-L37)
3. **Critical**: Latency exceeds `CRITICAL_THRESHOLD` (50M cycles). The system forces a transition to `ADMIN` policy to restrict user actions [src/kernel/conductor.zig22-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L22-L38)

### Logic Flow: Tempo Evaluation

The `evaluateTempo()` function is the core logic loop of the Conductor [src/kernel/conductor.zig50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L50) It compares the latest latency telemetry against hardcoded thresholds and triggers state transitions and side effects, such as policy escalation via `policy_ptr`[src/kernel/conductor.zig53-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L53-L83)

### System State Transitions

The following diagram illustrates how the Conductor bridges hardware telemetry to system-wide behavioral states.

**Conductor State Transition Logic**

```

```

**Sources:**[src/kernel/conductor.zig19-100](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L100)[src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L37-L55)

## Markov Habit Decay

The Conductor is also responsible for "aging" the system's behavioral model (The Composer). When the system is in the `Optimal` state, it increments a `decay_timer`[src/kernel/conductor.zig71-77](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L71-L77) Every `DECAY_INTERVAL` (100 ticks), the `decayHabits()` function is called [src/kernel/conductor.zig78-81](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L78-L81)

`decayHabits()` iterates through the `transition_table`[src/kernel/conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L16-L16) and reduces all probability weights by approximately 10% using fixed-point math: `(Value * 9) / 10`[src/kernel/conductor.zig104-115](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L104-L115) This ensures that the system's predictive engine prioritizes recent user behavior over historical patterns.

**Sources:**[src/kernel/conductor.zig16-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L16-L32)[src/kernel/conductor.zig104-115](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L104-L115)

## Syscall Integration

The Conductor's state and habit recording are exposed to the shell and user tasks via the syscall gateway in `syscall.zig`[src/kernel/syscall.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L1-L12)

### Key Syscalls

- **GET_TEMPO**: Returns the current `ConductorState` integer value (Optimal=0, Discordant=1, Critical=2) [src/kernel/syscall.zig22-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L22-L25)
- **RECORD_HABIT**: Updates the `transition_table` with a command sequence. It checks for anomalies by comparing the current sequence score against the `top_score` in the row (Surprise detection) [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61) If `surprise > 100` and the `current_score < 40`, it flags an anomaly [src/kernel/syscall.zig52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L52-L52)

### Data Flow: Telemetry to Syscall

This diagram maps the interaction between the `SyscallID` and the underlying `conductor.zig` functions.

**Syscall Telemetry Mapping**

```mermaid
sequenceDiagram
    participant Shell as "Shell (shell.zig)"
    participant Gateway as "syscall.call()"
    participant Cond as "conductor.zig"
    participant Vit as "vitals.zig"
    Note over Shell,Vit: Habit Recording Flow
    Shell->>Gateway: call(.RECORD_HABIT, prev, curr)
    Gateway->>Cond: getScore(prev, curr)
    Gateway->>Cond: getTopScoreInRow(prev)
    Cond-->>Gateway: scores
    Gateway->>Cond: transition_table[p][c] += 10
    Gateway-->>Shell: is_anomaly (bool)
    Note over Shell,Vit: Health Check Flow
    Shell->>Gateway: call(.GET_TEMPO)
    Gateway->>Cond: current_state
    Cond-->>Shell: ConductorState enum
```

**Sources:**[src/kernel/syscall.zig8-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L63)[src/kernel/conductor.zig119-143](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L119-L143)

## Summary Table: Conductor Thresholds

| Threshold Constant | Value | Effect |
| --- | --- | --- |
| `DISCORDANCE_THRESHOLD` | 10,000,000 cycles | Sets state to `Discordant`; `canSave()` returns false [src/kernel/conductor.zig37-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L37-L69) |
| `CRITICAL_THRESHOLD` | 50,000,000 cycles | Sets state to `Critical`; forces `.ADMIN` policy [src/kernel/conductor.zig38-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L38-L63) |
| `DECAY_INTERVAL` | 100 ticks | Frequency of habit weight reduction [src/kernel/conductor.zig31](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L31-L31) |

**Sources:**[src/kernel/conductor.zig31-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L31-L38)