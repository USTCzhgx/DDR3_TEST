# DDR3 HTOL RTL Completion Design

## Goal
Complete the missing RTL around the existing `ddr3_htol_top` so the design is synthesizable and functionally close to the planning documents, while treating the two Vivado MIG controllers as already-generated IP blocks that are only instantiated at top level.

## Scope
In scope:
- Complete `protocol_parser`, `command_dispatcher`, `chip_test_core`, and `response_builder`.
- Support commands `0xFF`, `0x02`, `0x03`, `0x05`, `0x06`, `0x07`, and `0x08`.
- Keep both DDR3 chips independently testable and support `chip=0` broadcast behavior.

Out of scope:
- PCB, power, socket, and other hardware design.
- Rebuilding or modifying the MIG IP itself.
- Checksum validation, because the current protocol marks CKSM as unused.

## Architecture
The design follows the decomposition already implied by `ddr3_htol_top.v`:
1. `protocol_parser` converts UART byte streams into decoded commands.
2. `command_dispatcher` selects one or both DDR3 test cores, handles command priority, and requests protocol responses.
3. `chip_test_core` performs DDR3 write, read-compare, looped read-compare, and looped write/read operations against one MIG app interface.
4. `response_builder` serializes reply packets back to UART.

The two MIG IPs remain independent. `ddr3_htol_top` already instantiates one MIG per DDR3 chip and connects each MIG app interface to its own `chip_test_core`.

## Protocol Decisions
- Frame head is `EB 90`; response head is `FC 90`.
- `flag=0` or `flag=BOARD_ID` is accepted; other board IDs are ignored.
- `chip=1` selects DDR3_0, `chip=2` selects DDR3_1, `chip=0` selects both.
- `0xFF`, `0x06`, and `0x07` use the short frame shape.
- `0x02`, `0x03`, `0x05`, and `0x08` use the long frame shape.
- Multi-byte fields are parsed big-endian, matching the planning documents.
- `chip=0` with `0x03` returns two frames, one with `chip=1` and one with `chip=2`, to keep error detail unambiguous.
- `chip=0` with `0x06` returns the smaller of the two cycle counters.
- `chip=0` with `0x07` returns the OR of both error states.

## Module Behavior
### `protocol_parser`
- Recognizes valid headers and reconstructs complete packets from UART bytes.
- Emits one decoded command at a time using a ready/valid handshake.
- Stores `flag`, `chip`, `cmd`, `addr`, `len`, `pattern`, `times`, and `cksm`.
- Ignores commands for other boards.
- Does not validate CKSM.

### `command_dispatcher`
- Starts one or both test cores depending on `chip`.
- Gives `0xFF` stop/reset behavior highest priority by issuing clear pulses to both relevant cores and returning an immediate acknowledgment.
- Waits for selected cores to finish before acknowledging `0x02`.
- For `0x03`, waits for completion and asks `response_builder` to emit one or two response frames depending on chip selection.
- Does not actively respond to `0x05` or `0x08`.
- Immediately answers `0x06` and `0x07` from live status.

### `chip_test_core`
- Owns one MIG app interface.
- Supports:
  - `0x02`: sequential write
  - `0x03`: sequential read + byte comparison + error FIFO capture
  - `0x05`: looped read + byte comparison
  - `0x08`: looped write/read using alternating `pattern` and `~pattern`
- Expands the 32-bit protocol `pattern` across `MIG_DATA_WIDTH`.
- Compares read data byte by byte.
- Tracks:
  - `busy`
  - `error_state`
  - `cycle_times`
  - `error_byte_num`
- For non-looped read-compare only, records limited `{addr[31:0], error_data[7:0]}` entries in an internal FIFO.
- Continues counting true error bytes even after FIFO capacity is exhausted.
- Interprets `times=0` as infinite looping until clear.
- Uses a parameterized `ADDR_SHIFT`, default `0`, so protocol address units can later be mapped to MIG addressing without restructuring the design.

### `response_builder`
- Emits fixed-length responses for `0xFF`, `0x02`, `0x06`, and `0x07`.
- Emits variable-length `0x03` responses by sending the header and `error_byte_num`, then draining zero or more 5-byte FIFO entries.
- Uses ready/valid flow control toward UART.

## State Handling
- `0xFF` is the logical soft reset for test behavior. It clears running loop tests, busy state, cycle counts, sticky error state, and stored error details without resetting MIG itself.
- `error_state` is sticky across loop tests until cleared by `0xFF`.
- `cycle_times` increments after one full loop completes.
- `times>0` stops a loop when the target count is reached; `times=0` means run indefinitely.

## Addressing Assumption
Until the host-side convention is finalized, protocol `addr` and `len` are treated as logical test-address units rather than byte addresses. The implementation keeps `ADDR_SHIFT` parameterized, defaulting to zero, so the address mapping can be adjusted later with a parameter change instead of a logic rewrite.

## Verification Plan
- Structural checks: all modules compile together with the existing top-level wiring.
- Protocol checks: short and long frame parsing, board filtering, and response formatting.
- Functional checks: per-chip and broadcast command dispatch, loop-stop behavior, status aggregation, error FIFO draining, and no-response behavior for loop commands.
- MIG-side checks: sequential command/address generation, write-data expansion, read comparison, and loop counting.
