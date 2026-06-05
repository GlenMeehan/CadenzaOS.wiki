# Predictive Input: Conductor, Critic, and Ghost Text
Relevant source files
- [src/kernel/conductor.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig)
- [src/kernel/syscall.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig)
- [src/kernel/ui/prompt.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig)
- [src/kernel/vitals.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig)

The CadenzaOS predictive input system is a behavioral modeling engine that implements a Markov-chain transition table to anticipate user actions. By monitoring command sequences, the system provides proactive suggestions (Ghost Text) and detects behavioral anomalies (The Critic). This mechanism is governed by the **Conductor**, which balances predictive "learning" against system health and disk latency.

## Markov-Chain Prediction Engine

The core of the predictive engine is a transition table that tracks the frequency of command sequences. Every time a command follows another, the weight of that specific transition is incremented.

### Transition Table Structure

The `transition_table` is a 32×32 matrix of `u16` weights. Each row represents the `prev` command, and each column represents the `curr` command.

- **Location:**[src/kernel/conductor.zig13-16](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L13-L16)
- **Weight Increment:** Transitions are rewarded with a +10 weight increase per occurrence, capped at 65525 to prevent overflow. [src/kernel/syscall.zig56-58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L56-L58)
- **Decay Mechanism:** To ensure the system adapts to changing user habits, weights undergo a 10% decay every 100 system ticks, calculated as `(Value * 9) / 10`. [src/kernel/conductor.zig31-115](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L31-L115)

### Habit Recording Flow

The recording of habits is abstracted behind a syscall to allow future user-space tasks to contribute to the system's behavioral model.

1. The Shell identifies the current and previous command IDs.
2. It invokes `RECORD_HABIT` via the syscall gateway. [src/kernel/syscall.zig26-30](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L26-L30)
3. The gateway performs a safety check (ensuring indices are < 16) and updates the `transition_table`. [src/kernel/syscall.zig33-58](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L33-L58)

### System Logic: Prediction and Anomaly Detection

The following diagram illustrates how the `transition_table` translates command history into predictive actions.

**Predictive Logic Flow**

[Flowchart Diagram]

Sources: [src/kernel/conductor.zig11-143](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L11-L143)[src/kernel/syscall.zig37-60](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L37-L60)

## The Conductor: Tempo and Health Monitoring

The **Conductor** monitors system vitals, specifically disk I/O latency, to determine the "tempo" of the OS. This state dictates whether the system can afford the overhead of updating its behavioral model on disk.

### Conductor States

The system operates in one of three states based on `vitals.current_vitals.last_read_latency`:

1. **Optimal:** Latency < 10M cycles. Full features enabled; habits are recorded and decayed. [src/kernel/conductor.zig20-88](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L20-L88)
2. **Discordant:** Latency > 10M cycles. Optional disk writes (like saving the transition table) are deferred. [src/kernel/conductor.zig21-68](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L21-L68)
3. **Critical:** Latency > 50M cycles. Emergency state; the system forces the `ADMIN` policy to restrict further high-latency operations. [src/kernel/conductor.zig22-62](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L22-L62)

### Evaluation Loop

The `evaluateTempo()` function is the primary pulse-check for the system.

| Threshold (Cycles) | State | Action Taken |
| --- | --- | --- |
| < 10,000,000 | `Optimal` | Resume habit decay and normal I/O. |
| > 10,000,000 | `Discordant` | Print "DEFERRING BRAIN SYNC"; block optional writes. |
| > 50,000,000 | `Critical` | Force `SystemPolicy.ADMIN`; block I/O. |

Sources: [src/kernel/conductor.zig37-83](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L37-L83)[src/kernel/vitals.zig14-33](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/vitals.zig#L14-L33)

## The Critic: Anomaly and Surprise Detection

The **Critic** is the security-conscious component of the predictive engine. It uses the `RECORD_HABIT` syscall to calculate a "Surprise" score.

### Surprise Calculation

Surprise is defined as the difference between the highest-weighted transition from the previous command and the actual current command's weight.

- **Surprise Formula:**`top_score_in_row - current_transition_score`. [src/kernel/syscall.zig45-48](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L45-L48)
- **Anomaly Trigger:** An anomaly is flagged if `surprise > 100` AND `current_score < 40`. [src/kernel/syscall.zig52](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/syscall.zig#L52-L52)

When the Shell detects an anomaly (e.g., a user suddenly runs `shutdown` after `ls` when they usually run `cd`), it triggers the **Critic Confirmation Prompt**.

### Confirmation Prompt

The `confirm()` function in `prompt.zig` halts the CPU while waiting for keyboard input, ensuring no further commands execute until the user acknowledges the discordant behavior.

- **Function:**`ui_prompt.confirm(message)`[src/kernel/ui/prompt.zig6-26](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L6-L26)
- **Implementation:** Uses a `while` loop checking `keyboard.last_char` and executes the `hlt` instruction to save power. [src/kernel/ui/prompt.zig13-24](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/ui/prompt.zig#L13-L24)

## Ghost Text and Proactive Suggestions

The Shell utilizes `conductor.getTopScoreInRow()` to implement **Ghost Text**. This provides a visual preview of the most likely next command based on the Markov model.

**Ghost Text Data Flow**

[Flowchart Diagram]

Sources: [src/kernel/shell.zig161-166](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L161-L166)[src/kernel/conductor.zig130-142](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L130-L142)

### Score Boosting

Policy-based score boosts can be applied to specific command categories. For example, under `DEV` policy, filesystem commands might receive a weight multiplier to favor them in the Ghost Text algorithm, even if their raw Markov weight is lower than a system utility.

Sources: [src/kernel/conductor.zig119-127](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/conductor.zig#L119-L127)[src/kernel/shell.zig122](https://github.com/GlenMeehan/CadenzaOS/blob/8d58679f/src/kernel/shell.zig#L122-L122)