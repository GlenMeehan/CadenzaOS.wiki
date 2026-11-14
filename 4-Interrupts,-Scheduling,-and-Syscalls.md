# Interrupts, Scheduling, and Syscalls
Relevant source files
- [src/kernel/drivers/mouse.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/drivers/mouse.zig)
- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/irupts.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/irupts.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig)

## Purpose and Scope

This page provides a high-level overview of CadenzaOS's interrupt management, task scheduling, and system call architecture. CadenzaOS coordinates hardware interrupts, CPU exceptions, preemptive task scheduling, and userland-to-kernel transitions using a combination of x86_64 assembly stubs and Zig logic.

For deep technical details, implementation specifics, and register-level traces, refer to the following child pages:

- [IDT, PIC, APIC and IRQ Stubs](/GlenMeehan/CadenzaOS/4.1-idt-pic-apic-and-irq-stubs) — `idt.zig` gates and IST, `tss.zig`, `pic.zig` remapping, `apic.zig` LAPIC/IOAPIC, `irq_stubs.asm` context-saving stubs and exception handlers.
- [Scheduler and Task Lifecycle](/GlenMeehan/CadenzaOS/4.2-scheduler-and-task-lifecycle) — `Scheduler` struct, `TaskState`/`TaskContext`/`InterruptContext`, `preempt_handler`, `registerDynamicTask`, `arch_utils.s``switch_tasks`.
- [System Call Interface](/GlenMeehan/CadenzaOS/4.3-system-call-interface) — `int 0x80` gateway, `syscall.zig` numbers (`EXIT`, `PRINT_STRING`, scratch page ops, `READ`, `YIELD`, `RECORD_HABIT`), `syscall_handler` dispatch, `security.zig` checks.
- [Demonstration Tasks](/GlenMeehan/CadenzaOS/4.4-demonstration-tasks) — `task.zig``taskA_main`/`taskB_main` used to visually verify preemption and timing.

---

## 4.1 IDT, PIC, APIC and IRQ Stubs

Hardware interrupts and CPU exceptions are routed through the Interrupt Descriptor Table (IDT). CadenzaOS configures interrupt gates, handles legacy Programmable Interrupt Controllers (PIC) remapping, and supports Advanced Programmable Interrupt Controllers (APIC / IOAPIC). Low-level assembly stubs in `irq_stubs.asm` save register state onto the stack before delegating control to high-level Zig handlers.

Title: Hardware Event Routing to Kernel Handlers

![diagram](mermaids/4-interrupts,-scheduling,-and-syscalls-diagram-1.png)

Sources: `src/kernel/irupts.zig:44-127`, `src/kernel/irupts.zig:109-137`, `src/kernel/irupts.zig:180-200`, `src/kernel/scheduler.zig:64-88`, `src/kernel/interrupts/irq_stubs.asm:105-159`

For details, see [IDT, PIC, APIC and IRQ Stubs](/GlenMeehan/CadenzaOS/4.1-idt-pic-apic-and-irq-stubs).

---

## 4.2 Scheduler and Task Lifecycle

The kernel features a cooperative and preemptive scheduler managed by the `Scheduler` struct [src/kernel/scheduler.zig178-208](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L178-L208) Tasks transition through states defined by `TaskState` (`Ready`, `Running`, `Suspended`, `Dead`) [src/kernel/scheduler.zig36-50](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L36-L50) Timer ticks processed by `irq0_handler` update uptime and wake up suspended tasks [src/kernel/irupts.zig44-92](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/irupts.zig#L44-L92) Preemption is driven by the timer interrupt stub which invokes `preempt_handler` and swaps execution contexts via `switch_tasks`[src/kernel/scheduler.zig195](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L195-L195) The `TaskContext`[src/kernel/scheduler.zig56-62](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L56-L62) and `InterruptContext`[src/kernel/scheduler.zig71-88](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L71-L88) structs define the register layouts saved during context switches.

Title: Scheduler Task Lifecycle and Preemption Flow

```

```

Sources: `src/kernel/scheduler.zig:36-131`, `src/kernel/irupts.zig:44-92`, `src/kernel/scheduler.zig:178-208`, `src/kernel/scheduler.zig:56-62`, `src/kernel/scheduler.zig:71-88`, `src/kernel/scheduler.zig:195-195`

For details, see [Scheduler and Task Lifecycle](/GlenMeehan/CadenzaOS/4.2-scheduler-and-task-lifecycle).

---

## 4.3 System Call Interface

Userland programs interact with the CadenzaOS kernel via software interrupts using the `int 0x80` gateway. The `isr80_stub` routine preserves the caller context in a layout compatible with `InterruptContext` and passes control to `syscall_handler`. Supported operations include process exit, string printing, scratch page operations, and habit recording for behavioural intelligence subsystems. The `resolveUserRange` function [src/kernel/scheduler.zig132-176](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/scheduler.zig#L132-L176) is crucial for validating user-provided memory addresses during syscalls.

Sources: `src/kernel/scheduler.zig:132-176`, `src/kernel/scheduler.zig:71-88`, `src/kernel/interrupts/irq_stubs.asm:161-204`

For details, see [System Call Interface](/GlenMeehan/CadenzaOS/4.3-system-call-interface).

---

## 4.4 Demonstration Tasks

To visually verify multitasking, timing, and preemption correctness, CadenzaOS implements sample tasks (`taskA_main` and `taskB_main`) inside `task.zig`. These tasks exercise kernel primitives and yield execution periodically, providing a direct visual indicator of scheduler health on the screen or serial output. The `irupts.zig` module imports `task.zig`[src/kernel/irupts.zig20](https://github.com/GlenMeehan/CadenzaOS/blob/8f182160/src/kernel/irupts.zig#L20-L20) indicating its role in the overall system.

Sources: `src/kernel/irupts.zig:20-20`

For details, see [Demonstration Tasks](/GlenMeehan/CadenzaOS/4.4-demonstration-tasks).











