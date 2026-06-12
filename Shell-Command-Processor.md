# Shell Command Processor
Relevant source files
- [src/kernel/config.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig)
- [src/kernel/shell.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig)

The Shell Command Processor, known within CadenzaOS as **The Composer**, is the primary user-interface loop and command dispatcher. It is responsible for tokenizing user input, managing the current working directory (CWD), enforcing system policies, and executing filesystem or system-level operations. It integrates deeply with the **Conductor** (telemetry) and **Critic** (anomaly detection) to provide a supervised execution environment.

## Architecture and Entry Point

The shell is initialized and entered via the `run()` function in [src/kernel/shell.zig174-192](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L174-L192) Unlike standard shells that might exit, the CadenzaOS shell runs as a persistent loop, taking ownership of the terminal and filesystem interface. It utilizes a dedicated `FixedBufferAllocator` for command-local memory to avoid global heap fragmentation [src/kernel/shell.zig81-83](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L81-L83)

### Data Flow: Input to Execution

The shell follows a strictly defined pipeline for every command entered:

1. **Input Acquisition**: Uses `term.takeLine()` to retrieve a buffer from the Terminal Line Editor [src/kernel/shell.zig200-201](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L200-L201)
2. **Tokenization**: The `parseArgs` function splits the raw string into a slice of tokens, handling quoted strings for paths or text containing spaces [src/kernel/shell.zig134-164](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L134-L164)
3. **Entropy Check**: Measures the "velocity" of command entry by comparing `current_command_tick` and `last_command_tick`. If commands are entered too rapidly (delta < 25 ticks), it flags potential automated script injection [src/kernel/shell.zig205-212](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L205-L212)
4. **Anomaly Detection**: Consults the `conductor` to check if the system state is `Discordant` or `Critical`[src/kernel/shell.zig223-230](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L223-L230)
5. **Policy Dispatch**: Checks the `SystemPolicy` (ADMIN, DEV, GAMING). High-risk commands (e.g., `shutdown`, `del`) require explicit confirmation if the system is in a heightened state of discordance [src/kernel/shell.zig232-250](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L232-L250)

### Command Processing Pipeline

The following diagram illustrates the transition from a raw keyboard interrupt to a command being executed by a specific handler.

**Command Execution Flow**

