# System Policies and Security
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig)
- [src/kernel/security.zig](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/security.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/vitals.zig)

CadenzaOS implements a multi-layered security and operational governance model. System behavior is governed by **System Policies**, which define the balance between performance, user convenience, and safety. These policies are not static; they are dynamically influenced by the **Conductor**, a subsystem that monitors hardware telemetry and escalates security stances during periods of system instability or high I/O latency.

## Policy Modes: ADMIN, DEV, and GAMING

The kernel defines three primary operational modes via the `SystemPolicy` enum in [src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L109-L118) These modes dictate how the shell and scheduler handle command velocity, anomaly detection, and safety prompts.

| Policy | Focus | Key Behaviors |
| --- | --- | --- |
| `ADMIN` | Stability | 5-second velocity lock, anomaly confirmation prompts, and "Fast Admin Boost" for vitals. |
| `DEV` | Development | Velocity warnings (non-blocking), relaxed restrictions, and standard logging. |
| `GAMING` | Performance | Velocity limits ignored, performance-first scheduling, and minimal safety rails. |

The active policy is stored in the `current_policy` global [src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L124-L124) and is persisted in the CodaFS Superblock. Users can view or modify the active policy using the `POLICY` command identifier [src/kernel/config.zig87](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L87-L87)

For details, see [Policy Modes: ADMIN, DEV, and GAMING](/GlenMeehan/CadenzaOS/9.1-policy-modes:-admin-dev-and-gaming).

### Sources:

- [src/kernel/config.zig87-124](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L87-L124)

---

## Dynamic Policy Escalation (The Conductor)

The **Conductor** monitors system "vitals" (telemetry) to ensure the OS remains responsive. It captures hardware performance metrics, such as disk I/O latency, and transitions the system between states [src/kernel/conductor.zig19-23](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L19-L23)

### Conductor State Transitions

```mermaid
flowchart LR
    S1["ConductorState.Critical"]
    S2["ConductorState.Discordant"]
    S3["ConductorState.Optimal"]
    R["Restricted Shell Behavior"]
    subgraph Code_Entity_Space
        V["vitals.current_vitals"]
        C["conductor.evaluateTempo()"]
        P["config.current_policy"]
        T["conductor.transition_table"]
    end
    V --> C
    C --> S1
    C --> S2
    C --> S3
    S1 --> P
    S3 --> T
    P --> R
```

If disk latency exceeds the `CRITICAL_THRESHOLD` of 50,000,000 cycles [src/kernel/conductor.zig38](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L38-L38) the Conductor automatically escalates the `SystemPolicy` to `ADMIN` via the `policy_ptr` to protect system integrity [src/kernel/conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L53-L63) Conversely, when the system is `Optimal`, it performs `decayHabits()` to slowly age out old Markov data by reducing weights by 10% [src/kernel/conductor.zig76-81](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L76-L81)

### Sources:

- [src/kernel/conductor.zig19-83](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L19-L83)
- [src/kernel/vitals.zig30-33](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/vitals.zig#L30-L33)

---

## Shell Enforcement and Anomaly Detection

The shell enforces security based on the active policy and Markov-based habit tracking. Before executing a command, the shell (The Composer) checks for "velocity" and "surprises" (deviations from learned user behavior).

- **Velocity Limits**: The shell tracks time between commands. Under `ADMIN` policy, if commands are issued too rapidly, a 5-second lock is enforced.
- **Anomaly Detection**: The `RECORD_HABIT` syscall [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/syscall.zig#L26-L61) calculates "surprise" by comparing the `top_score` in the Markov `transition_table` against the `current_score` for a command sequence [src/kernel/syscall.zig41-52](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/syscall.zig#L41-L52) An anomaly is flagged if `surprise > 100` and `current_score < 40`[src/kernel/syscall.zig52](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/syscall.zig#L52-L52)

### Logic Flow: Command Execution Security

```mermaid
sequenceDiagram
    participant S as "shell.zig"
    participant SY as "syscall.zig"
    participant C as "conductor.zig"
    S->>SY: RECORD_HABIT(prev, curr)
    SY->>C: getScore(prev, curr)
    C-->>SY: current_score
    SY->>C: getTopScoreInRow(prev)
    C-->>SY: top_score
    Note over SY: surprise = top_score - current_score
    SY-->>S: is_anomaly (bool)
    Note over S: Trigger confirmation prompt
    Note over S: Update transition_table (+10)
```

### Sources:

- [src/kernel/syscall.zig26-61](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/syscall.zig#L26-L61)
- [src/kernel/conductor.zig119-143](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L119-L143)
- [src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L109-L118)

---

## Traffic Inspection and Malicious Patterns

Beyond behavioral analysis, the system includes a `security.zig` module for inspecting data buffers (e.g., shell input or disk traffic) for known malicious signatures.

The `inspectTraffic` function [src/kernel/security.zig9-14](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/security.zig#L9-L14) performs a scan against `MaliciousPatterns`, such as NOP sleds (`\x90\x90\x90`) or directory traversal attempts (`../../`) [src/kernel/security.zig4-7](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/security.zig#L4-L7) If a pattern is found, the operation returns `false` to indicate the traffic should be blocked.

### Sources:

- [src/kernel/security.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/security.zig#L1-L15)

---

## Power Management: Shutdown and Reboot

The system provides secure mechanisms for terminating operations. The `system.zig` module implements hardware-specific power-off and reset routines.

- **Shutdown**: Attempts an ACPI power-off via QEMU/Bochs ports (0x604).
- **Reboot**: Triggers a system reset using the Reset Control Register (0xCF9) or the 8042 Keyboard Controller.

The shell handles these via `SHUTDOWN` and `REBOOT` command identifiers [src/kernel/config.zig89-90](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L89-L90) Before shutdown, the system checks `canSave()`[src/kernel/conductor.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L86-L89) to ensure the Conductor deems the system stable enough for final disk synchronization.

For details, see [Power Management: Shutdown and Reboot](/GlenMeehan/CadenzaOS/9.2-power-management:-shutdown-and-reboot).

### Sources:

- [src/kernel/config.zig89-90](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/config.zig#L89-L90)
- [src/kernel/conductor.zig86-89](https://github.com/GlenMeehan/CadenzaOS/blob/707a5e3e/src/kernel/conductor.zig#L86-L89)