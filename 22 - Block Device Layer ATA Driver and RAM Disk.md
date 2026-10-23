# Block Device Layer: ATA Driver and RAM Disk
Relevant source files
- [src/kernel/drivers/ata.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig)
- [src/kernel/fs/ata_block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig)
- [src/kernel/fs/block_device.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig)
- [src/kernel/fs/ramdisk.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig)
- [src/kernel/inputs/key_event.zig](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/inputs/key_event.zig)

The Block Device Layer provides a hardware-agnostic abstraction for persistent and volatile storage in CadenzaOS. By utilizing a common interface, the CodaFS filesystem can operate interchangeably on physical IDE hard disks or memory-backed RAM disks without modifying its core logic.

## Block Device Interface

The `BlockDevice` struct serves as the primary interface for all storage backends. It enforces sector-aligned access and provides a stable error set (`BlockDeviceError`) to the higher-level filesystem layers [src/kernel/fs/block_device.zig1-12](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L1-L12)

### Interface Definition

The interface defines three critical components for any backend implementation:

1. **Metadata**: `block_size` (typically 512 bytes) and `total_blocks`[src/kernel/fs/block_device.zig20-26](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L20-L26)
2. **Context**: An opaque `ctx` pointer allowing backends to maintain state [src/kernel/fs/block_device.zig30](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L30-L30)
3. **Function Pointers**: `readBlocks` and `writeBlocks` which require buffers to be multiples of the block size [src/kernel/fs/block_device.zig34-40](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L34-L40)

### Data Flow: Filesystem to Hardware

The following diagram illustrates how a filesystem request traverses the abstraction layer to reach physical hardware.

**Storage Abstraction Hierarchy**

Sources: [src/kernel/fs/block_device.zig19-41](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/block_device.zig#L19-L41)[src/kernel/fs/ata_block_device.zig29-51](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L29-L51)[src/kernel/fs/ramdisk.zig52-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L52-L60)

## ATA Driver (PIO Mode)

The `ata.zig` driver implements support for the primary ATA bus using **Programmed I/O (PIO)**. It operates synchronously, using busy-poll loops instead of interrupts to manage data transfers [src/kernel/drivers/ata.zig3-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L3-L13)

### Register Map and Commands

The driver communicates with the disk controller via standard x86 I/O ports [src/kernel/drivers/ata.zig29-36](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L29-L36):

- **0x1F0**: `ATA_DATA` (16-bit data register)
- **0x1F2**: `ATA_SECTOR_COUNT`
- **0x1F3**: `ATA_LBA_LOW`
- **0x1F4**: `ATA_LBA_MID`
- **0x1F5**: `ATA_LBA_HIGH`
- **0x1F6**: `ATA_DRIVE_SELECT` (includes LBA28 bits 24-27)
- **0x1F7**: `ATA_COMMAND` (Write) / `ATA_STATUS` (Read)

Supported commands include `CMD_READ_PIO` (0x20), `CMD_WRITE_PIO` (0x30), and `CMD_FLUSH` (0xE7) [src/kernel/drivers/ata.zig42-44](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L42-L44)

### Implementation Details

- **LBA28 Addressing**: The driver supports 28-bit Logical Block Addressing, limiting disk size to approximately 128 GiB [src/kernel/drivers/ata.zig11](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L11-L11)
- **Status Polling**: Before every operation, the driver polls the status register for `STATUS_BSY` (0x80) and `STATUS_DRQ` (0x08) to ensure the controller is ready for data transfer [src/kernel/drivers/ata.zig50-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L50-L52)
- **Sector Chunking**: `readBlocks` processes requests in chunks of up to 128 sectors to prevent register overflow [src/kernel/drivers/ata.zig108-112](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L108-L112)
- **Write Persistence**: Every `writeBlocks` operation is followed by a `CMD_FLUSH` to ensure the hardware write cache is committed to physical media [src/kernel/drivers/ata.zig146-147](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L146-L147)

Sources: [src/kernel/drivers/ata.zig29-52](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L29-L52)[src/kernel/drivers/ata.zig101-142](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L101-L142)[src/kernel/drivers/ata.zig147-185](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/drivers/ata.zig#L147-L185)

## ATA Block Device Adapter

The `AtaBlockDevice` in `ata_block_device.zig` acts as a translation layer between the raw `ata.zig` driver and the generic `BlockDevice` interface [src/kernel/fs/ata_block_device.zig3-10](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L3-L10)

### Responsibilities

1. **Partition Mapping**: It stores a `partition_start` LBA. This allows the filesystem to treat the start of its partition as LBA 0, while the adapter translates this to the absolute disk LBA [src/kernel/fs/ata_block_device.zig30-32](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L30-L32)
2. **Write Padding**: The ATA hardware requires full 512-byte sector writes. If the filesystem issues a write smaller than `BLOCK_SIZE`, the adapter copies the data into a zeroed `temp_buf` of 512 bytes before dispatching to the driver [src/kernel/fs/ata_block_device.zig83-91](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L83-L91)
3. **Error Normalization**: It catches any driver-level errors and collapses them into the stable `DeviceError.IoError` type [src/kernel/fs/ata_block_device.zig67-68](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L67-L68)

Sources: [src/kernel/fs/ata_block_device.zig29-51](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L29-L51)[src/kernel/fs/ata_block_device.zig60-70](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L60-L70)[src/kernel/fs/ata_block_device.zig78-96](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ata_block_device.zig#L78-L96)

## RAM Disk

The `ramdisk.zig` module provides a high-performance, volatile block device backed by a memory buffer. In CadenzaOS, this is typically used for the CodaFS RAM disk [src/kernel/fs/ramdisk.zig3-5](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L3-L5)

### Dual-Path Write Strategy

The RAM Disk implements a write-through mechanism to ensure that changes made to the volatile memory are persisted to the physical ATA disk [src/kernel/fs/ramdisk.zig8-13](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L8-L13)

1. **Live Workspace**: Writes first update the `buffer` slice in RAM [src/kernel/fs/ramdisk.zig92](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L92-L92)
2. **Persistence**: The write is then mirrored to the physical ATA disk at the `partition_start` (defined by `conf.SB_LBA`) [src/kernel/fs/ramdisk.zig95-97](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L95-L97)

### Memory Layout

The RAM disk is initialized with a pre-allocated byte slice. Reads are performed using `mem.memcpy` directly from this buffer, providing near-instantaneous access compared to PIO-based disk reads [src/kernel/fs/ramdisk.zig68-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L68-L78)

**RAM Disk Internal Structure**

Sources: [src/kernel/fs/ramdisk.zig31-60](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L31-L60)[src/kernel/fs/ramdisk.zig68-78](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L68-L78)[src/kernel/fs/ramdisk.zig83-98](https://github.com/GlenMeehan/CadenzaOS/blob/cd3cb354/src/kernel/fs/ramdisk.zig#L83-L98)