Sources: [src/kernel/shell.zig174-260](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L174-L260)[src/kernel/terminal.zig100-120](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/terminal.zig#L100-L120)[src/kernel/config.zig109-118](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L109-L118)

---

## Command Registry

Commands are statically registered in an array of `Command` structs [src/kernel/shell.zig89-95](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L89-L95) Each entry defines the command name, a description for the `help` command, the function pointer to the handler, a unique `CommandID`, and whether it requires arguments.

| Command | ID | Purpose | Source |
| --- | --- | --- | --- |
| `ls` | `.LS` | Lists directory contents | [src/kernel/shell.zig325](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L325-L325) |
| `cd` | `.CD` | Changes current working directory | [src/kernel/shell.zig515](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L515-L515) |
| `mkdir` | `.MKDIR` | Creates a new directory entry | [src/kernel/shell.zig489](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L489-L489) |
| `touch` | `.TOUCH` | Creates an empty file | [src/kernel/shell.zig367](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L367-L367) |
| `del` | `.DEL` | Deletes a file or directory | [src/kernel/shell.zig418](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L418-L418) |
| `edit` | `.EDIT` | Writes text to a file | [src/kernel/shell.zig388](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L388-L388) |
| `cat` | `.CAT` | Outputs file contents to VGA | [src/kernel/shell.zig463](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L463-L463) |
| `stat` | `.STAT` | Displays file metadata/extents | [src/kernel/shell.zig442](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L442-L442) |
| `rename` | `.RENAME` | Renames an existing file | [src/kernel/shell.zig120](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L120-L120) |
| `mv` | `.MOVE` | Moves a file between directories | [src/kernel/shell.zig123](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L123-L123) |
| `df` | `.DF` | Displays disk usage/free space | [src/kernel/shell.zig124](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L124-L124) |
| `policy` | `.POLICY` | Views or sets `SystemPolicy` | [src/kernel/shell.zig636](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L636-L636) |
| `spawn` | `.SPAWN` | Launches a task from `task_registry` | [src/kernel/shell.zig606](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L606-L606) |
| `vitals` | `.VITALS` | Displays Conductor telemetry | [src/kernel/shell.zig573](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L573-L573) |
| `uptime` | `.UPTIME` | Displays time since boot | [src/kernel/shell.zig110](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L110-L110) |

Sources: [src/kernel/shell.zig97-128](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L97-L128)[src/kernel/config.zig72-98](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/config.zig#L72-L98)

---

## CWD and State Management

The shell maintains the Current Working Directory (CWD) state globally. This state is used by the `coda_fs` layer to resolve relative paths.

- **`g_cwd_lba`**: The Logical Block Address of the current directory's metadata [src/kernel/shell.zig68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L68-L68)
- **`g_cwd_name`**: A buffer storing the string path of the current directory [src/kernel/shell.zig70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L70-L70)
- **`saveComposer()`**: A critical function that persists the shell's state (CWD LBA and current policy) back to the CodaFS superblock to ensure persistence across reboots [src/kernel/shell.zig690-705](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L690-L705)

### Directory Navigation (`cd`)

When `cmd_cd` is called, it invokes `g_fs.resolvePath`. If the path exists and is a directory, the `g_cwd_lba` is updated. Navigating to `..` is supported via path resolution logic that searches the parent directory's entries [src/kernel/shell.zig515-555](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L515-L555)

Sources: [src/kernel/shell.zig65-72](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L65-L72)[src/kernel/fs/coda_fs.zig410-450](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L410-L450)

---

## The Execution Pipeline

The `execute()` function is the gatekeeper for all system actions. It integrates the "Human-Centric Telemetry" philosophy by verifying that the user's intent matches the system's current stability.

**Logic flow in `execute()`**:

1. **Command Lookup**: Iterates through `commands` to find a name match [src/kernel/shell.zig272-275](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L272-L275)
2. **Habit Recording**: Calls `syscall.call(.RECORD_HABIT, ...)` to update the Markov Chain transition table for predictive text [src/kernel/shell.zig278](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L278-L278)
3. **Entropy Validation**: Uses `checkEntropy()` to ensure the command wasn't issued by a high-speed script (velocity check) [src/kernel/shell.zig280](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L280-L280)
4. **Policy & Discordance Check**:

- If the system is in `ConductorState.Critical`, any command with an ID other than `VERSION` or `VITALS` triggers a `ui_prompt.confirm()` dialog [src/kernel/shell.zig290-295](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L290-L295)
- If the command is destructive (e.g., `DEL`, `REBOOT`) and the system is `Discordant`, a confirmation is required [src/kernel/shell.zig301-305](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L301-L305)

**Shell State Machine & Dispatch**

Sources: [src/kernel/shell.zig264-318](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L264-L318)[src/kernel/conductor.zig40-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/conductor.zig#L40-L60)[src/kernel/ui/prompt.zig10-25](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/ui/prompt.zig#L10-L25)

---

## Filesystem Operations

The shell interacts with `CodaFs` to perform I/O. Because CadenzaOS avoids a VFS layer for simplicity, the shell handlers call `CodaFs` methods directly.

### File Creation and Deletion

- **`cmd_touch`**: Allocates a new `FileMeta` block via `g_fs.createEntry`[src/kernel/shell.zig367-386](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L367-L386)
- **`cmd_del`**: Removes the entry from the directory block and releases the extents back to the `SpaceManager` via `g_fs.deleteFile`[src/kernel/shell.zig418-440](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L418-L440)

### Task Spawning

The `spawn` command demonstrates the shell's ability to interface with the `Scheduler`. It looks up a function pointer in the `task_registry` (containing entries like `taskA` and `taskB`) and registers it as a dynamic task using a dedicated 4KB stack [src/kernel/shell.zig37-45](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L37-L45)[src/kernel/shell.zig606-625](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L606-L625)

Sources: [src/kernel/shell.zig367-440](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/shell.zig#L367-L440)[src/kernel/scheduler.zig110-130](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/scheduler.zig#L110-L130)[src/kernel/fs/coda_fs.zig500-550](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/coda_fs.zig#L500-L550)