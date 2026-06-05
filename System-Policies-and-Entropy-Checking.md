# System Policies and Entropy Checking
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig)

System Policies and Entropy Checking constitute the safety and governance framework of CadenzaOS. This subsystem regulates shell behavior, command execution, and filesystem safety based on a combination of user-defined settings (`SystemPolicy`), real-time hardware telemetry (via the `Conductor`), and user input velocity monitoring (`checkEntropy`).

## System Policy Definitions

The system operates under one of three predefined policies that determine the level of safety rails and confirmation prompts. These policies are defined in `config.zig`[src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L109-L118) and are persisted in the CodaFs superblock [src/kernel/fs/coda_file.zig57-68](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/fs/coda_file.zig#L57-L68)

| Policy | Description | Behavioral Impact |
| --- | --- | --- |
| `ADMIN` | Stability and validation focused. | High entropy thresholds, mandatory confirmation for critical commands (shutdown, delete). |
| `DEV` | High speed, minimal prompts. | Reduced confirmation requirements, lower entropy limits. |
| `GAMING` | Performance-focused. | Minimal safety rails, maximum resource throughput for tasks. |

The active policy is stored in a global variable `current_policy`[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L124-L124)

### Data Flow: Policy Persistence and Retrieval

The following diagram illustrates how the system policy is loaded from the physical disk into the kernel's runtime configuration.

**Policy Loading Sequence**

```mermaid
sequenceDiagram
    participant Disk as "ATA_Disk"
    participant SB as "CodaFs_Superblock"
    participant Kernel as "config.zig::current_policy"
    participant Cond as "conductor.zig"
    Disk->>SB: Read Sector SB_LBA (2048)
    SB->>Kernel: Extract u8 SystemPolicy
    Kernel->>Cond: init(&current_policy)
    Note over Cond: Stores pointer to live policy
```

Sources: [src/kernel/config.zig33](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L33-L33)[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L124-L124)[src/kernel/conductor.zig44-46](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L44-L46)

## Entropy and Velocity Monitoring

CadenzaOS monitors the "entropy" of user input to prevent automated scripts or rapid-fire accidental commands from damaging the system. This is implemented via `checkEntropy()` within the shell execution pipeline [src/kernel/shell.zig209-222](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L209-L222)

### checkEntropy() Implementation

The function compares the current system tick (from the PIT) against the timestamp of the previous command. If the delta is less than 25 ticks (approximately 250ms at 100Hz), the command is flagged as "too fast" [src/kernel/shell.zig214-216](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L214-L216)

- **Logic:**`delta = current_tick - last_command_tick`[src/kernel/shell.zig212](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L212-L212)
- **Threshold:**`25 ticks`[src/kernel/shell.zig214](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L214-L214)
- **Result:** If the threshold is breached, the shell may force a confirmation prompt or reject the command depending on the `SystemPolicy`.

Sources: [src/kernel/shell.zig53-54](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L53-L54)[src/kernel/shell.zig209-222](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L209-L222)

## Policy Escalation and The Conductor

The `Conductor` acts as a real-time monitor that can override the user's selected policy if system health degrades. This is primarily driven by disk latency telemetry [src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L83)

### Conductor States

The system transitions between three states based on `last_read_latency` measured in CPU cycles [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L19-L23):

1. **Optimal:** Latency < 10,000,000 cycles. Full features enabled.
2. **Discordant:** Latency > 10,000,000 cycles. Optional disk writes (like habit saving) are deferred [src/kernel/conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L64-L69)
3. **Critical:** Latency > 50,000,000 cycles. **Forced Policy Escalation** occurs [src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L53-L63)

### Automated Escalation

When the `Critical` threshold is hit, the `evaluateTempo()` function in `conductor.zig` directly modifies the `current_policy` via the `policy_ptr`[src/kernel/conductor.zig58-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L58-L60) It forces the system into `.ADMIN` mode to ensure maximum safety rails during hardware instability.

**Telemetry to Policy Escalation Path**

[Flowchart Diagram]

Sources: [src/kernel/vitals.zig37-55](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L37-L55)[src/kernel/conductor.zig50-63](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L63)[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/config.zig#L124-L124)

## Shell Integration and Command Confirmation

The shell uses the policy and entropy state to determine if a command requires a manual `confirm()` via the UI prompt [src/kernel/shell.zig250-258](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L250-L258)

### Critical Command Protection

Commands such as `SHUTDOWN`, `REBOOT`, and `DEL` check the `current_policy`. Under `.ADMIN` policy, these commands trigger a blocking UI prompt [src/kernel/ui/prompt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig) before execution.

### Habit-Based Anomaly Detection

The shell also interfaces with the `SyscallID.RECORD_HABIT` gateway [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L26-L61) If a command sequence is statistically unlikely (low score in the Markov `transition_table` compared to the top score), an `is_anomaly` flag is returned [src/kernel/syscall.zig52-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L52-L60) Under strict policies, anomalies trigger additional verification.

| Logic Entity | File Reference | Role |
| --- | --- | --- |
| `checkEntropy` | `shell.zig` | Measures temporal velocity of commands. |
| `evaluateTempo` | `conductor.zig` | Transitions system state based on disk cycles. |
| `RECORD_HABIT` | `syscall.zig` | Updates Markov weights and detects behavioral anomalies. |
| `confirm` | `ui/prompt.zig` | Blocks execution for manual user approval. |

Sources: [src/kernel/shell.zig235-260](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L235-L260)[src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L26-L61)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L50-L83)