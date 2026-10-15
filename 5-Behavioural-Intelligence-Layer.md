# Behavioural Intelligence Layer
Relevant source files

- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/irupts.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig)

The Behavioural Intelligence Layer in CadenzaOS bridges traditional bare-metal kernel resource management with adaptive, predictive system behaviors. It continuously monitors execution health via latency telemetry, anticipates user intents through Markov transition modeling, and enforces runtime operational boundaries.

As a parent component, this layer coordinates three primary subsystems:

- The Conductor: A state machine that tracks system tempo, health states (`Optimal`, `Discordant`, `Critical`), and habit decay [src/kernel/conductor.zig#27-46](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L27-L46)
- The Composer: A Markov prediction engine that maps command transitions [src/kernel/conductor.zig#22-24](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L22-L24) tracks user habits, and renders predictive ghost text in the shell [src/kernel/shell.zig#79](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig#L79-L79)
- System Policies: Configurable operational tiers (`ADMIN`, `DEV`, `GAMING`) stored in the filesystem superblock and dynamically enforced or escalated based on environmental entropy [src/kernel/conductor.zig#70-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L70-L72)

For deep technical specifications, see the child pages:

- [The Conductor (Tempo & Health States)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.1?branch=main)
- [The Composer (Markov Prediction & Ghost Text)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.2?branch=main)
- [System Policies (ADMIN/DEV/GAMING)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.3?branch=main)

---

## Architecture & Subsystem Interaction

The behavioural intelligence layer acts as a feedback loop between the hardware/kernel event loop (such as PIT timer ticks and block device read latencies) and userland interfaces (the shell prompt and terminal display).

*Sources: [src/kernel/conductor.zig#27-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L27-L72)[src/kernel/vitals.zig#1-50](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/vitals.zig#L1-L50) *

---

## 5.1 The Conductor: Tempo and Health States

The Conductor serves as the kernel's pulse monitor. By inspecting read latencies from block devices and vitals telemetry, it categorizes system operation into three distinct health tiers defined in `src/kernel/conductor.zig`:

1. Optimal: Low latency; all background features, persistence syncs, and user prompts operate normally.
2. Discordant: Elevated latency surpassing `DISCORDANCE_THRESHOLD` (10,000,000 cycles); non-essential persistence and background brain syncs are deferred [src/kernel/conductor.zig#45-89](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L45-L89)
3. Critical: Severe latency surpassing `CRITICAL_THRESHOLD` (50,000,000 cycles); the system forces an escalation to conservative policies (such as `ADMIN`) to protect kernel stability [src/kernel/conductor.zig#46-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L46-L72)

Additionally, the Conductor maintains a habit decay mechanism (`decayHabits`) that gradually scales down historical command transition weights by 10% after fixed scheduler intervals, preventing stale behavioural patterns from dominating predictions [src/kernel/conductor.zig#38-110](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L38-L110)

For details, see [The Conductor (Tempo & Health States)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.1?branch=main).

*Sources: [src/kernel/conductor.zig#27-149](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L27-L149) *

---

## 5.2 The Composer: Markov Prediction & Ghost Text

The Composer leverages the Conductor's underlying transition table to anticipate subsequent user actions in the shell [src/kernel/conductor.zig#22-24](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L22-L24) It tracks command-to-command sequences using an overprovisioned matrix indexed by `conf.CommandID` enum values [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/config.zig)

*Sources: [src/kernel/conductor.zig#151-184](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L151-L184)[src/kernel/shell.zig#79-130](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig#L79-L130) *

When a user executes commands sequentially, transition weights increment within `transition_table`. The shell queries the top-scoring succeeding command via `conductor.getTopScoreInRow()` to render predictive ghost text completions in the terminal interface [src/kernel/conductor.zig#166-184](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L166-L184) These models persist to `/sys/composer.dat` via the CodaFS filesystem.

For details, see [The Composer (Markov Prediction & Ghost Text)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.2?branch=main).

*Sources: [src/kernel/conductor.zig#151-184](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L151-L184)[src/kernel/shell.zig#79-130](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig#L79-L130) *

---

## 5.3 System Policies (ADMIN / DEV / GAMING)

System policies govern the security posture, scheduling quantum allocations, and debugging verbosity of CadenzaOS. Stored within the superblock of the CodaFS filesystem and mirrored in memory, these policies react directly to environmental velocity and Conductor state changes [src/kernel/conductor.zig#51-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L51-L72)

- ADMIN: Restrictive policy enforced automatically during critical latency thresholds; limits non-essential userland tasks and exposes rigorous diagnostic logging.
- DEV: Balanced environment permitting dynamic task spawning (`cmd_spawn`), kernel symbol tracing, and command history inspection.
- GAMING: High-performance throughput profile optimizing scheduler preemption intervals and minimizing telemetry logging overhead.

Runtime modifications are accessible through the shell `policy` command or triggered autonomously by the Conductor heartbeat [src/kernel/conductor.zig#70-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L70-L72)

For details, see [System Policies (ADMIN/DEV/GAMING)](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/5.3?branch=main).

*Sources: [src/kernel/conductor.zig#51-72](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/conductor.zig#L51-L72)[src/kernel/shell.zig#130](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/shell.zig#L130-L130) *