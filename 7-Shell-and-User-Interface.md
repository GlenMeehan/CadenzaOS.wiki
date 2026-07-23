# Shell and User Interface
Relevant source files
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig)
- [src/kernel/terminal.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig)

The CadenzaOS user interface is centered around **The Composer**, a high-level shell that integrates standard command execution with a predictive Markov-chain engine and a custom terminal line editor. The shell operates as a cooperative task within the [Scheduler Core](/GlenMeehan/CadenzaOS/6.1-scheduler-core), utilizing the [VGA Text Driver and UI Utilities](/GlenMeehan/CadenzaOS/7.4-vga-text-driver-and-ui-utilities) for low-level rendering and the [Terminal Line Editor](/GlenMeehan/CadenzaOS/7.3-terminal-line-editor) for interactive input handling.

### System Interaction Overview

The Shell serves as the primary interface between the user and the [CodaFS Filesystem](/GlenMeehan/CadenzaOS/5-codafs-filesystem). It manages the Current Working Directory (CWD) state and coordinates with the **Conductor** to enforce system policies based on real-time telemetry.

The following diagram illustrates the relationship between the user-facing shell and the underlying kernel subsystems:

**Shell Subsystem Architecture**

```

```

Sources: [src/kernel/shell.zig174-200](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L174-L200)[src/kernel/terminal.zig94-133](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L94-L133)[src/kernel/conductor.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L1-L20)

---

## [Shell Command Processor](/GlenMeehan/CadenzaOS/7.1-shell-command-processor)

The Command Processor in `shell.zig` is the central dispatch for user intent. It maintains a static registry of commands ranging from filesystem operations (`ls`, `mkdir`, `touch`) to system controls (`shutdown`, `vitals`, `policy`).

- **Entry Point**: The `run()` function initializes the shell environment, sets up the CWD to the root LBA, and enters the main input loop using `term.takeLine()`. [src/kernel/shell.zig174-210](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L174-L210)
- **Execution Pipeline**: When a command is submitted, it passes through an entropy check to prevent rapid-fire execution and a policy check to ensure the current `SystemPolicy` allows the operation. [src/kernel/shell.zig228-260](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L228-L260)
- **CWD Management**: Tracks the current directory via `g_cwd_lba` and `g_cwd_name`, allowing relative path navigation. [src/kernel/shell.zig68-71](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L68-L71)
- **Command Registry**: A static array of `Command` structs defines the available tools, their descriptions, and their associated `CommandID`. [src/kernel/shell.zig89-128](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L89-L128)

For details, see [Shell Command Processor](/GlenMeehan/CadenzaOS/7.1-shell-command-processor).

---

## [Predictive Input: Conductor, Critic, and Ghost Text](/GlenMeehan/CadenzaOS/7.2-predictive-input:-conductor-critic-and-ghost-text)

CadenzaOS features a proactive suggestion engine that predicts user commands based on historical habits. This is implemented as a Markov-chain transition table where command pairs are weighted.

- **Ghost Text**: As the user types, the `shellPredictor()` suggests the most likely completion in a dimmed color (grey on black) by looking up the transition weights for the `last_command`. [src/kernel/shell.zig326-360](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L326-L360)
- **Habit Recording**: Every successful command execution triggers a `RECORD_HABIT` event via `syscall.call`, incrementing weights in the `transition_table` by 10. [src/kernel/shell.zig257-258](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L257-L258)[src/kernel/conductor.zig60-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L60-L70)
- **The Critic**: If the system detects an "Anomaly" (a command that deviates significantly from predicted patterns or occurs too rapidly), it invokes the Critic to demand manual confirmation via `ui_prompt.confirm()`. [src/kernel/shell.zig237-245](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L237-L245)

For details, see [Predictive Input: Conductor, Critic, and Ghost Text](/GlenMeehan/CadenzaOS/7.2-predictive-input:-conductor-critic-and-ghost-text).

---

## [Terminal Line Editor](/GlenMeehan/CadenzaOS/7.3-terminal-line-editor)

The `terminal.zig` subsystem manages the interactive line buffer. It abstracts the raw keyboard scancodes into a line-editing experience with support for cursor movement and history.

