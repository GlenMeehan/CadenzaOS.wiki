# Core Kernel Subsystems
Relevant source files

- [src/kernel/interrupts/irq_stubs.asm](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm)
- [src/kernel/memory.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/memory.zig)
- [src/kernel/pic.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/pic.zig)
- [src/kernel/port_io.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/port_io.zig)
- [src/kernel/scheduler.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig)

The core kernel subsystems of CadenzaOS provide the foundational hardware abstraction layer for the 64-bit x86-64 bare-metal environment. These subsystems manage physical and virtual memory, handle hardware interrupts and CPU exceptions, coordinate cooperative and preemptive task scheduling, and facilitate system calls.

This page provides a high-level architectural overview of these components. For comprehensive technical details, implementation specifics, and data structures, follow the links to the individual child pages below.

[Flowchart Diagram]

Sources: [src/kernel/memory.zig#137-142](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/memory.zig#L137-L142)[src/kernel/scheduler.zig#114-131](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L114-L131)[src/kernel/interrupts/irq_stubs.asm#105-135](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm#L105-L135)[src/kernel/port_io.zig#15-31](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/port_io.zig#L15-L31)

---

## 3.1 Memory Management

The memory management subsystem oversees physical page allocation via a physical bitmap (`bitmap.zig`), handles address translations, and implements higher-half direct-mapping. The kernel resides in the higher half starting at `KERNEL_OFFSET` (`0xFFFFFF8000000000`), allowing physical memory to be directly accessed through address addition [src/kernel/memory.zig#20-30](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/memory.zig#L20-L30)

Dynamic page mapping is handled by `mapPage()`, which walks the four-level paging hierarchy (`PML4 -> PDPT -> PD -> PT -> Page`) and allocates intermediate paging structures on demand using bitmap frames [src/kernel/memory.zig#137-160](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/memory.zig#L137-L160)

For deep technical details on frame allocation, page table modification, physical bitmaps, and page-fault panic handling, see [Memory Management](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/3.1?branch=main).

Sources: [src/kernel/memory.zig#20-202](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/memory.zig#L20-L202)

---

## 3.2 Interrupts, IDT, APIC and Timers

The interrupt subsystem configures the Interrupt Descriptor Table (IDT), manages hardware interrupts (IRQs) and CPU exceptions, and interfaces with hardware controllers using low-level port I/O primitives (`inb`, `outb`, `hlt`) defined in `port_io.zig`[src/kernel/port_io.zig#15-60](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/port_io.zig#L15-L60)

Hardware IRQ entry points (such as `irq0_stub` for the timer and `isr80_stub` for system calls) are implemented in assembly (`irq_stubs.asm`), ensuring proper preservation of general-purpose register states before dispatching control to high-level Zig handlers [src/kernel/interrupts/irq_stubs.asm#105-204](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm#L105-L204) The Programmable Interrupt Controller (PIC) is remapped during early initialization to prevent vector collisions with CPU exceptions [src/kernel/pic.zig#44-82](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/pic.zig#L44-L82)

[Flowchart Diagram]

Sources: [src/kernel/interrupts/irq_stubs.asm#105-139](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm#L105-L139)[src/kernel/port_io.zig#15-31](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/port_io.zig#L15-L31)[src/kernel/pic.zig#44-82](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/pic.zig#L44-L82)

For details on IDT setup, APIC vs. PIC configuration, PIT frequency tuning, and task-state segment (TSS/IST) stacks, see [Interrupts, IDT, APIC and Timers](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/3.2?branch=main).

---

## 3.3 Scheduling and Tasks

CadenzaOS supports both cooperative and preemptive task scheduling via the `Scheduler` structure defined in `scheduler.zig`[src/kernel/scheduler.zig#3-114](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L3-L114) Tasks are tracked in a fixed-size task table (`tasks`) and transition through states such as `Ready`, `Running`, `Suspended`, and `Dead`[src/kernel/scheduler.zig#36-117](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L36-L117)

Context switching relies on two primary register representations:

- `TaskContext`: Preserved during cooperative switches, saving general-purpose registers and instruction pointer (`rip`) [src/kernel/scheduler.zig#51-61](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L51-L61)
- `InterruptContext`: Complete processor state captured during interrupt-driven preemption, matching the CPU-generated interrupt frame and software entry stubs [src/kernel/scheduler.zig#63-87](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L63-L87)

Tasks are dynamically registered via `registerDynamicTask()`, allocating dedicated stack memory and setting up initial register frames [src/kernel/scheduler.zig#188-218](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L188-L218)

For details on scheduler task tables, preemption logic, demo tasks, and dynamic task registration, see [Scheduling and Tasks](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/3.3?branch=main).

Sources: [src/kernel/scheduler.zig#35-218](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/scheduler.zig#L35-L218)

---

## 3.4 System Calls & Vitals

Userland-to-kernel communication is mediated through a software interrupt interface (`int 0x80`), entering via `isr80_stub` in `irq_stubs.asm`[src/kernel/interrupts/irq_stubs.asm#161-204](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm#L161-L204) The syscall dispatcher routes requests based on operation codes, providing access to kernel services, telemetry, and system vitals.

For details on the `int 0x80` interface, opcode definitions, system telemetry, security checks, and conversion helpers, see [System Calls & Vitals](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/3.4?branch=main).

Sources: [src/kernel/interrupts/irq_stubs.asm#161-204](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/interrupts/irq_stubs.asm#L161-L204)