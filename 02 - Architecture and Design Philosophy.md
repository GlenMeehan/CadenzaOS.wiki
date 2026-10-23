# Architecture and Design Philosophy
Relevant source files
- [04 - README.md](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig)
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig)

CadenzaOS is built upon a reactive, educational architecture that prioritizes human-centric feedback loops over traditional silent kernel operations [04 - README.md1-2](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L1-L2) The system design centers on the **Conductor-Composer** pattern, where the kernel (The Conductor) monitors hardware performance and user behavior to adjust the operating environment (The Composer) in real-time.

## The Conductor-Composer Pattern

The system architecture is bifurcated into two primary conceptual spaces: the monitoring kernel and the predictive user interface.

### 1. The Conductor (Kernel Orchestration)

The Conductor is the system's autonomic nervous system. It utilizes high-fidelity telemetry to manage system state and enforce safety policies.

- **Time Standardization**: Uses a fixed 100Hz Programmable Interval Timer (PIT) to provide a universal 10ms "tick" for monitoring command velocity and uptime [04 - README.md12-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L12-L13)[config.zig160-166](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/config.zig#L160-L166)
- **State Management**: Evaluates system "tempo" by measuring I/O latency using the `rdtsc` instruction [vitals.zig42-45](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/vitals.zig#L42-L45)
- **Policy Enforcement**: Dynamically adjusts `SystemPolicy` (Admin, Dev, Gaming) based on hardware stress or user entropy [config.zig105-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/config.zig#L105-L118)[conductor.zig58-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L58-L60)

### 2. The Composer (Predictive Shell)

The Composer is the human-facing interface, implemented as a kernel-level shell that learns from the user.

- **Markov Chain Engine**: A transition-based heuristic engine that tracks command sequences to provide ghost-text predictions [04 - README.md31-34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L31-L34)
- **Habit Learning**: Increments transition weights via the `RECORD_HABIT` syscall, allowing the shell to adapt to specific workflows [syscall.zig26-30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/syscall.zig#L26-L30)

### Diagram: Conductor-Composer Interaction

This diagram bridges the Natural Language concepts to the Code Entity Space.

```mermaid
flowchart TD
    subgraph subGraph1 ["User Space (The Composer)"]
        SH["shell.zig"]
        SY["syscall.zig"]
        M["transition_table (u16#91;32#93;#91;32#93;)"]
    end
    subgraph subGraph0 ["Kernel Space (The Conductor)"]
        V["vitals.zig"]
        T["current_vitals (Vitals)"]
        C["conductor.zig"]
        S["current_state (ConductorState)"]
        P["config.zig"]
    end
    V --> T
    C --> S
    T --> C
    P --> C
    SH --> SY
    SY --> M
    S --> M
    M --> SH
    C --> P
```

**Sources:**[src/kernel/conductor.zig19-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L25)[src/kernel/vitals.zig30-33](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L30-L33)[src/kernel/syscall.zig8-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L8-L12)[src/kernel/config.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L124-L124)

---

## Human-Centric Telemetry

CadenzaOS treats telemetry as a primary citizen rather than a debugging afterthought. The `Vitals` subsystem tracks performance metrics that directly influence kernel behavior.

| Metric | Code Entity | Purpose |
| --- | --- | --- |
| **Disk Cycles** | `vitals.current_vitals.disk_cycles` | Total I/O operations since boot [vitals.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/vitals.zig#L16-L16) |
| **Read Latency** | `vitals.current_vitals.last_read_latency` | Determines system "Discordance" [vitals.zig22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/vitals.zig#L22-L22) |
| **System Tempo** | `conductor.evaluateTempo()` | Logic for state transitions [conductor.zig50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L50-L50) |
| **Habit Weight** | `conductor.transition_table` | Markov chain weights for predictions [conductor.zig16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L16-L16) |

**Sources:**[src/kernel/vitals.zig14-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vitals.zig#L14-L26)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)

---

## System State Machine

The kernel operates in one of three states defined in `conductor.zig`. These states dictate the aggressiveness of I/O operations and the level of safety validation required for shell commands.

### ConductorState Transitions

The system monitors `last_read_latency` against two primary thresholds:

1. **Optimal**: Latency < 10,000,000 cycles. Full features enabled; Markov "brain" can sync to disk [conductor.zig37](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L37-L37)
2. **Discordant**: Latency > 10,000,000 cycles. Optional disk writes (like habit saving) are deferred to prioritize core I/O [conductor.zig64-69](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L64-L69)
3. **Critical**: Latency > 50,000,000 cycles. The kernel forces the `ADMIN` policy, locking down dangerous commands and alerting the user via VGA [conductor.zig53-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L53-L63)

### Diagram: State Transition Logic

```mermaid
stateDiagram-v2
    state "#quot;conductor.canSave() == true#quot; #quot;decayHabits() active#quot;" as Optimal----note
    state "#quot;policy_ptr.* = .ADMIN#quot; #quot;vga.writeString('!! CRITICAL !!')#quot;" as Critical----note
```

**Sources:**[src/kernel/conductor.zig19-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L19-L25)[src/kernel/conductor.zig37-38](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L37-L38)[src/kernel/conductor.zig50-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L50-L83)

---

## Major Subsystem Interactions

The kernel is structured to ensure that high-level shell operations are mediated by a secure `Syscall Gateway`.

### Data Flow: Command Execution

When a user types a command in the shell:

1. **Entropy Check**: The shell monitors the speed of input. If "mashing" is detected (high entropy), a cooling period is enforced [04 - README.md17](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L17-L17)
2. **Anomaly Detection**: The `RECORD_HABIT` syscall calculates "Surprise" (Top Score - Current Score). If the sequence is highly unusual (surprise > 100), it flags an anomaly [syscall.zig44-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/syscall.zig#L44-L60)
3. **Policy Validation**: The command is checked against `current_policy`. If in `ADMIN` mode, destructive commands (e.g., `DEL`) require explicit confirmation [config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/config.zig#L109-L118)
4. **Hardware Dispatch**: Validated commands interact with `ata.zig` or `coda_fs.zig` via the block device abstraction [04 - README.md26-29](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L26-L29)

### Subsystem Mapping

| Subsystem | Primary Files | Responsibility |
| --- | --- | --- |
| **The Brain** | `conductor.zig`, `vitals.zig` | Telemetry, state management, and habit decay [conductor.zig104-115](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/conductor.zig#L104-L115) |
| **The Gateway** | `syscall.zig` | Secure interface between shell and kernel services [syscall.zig14](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/syscall.zig#L14-L14) |
| **The Storage** | `coda_fs.zig`, `ata.zig` | Extent-based filesystem with write-through integrity [04 - README.md19-24](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L19-L24) |
| **The Interface** | `shell.zig`, `terminal.zig` | Predictive input, ghost-text, and VGA rendering [04 - README.md31-35](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/04 - README.md?plain=1#L31-L35) |

**Sources:**[src/kernel/syscall.zig14-63](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/syscall.zig#L14-L63)[src/kernel/config.zig105-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L105-L118)[src/kernel/conductor.zig1-16](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L1-L16)