- **Rendering Modes**:

- **Canvas Mode**: Used for single-line input where ghost text predictions are rendered inline using `redrawLine()`. [src/kernel/terminal.zig78-84](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L78-L84)
- **Stream Mode**: Triggered when the input wraps to a new line, falling back to standard hardware scrolling and disabling ghost text. [src/kernel/terminal.zig86-88](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L86-L88)
- **History**: A ring buffer of `MAX_HISTORY` entries allows users to cycle through previous commands using the Arrow keys. [src/kernel/terminal.zig49-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L49-L55)
- **Control Sequences**: Supports standard shortcuts like `Ctrl-A` (start of line), `Ctrl-E` (end of line), and `Tab` (auto-complete prediction). [src/kernel/terminal.zig200-220](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L200-L220)
- **Scheduler Integration**: `takeLine()` yields the CPU to the scheduler when waiting for input to avoid busy-waiting. [src/kernel/terminal.zig139-160](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L139-L160)

For details, see [Terminal Line Editor](/GlenMeehan/CadenzaOS/7.3-terminal-line-editor).

---

## [VGA Text Driver and UI Utilities](/GlenMeehan/CadenzaOS/7.4-vga-text-driver-and-ui-utilities)

The lowest layer of the UI is the VGA text mode driver and a set of common UI widgets.

- **VGA Driver**: Directly manipulates the 80x25 text buffer at `0xB8000`. It handles character placement, scrolling, and hardware cursor positioning via I/O ports `0x3D4` and `0x3D5`. [src/kernel/vga.zig12-50](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L12-L50)
- **Prompts**: The `prompt.zig` utility provides a blocking `confirm()` dialog that waits for 'y' or 'n' input, used by the Critic for security overrides. [src/kernel/ui/prompt.zig1-15](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L1-L15)
- **Traffic Inspection**: The `security.zig` utility inspects shell input for suspicious patterns like NOP sleds or path traversal attempts before the command reaches the filesystem. [src/kernel/security.zig1-20](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/security.zig#L1-L20)

For details, see [VGA Text Driver and UI Utilities](/GlenMeehan/CadenzaOS/7.4-vga-text-driver-and-ui-utilities).

---

### UI Entity Mapping

This table bridges the high-level UI concepts to their specific implementations in the source code.

| UI Concept | Code Entity | File Path |
| --- | --- | --- |
| **Command Registry** | `commands` (Array of `Command`) | [src/kernel/shell.zig97-128](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L97-L128) |
| **Input Buffer** | `line_buffer` | [src/kernel/terminal.zig33-34](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L33-L34) |
| **Ghost Prediction** | `shellPredictor()` | [src/kernel/shell.zig326](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L326-L326) |
| **Markov Table** | `transition_table` | [src/kernel/conductor.zig22](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L22-L22) |
| **Hardware Cursor** | `setCursorPos()` | [src/kernel/vga.zig136](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L136-L136) |
| **Confirmation UI** | `confirm()` | [src/kernel/ui/prompt.zig10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L10-L10) |

**Code-to-System Mapping**

```mermaid
flowchart LR
    subgraph subGraph2 ["State (terminal.zig)"]
        HIST["history#91;#93;"]
        LBUF["line_buffer"]
        MODE["inCanvasMode()"]
    end
    subgraph subGraph1 ["Display (vga.zig)"]
        BUFF["0xB8000 (Memory)"]
        CSR["Ports 0x3D4/0x3D5"]
    end
    subgraph subGraph0 ["Logic (shell.zig)"]
        RUN["run()"]
        EXEC["execute()"]
        PARSE["parseArgs()"]
    end
    RUN --> PARSE
    PARSE --> EXEC
    EXEC --> BUFF
    LBUF --> MODE
    MODE --> BUFF
    LBUF --> CSR
    EXEC --> HIST
```

Sources: [src/kernel/shell.zig134-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L134-L164)[src/kernel/vga.zig12-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/vga.zig#L12-L25)[src/kernel/terminal.zig33-55](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L33-L55)[src/kernel/terminal.zig78-84](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L78-L84)