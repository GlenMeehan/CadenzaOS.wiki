# Behavioural Intelligence: Conductor and Composer
Relevant source files
- [README.md](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1)
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/syscall.zig)
- [src/kernel/system.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/system.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/vitals.zig)

CadenzaOS treats behavioural intelligence as a first-class kernel concern rather than an application-layer add-on [README.md7-9](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L7-L9) The operating system observes, models, and acts on user and program behaviour in real time—adapting security policies, tracking system rhythm, and flagging statistical anomalies before damage occurs [README.md7-24](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L7-L24)

This page provides a high-level overview of the adaptive subsystems. For granular technical details, refer to the respective child pages:

- [Conductor: Tempo and System Health](/GlenMeehan/CadenzaOS/7.1-conductor:-tempo-and-system-health)
- [Composer: Command Prediction and Anomaly Detection](/GlenMeehan/CadenzaOS/7.2-composer:-command-prediction-and-anomaly-detection)
- [System Policies and Security](/GlenMeehan/CadenzaOS/7.3-system-policies-and-security)

---

## 7.1. Conductor: Tempo and System Health

The Conductor is a kernel-level state machine defined in `src/kernel/conductor.zig` that manages the temporal rhythm and operational health of CadenzaOS [src/kernel/conductor.zig9-13](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L9-L13) By polling low-level telemetry via `vitals.update()` in `src/kernel/vitals.zig`, the Conductor continuously assesses disk latency and CPU load against fixed thresholds (`DISCORDANCE_THRESHOLD` and `CRITICAL_THRESHOLD`) [src/kernel/vitals.zig51-63](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/vitals.zig#L51-L63)[src/kernel/conductor.zig41-130](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L41-L130)

The engine operates across three distinct states (`ConductorState`) [src/kernel/conductor.zig27-31](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L27-L31):

- **`Optimal`**: Normal operating conditions; all background tasks, habit learning, and persistence operations execute freely [src/kernel/conductor.zig27-117](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L27-L117)
- **`Discordant`**: Elevated I/O latency is detected; non-essential work and brain sync persistence operations are deferred [src/kernel/conductor.zig29-89](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L29-L89)
- **`Critical`**: Severe latency or anomalous stress is observed; the system escalates defensive measures, automatically forcing the system into strict administrative policy modes [src/kernel/conductor.zig30-79](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L30-L79)

Title: Conductor Telemetry and State Flow

```

```

Sources: [src/kernel/conductor.zig27-130](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L27-L130)[src/kernel/vitals.zig51-63](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/vitals.zig#L51-L63)[README.md23](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L23-L23)

For detailed implementation of latency calculations, state transition tiers, and periodic `tick()` hooks, see [Conductor: Tempo and System Health](/GlenMeehan/CadenzaOS/7.1-conductor:-tempo-and-system-health).

Sources: [src/kernel/conductor.zig9-13](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L9-L13)[src/kernel/conductor.zig27-46](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L27-L46)[src/kernel/conductor.zig65-130](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L65-L130)[src/kernel/vitals.zig51-63](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/vitals.zig#L51-L63)

---

## 7.2. Composer: Command Prediction and Anomaly Detection

Working in tandem with the Conductor, the Composer models user command sequences using a Markov transition table (`transition_table`) hosted in `src/kernel/conductor.zig`[src/kernel/conductor.zig15-24](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L15-L24) This subsystem tracks transitional probabilities between distinct command IDs (`conf.CommandID`) [src/kernel/conductor.zig20-164](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L20-L164) Command transitions are recorded and evaluated at the syscall boundary via `SyscallID.RECORD_HABIT` in `src/kernel/syscall.zig`[src/kernel/syscall.zig19-125](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/syscall.zig#L19-L125)

The Composer provides two primary user-facing features:

1. **Predictive Ghost-Text**: By querying the highest-scoring row transitions via `getTopScoreInRow()`, the shell suggests anticipated command completions in real time [src/kernel/conductor.zig166-184](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L166-L184)
2. **Anomaly Detection**: Statistically unusual command transitions yield low or zero transition scores evaluated via `getScore()`, triggering kernel prompts or safety confirmations before execution [src/kernel/conductor.zig151-164](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L151-L164)

To prevent stale associations from polluting predictions, historical weights are periodically aged and reduced via `decayHabits()`[src/kernel/conductor.zig132-149](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L132-L149) Learned habits are serialized and persisted to the CodaFS filesystem at `/sys/composer.dat`[README.md53](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L53-L53)

Title: Composer Model Space and Syscall Integration

```

```

Sources: [src/kernel/conductor.zig15-184](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L15-L184)[src/kernel/syscall.zig76-125](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/syscall.zig#L76-L125)[README.md53](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L53-L53)

For detailed specifications on the Markov matrix layout, habit decay algorithms, and persistence protocols, see [Composer: Command Prediction and Anomaly Detection](/GlenMeehan/CadenzaOS/7.2-composer:-command-prediction-and-anomaly-detection).

Sources: [src/kernel/conductor.zig15-24](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L15-L24)[src/kernel/conductor.zig132-184](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L132-L184)[src/kernel/syscall.zig76-125](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/syscall.zig#L76-L125)[README.md53](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L53-L53)

---

## 7.3. System Policies and Security

Behavioural intelligence in CadenzaOS directly informs system-wide security postures through configurable policy modes (`ADMIN`, `DEV`, and `GAMING`) [README.md26](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L26-L26) These policies are embedded directly within the CodaFS filesystem superblock (`src/fs/coda_fs.zig`), ensuring hardware-level and storage-backed policy enforcement rather than ephemeral application settings [README.md26](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L26-L26)

The active `SystemPolicy` pointer is bound directly to the Conductor during early initialization (`init()`) [src/kernel/conductor.zig51-56](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L51-L56) When the Conductor detects critical system strain, it directly overrides the active policy (`p.* = .ADMIN`) to restrict hazardous operations and protect kernel integrity [src/kernel/conductor.zig69-72](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L69-L72)

Title: Policy and Security Enforcement Architecture

```

```

Sources: [src/kernel/conductor.zig51-72](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L51-L72)[README.md26](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L26-L26)

For comprehensive documentation on policy modes, security validation functions in `src/kernel/security.zig`, and their downstream effects on the shell command pipeline, see [System Policies and Security](/GlenMeehan/CadenzaOS/7.3-system-policies-and-security).

Sources: [src/kernel/conductor.zig51-72](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/conductor.zig#L51-L72)[README.md26](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/README.md?plain=1#L26-L26)

















