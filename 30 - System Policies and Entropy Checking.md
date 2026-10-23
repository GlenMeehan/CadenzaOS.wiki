# System Policies and Entropy Checking
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

System Policies and Entropy Checking constitute the safety and governance framework of CadenzaOS. This subsystem regulates shell behavior, command execution, and filesystem safety based on a combination of user-defined settings (`SystemPolicy`), real-time hardware telemetry (via the `Conductor`), and user input velocity monitoring (`checkEntropy`).

## System Policy Definitions

The system operates under one of three predefined policies that determine the level of safety rails and confirmation prompts. These policies are defined as an `enum(u8)` in `config.zig`[src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L109-L118) and are persisted in the CodaFs superblock [src/kernel/fs/coda_file.zig57-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L57-L68)

| Policy | Description | Behavioral Impact |
| --- | --- | --- |
| `ADMIN` | Stability and validation focused. | High entropy thresholds, mandatory confirmation for critical commands (shutdown, delete). |
| `DEV` | High speed, minimal prompts. | Reduced confirmation requirements, lower entropy limits. |
| `GAMING` | Performance-focused. | Minimal safety rails, maximum resource throughput for tasks. |

The active policy is stored in a global variable `current_policy`[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L124-L124)

### Data Flow: Policy Persistence and Retrieval

The following diagram illustrates how the system policy is loaded from the physical disk into the kernel's runtime configuration and linked to the Conductor for real-time monitoring.

**Policy Loading and Linkage Sequence**

```mermaid
sequenceDiagram
    participant Disk as "ATA_Disk"
    participant SB as "coda_file.zig::Superblock"
    participant Kernel as "config.zig::current_policy"
    participant Cond as "conductor.zig::policy_ptr"
    Disk->>SB: Read Sector SB_LBA (2048)
    Note over SB: Policy stored at offset 8 (u8)
    SB->>Kernel: Extract SystemPolicy value
    Kernel->>Cond: conductor.init(&current_policy)
    Note over Cond: Stores pointer to allow escalation
```

Sources: [src/kernel/config.zig33](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L33-L33)[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L124-L124)[src/kernel/conductor.zig40-46](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L40-L46)[src/kernel/fs/coda_file.zig57-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_file.zig#L57-L68)

## Entropy and Velocity Monitoring

CadenzaOS monitors the "entropy" of user input to prevent automated scripts or rapid-fire accidental commands from damaging the system. This is implemented via `checkEntropy()` within the shell execution pipeline [src/kernel/shell.zig209-222](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L209-L222)

### checkEntropy() Implementation

The function compares the current system tick (from the PIT) against the timestamp of the previous command. If the delta is less than 25 ticks (approximately 250ms at 100Hz), the command is flagged as "too fast" [src/kernel/shell.zig214-216](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L214-L216)

- **Logic:**`delta = current_tick - last_command_tick`[src/kernel/shell.zig212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L212-L212)
- **Threshold:**`25 ticks`[src/kernel/shell.zig214](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L214-L214)
- **Global State:** Uses `last_command_tick` and `current_command_tick`[src/kernel/shell.zig53-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L53-L54)
- **Result:** If the threshold is breached, the shell may force a confirmation prompt or reject the command depending on the `SystemPolicy`.

Sources: [src/kernel/shell.zig53-54](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L53-L54)[src/kernel/shell.zig209-222](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L209-L222)[src/kernel/config.zig160-165](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L160-L165)

## Policy Escalation and The Conductor

The `Conductor` acts as a real-time monitor that can override the user's selected policy if system health degrades. This is primarily driven by disk latency telemetry [src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)

### Conductor States

The system transitions between three states defined in the `ConductorState` enum based on `last_read_latency` measured in CPU cycles [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L23):

1. **Optimal:** Latency < 10,000,000 cycles. Full features enabled.
2. **Discordant:** Latency > 10,000,000 cycles (`DISCORDANCE_THRESHOLD`). Optional disk writes (like habit saving) are deferred via `canSave()`[src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L64-L69)[src/kernel/conductor.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L86-L89)
3. **Critical:** Latency > 50,000,000 cycles (`CRITICAL_THRESHOLD`). **Forced Policy Escalation** occurs [src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L53-L63)

### Automated Escalation

When the `Critical` threshold is hit, the `evaluateTempo()` function in `conductor.zig` directly modifies the `current_policy` via the `policy_ptr`[src/kernel/conductor.zig58-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L58-L60) It forces the system into `.ADMIN` mode to ensure maximum safety rails during hardware instability.

**Telemetry to Policy Escalation Path**

```mermaid
flowchart TD
    subgraph subGraph2 ["Policy Space"]
        P["config.zig::current_policy"]
    end
    subgraph subGraph1 ["Logic Space"]
        E["conductor.zig::evaluateTempo()"]
        S["conductor.zig::current_state"]
        D["conductor.zig::decayHabits()"]
    end
    subgraph subGraph0 ["Telemetry Space"]
        V["vitals.zig::current_vitals"]
        RD["rdtsc (Hardware)"]
    end
    RD --> V
    V --> E
    E --> S
    S --> P
    E --> D
```

Sources: [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L37-L55)[src/kernel/conductor.zig50-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L63)[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L124-L124)[src/kernel/conductor.zig37-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L37-L38)

## Shell Integration and Command Confirmation

The shell uses the policy and entropy state to determine if a command requires a manual `confirm()` via the UI prompt [src/kernel/shell.zig250-258](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L250-L258)

### Critical Command Protection

Commands such as `SHUTDOWN`, `REBOOT`, and `DEL` check the `current_policy`. Under `.ADMIN` policy, these commands trigger a blocking UI prompt [src/kernel/ui/prompt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig) before execution.

### Habit-Based Anomaly Detection

The shell also interfaces with the `SyscallID.RECORD_HABIT` gateway [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61) This system updates a Markov `transition_table`[src/kernel/conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L16-L16) and detects behavioral anomalies.

- **Surprise Calculation:** If a command sequence is statistically unlikely (low score in the table compared to the `getTopScoreInRow`), an `is_anomaly` flag is generated [src/kernel/syscall.zig44-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L44-L52)
- **Threshold:** A surprise value > 100 with a current score < 40 triggers an anomaly [src/kernel/syscall.zig52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L52-L52)
- **Learning:** Weights are incremented by 10 for every valid sequence, capped at 65525 [src/kernel/syscall.zig56-58](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L56-L58)

| Logic Entity | File Reference | Role |
| --- | --- | --- |
| `checkEntropy` | `shell.zig` | Measures temporal velocity of commands. |
| `evaluateTempo` | `conductor.zig` | Transitions system state based on disk cycles. |
| `RECORD_HABIT` | `syscall.zig` | Updates Markov weights and detects behavioral anomalies. |
| `confirm` | `ui/prompt.zig` | Blocks execution for manual user approval. |

Sources: [src/kernel/shell.zig235-260](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L235-L260)[src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L26-L61)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)[src/kernel/conductor.zig130-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L130-L142)