#!/bin/bash
cd ~/CadenzaOS.wiki

declare -A mapping=(
  ["CadenzaOS-Overview"]="01 - CadenzaOS Overview"
  ["Architecture-and-Design-Philosophy"]="02 - Architecture and Design Philosophy"
  ["Glossary"]="03 - Glossary"
  ["README"]="04 - README"
  ["Build-System-and-Development-Setup"]="05 - Build System and Development Setup"
  ["Boot-Process"]="06 - Boot Process"
  ["Stage-1-and-Stage-2-Bootloader"]="07 - Stage 1 and Stage 2 Bootloader"
  ["Kernel-Initialization-(kmain)"]="08 - Kernel Initialization (kmain)"
  ["Interrupt-and-Hardware-Abstraction-Layer"]="09 - Interrupt and Hardware Abstraction Layer"
  ["IDT,-PIC,-and-Exception-Handling"]="10 - IDT, PIC, and Exception Handling"
  ["IRQ-Handlers-and-PIT-Timer"]="11 - IRQ Handlers and PIT Timer"
  ["Memory-Management"]="12 - Memory Management"
  ["Physical-Frame-Allocator"]="13 - Physical Frame Allocator"
  ["Virtual-Memory-and-Address-Translation"]="14 - Virtual Memory and Address Translation"
  ["Scheduler-Core"]="15 - Scheduler Core"
  ["Task-Scheduler-and-Multitasking"]="16 - Task Scheduler and Multitasking"
  ["Tasks,-Sleep,-and-Scheduler-Configuration"]="17 - Tasks, Sleep, and Scheduler Configuration"
  ["CodaFS-Filesystem"]="18 - CodaFS Filesystem"
  ["CodaFs-Core-Mount,-Path-Resolution,-and-Telemetry-I-O"]="19 - CodaFs Core Mount, Path Resolution, and Telemetry I-O"
  ["On-Disk-Structures-Superblock,-FileMeta,-and-DirEntry"]="20 - On Disk Structures Superblock, FileMeta, and DirEntry"
  ["Space-Manager-and-Extent-Allocation"]="21 - Space Manager and Extent Allocation"
  ["Block-Device-Layer-ATA-Driver-and-RAM-Disk"]="22 - Block Device Layer ATA Driver and RAM Disk"
  ["VGA-Text-Driver-and-UI-Utilities"]="23 - VGA Text Driver and UI Utilities"
  ["Input-Drivers-Keyboard-and-Mouse"]="24 - Input Drivers Keyboard and Mouse"
  ["Shell-and-User-Interface"]="25 - Shell and User Interface"
  ["Shell-Command-Processor"]="26 - Shell Command Processor"
  ["Terminal-Line-Editor"]="27 - Terminal Line Editor"
  ["Syscall-Gateway-and-System-Utilities"]="28 - Syscall Gateway and System Utilities"
  ["Telemetry,-Syscall-Gateway,-and-System-Policies"]="29 - Telemetry, Syscall Gateway, and System Policies"
  ["System-Policies-and-Entropy-Checking"]="30 - System Policies and Entropy Checking"
  ["Conductor-and-Vitals-Telemetry"]="31 - Conductor and Vitals Telemetry"
  ["Predictive-Input-Conductor,-Critic,-and-Ghost-Text"]="32 - Predictive Input Conductor, Critic, and Ghost Text"
)

for old in "${!mapping[@]}"; do
  new="${mapping[$old]}"
  old_escaped=$(printf '%s' "$old" | sed 's/[.[\*^$()+?{|]/\\&/g')
  new_escaped=$(printf '%s' "$new" | sed 's/[&/\]/\\&/g')
  find . -name "*.md" -exec sed -i "s/($old_escaped)/($new_escaped)/g" {} +
done

for old in "${!mapping[@]}"; do
  new="${mapping[$old]}"
  git mv "$old.md" "$new.md"
done

git rm _Sidebar.md options.json 2>/dev/null
git add -A
git commit -m "Rename pages with reading order and fix internal links"
git push
