# Testing & CI
Relevant source files

- [.github/workflows/smoke.yml](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/.github/workflows/smoke.yml)
- [DEPENDENCIES.md](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/DEPENDENCIES.md?plain=1)
- [src/kernel/tests.zig](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/tests.zig)

## Purpose and Scope

The Testing & CI subsystem in CadenzaOS provides continuous validation for bare-metal execution, CPU exception handling, memory allocation, and build integrity. Validation is split between automated headless regression runs in continuous integration environments and interactive in-kernel diagnostics.

This is a parent page. For detailed breakdowns, see the following child pages:

- [Smoke Tests and GitHub Actions](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/7.1?branch=main) — covers `tests/smoke.sh`, `build.sh` CI mode, the GitHub Actions workflow [.github/workflows/smoke.yml#1-29](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/.github/workflows/smoke.yml#L1-L29), and toolchain dependencies [DEPENDENCIES.md#1-71](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/DEPENDENCIES.md?plain=1#L1-L71).
- [In-Kernel Tests & Debugging](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/7.2?branch=main) — covers [src/kernel/tests.zig#1-183](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/kernel/tests.zig#L1-L183), panic diagnostics, serial logging, and CPU fault handlers.

---

## CI Pipeline and Smoke Testing Overview

CadenzaOS relies on automated smoke testing to verify that changes boot successfully to a functional shell prompt. The automated pipeline builds the kernel and userland demo binaries from a clean checkout, boots the resulting disk image in QEMU under a headless environment, and monitors the serial output for successful initialization markers.

For full implementation details, see [Smoke Tests and GitHub Actions](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/7.1?branch=main).

[Flowchart Diagram]

*Figure 1: CI pipeline mapping workflow definitions to build and test execution entities.*

Sources:[.github/workflows/smoke.yml#1-29](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/.github/workflows/smoke.yml#L1-L29), [DEPENDENCIES.md#56-64](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/DEPENDENCIES.md?plain=1#L56-L64)

---

## In-Kernel Validation and Fault Testing

CadenzaOS includes built-in kernel routines to validate processor exception dispatch and dynamic memory allocators directly on bare metal or inside emulator environments. These routines verify that fatal faults (such as division by zero, invalid opcodes, page faults, and general protection faults) are caught and handled by the kernel infrastructure rather than causing undefined CPU behavior.

For full implementation details, see [In-Kernel Tests & Debugging](/org/glenmeehan/wiki/GlenMeehan/CadenzaOS/page/7.2?branch=main).

[Flowchart Diagram]

*Figure 2: In-kernel test functions mapped to core validation targets in `src/kernel/tests.zig`.*

Sources:[src/src/kernel/tests.zig#1-184](https://github.com/GlenMeehan/CadenzaOS/blob/7a80bc26/src/src/kernel/tests.zig#L1-L184)