# DDR3 HTOL RTL Completion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Complete the missing synthesizable RTL modules around the existing DDR3 HTOL top-level design while keeping the Vivado MIG controllers as already-generated IP instances.

**Architecture:** Add four focused Verilog modules that match the existing top-level wiring: a parser for UART frames, a dispatcher for chip selection and reply orchestration, a per-chip DDR3 test core for MIG transactions, and a response serializer for UART replies. Preserve one MIG per DDR3 chip and keep protocol semantics aligned with the provided planning documents.

**Tech Stack:** Verilog RTL, Vivado MIG native app interface, existing UART RTL.

---

## File Structure
- Create `rtl/protocol_parser.v`: parse short and long command frames from UART bytes.
- Create `rtl/command_dispatcher.v`: launch one/both test cores, aggregate completion/status, and request responses.
- Create `rtl/chip_test_core.v`: execute DDR3 write/read/loop operations against one MIG app interface and maintain local status/error storage.
- Create `rtl/response_builder.v`: serialize fixed and variable-length protocol replies.
- Keep `rtl/ddr3_htol_top.v` structurally unchanged except for any small parameter/interface alignment fixes required by the new modules.

### Task 1: Add protocol parser

**Files:**
- Create: `D:\work\DDR3_TEST\rtl\protocol_parser.v`

- [ ] **Step 1: Define parser interface and command-frame constants**
- [ ] **Step 2: Implement state machine for `EB 90` detection, short-frame parsing, long-frame parsing, and board filtering**
- [ ] **Step 3: Hold decoded command fields stable while `cmd_valid` is asserted until `cmd_ready` accepts them**
- [ ] **Step 4: Review parsed byte ordering against the spec: big-endian `addr/len/pattern/times`**

### Task 2: Add response builder

**Files:**
- Create: `D:\work\DDR3_TEST\rtl\response_builder.v`

- [ ] **Step 1: Define request and UART byte-stream interfaces**
- [ ] **Step 2: Implement fixed response sequencing for `0xFF`, `0x02`, `0x06`, and `0x07`**
- [ ] **Step 3: Implement `0x03` variable-length response sequencing with FIFO-drain handshake**
- [ ] **Step 4: Ensure one-byte-at-a-time ready/valid behavior toward UART**

### Task 3: Add per-chip test core

**Files:**
- Create: `D:\work\DDR3_TEST\rtl\chip_test_core.v`

- [ ] **Step 1: Define parameters, MIG app interface, and internal status/error storage**
- [ ] **Step 2: Implement command latching, clear behavior, and sequential write/read primitives**
- [ ] **Step 3: Implement byte-wise read comparison, `error_byte_num`, and bounded error FIFO capture for `0x03`**
- [ ] **Step 4: Implement loop behavior for `0x05` and `0x08`, including `times=0` infinite-loop semantics and sticky `error_state`**
- [ ] **Step 5: Verify pattern expansion to `MIG_DATA_WIDTH` and parameterized address shifting**

### Task 4: Add command dispatcher

**Files:**
- Create: `D:\work\DDR3_TEST\rtl\command_dispatcher.v`

- [ ] **Step 1: Define dispatch state, command latching, and selection helpers for `chip=0/1/2`**
- [ ] **Step 2: Implement immediate handling for `0xFF`, `0x06`, and `0x07`**
- [ ] **Step 3: Implement launch/wait/response flow for `0x02` and `0x03`**
- [ ] **Step 4: Implement no-response launch flow for `0x05` and `0x08`**
- [ ] **Step 5: Implement `chip=0` `0x03` dual-response behavior and aggregated `chip=0` status rules**

### Task 5: Integrate and verify

**Files:**
- Modify if needed: `D:\work\DDR3_TEST\rtl\ddr3_htol_top.v`

- [ ] **Step 1: Re-read all instantiated port lists in `ddr3_htol_top.v` and align any mismatches**
- [ ] **Step 2: Run a structural compile/lint-style syntax pass with available local tooling if possible**
- [ ] **Step 3: Manually inspect key corner cases: stop during loops, read-compare dual replies, FIFO drain, and `chip=0` aggregation**
- [ ] **Step 4: Summarize implemented behavior and any remaining assumptions**

## Self-Review
- Spec coverage: every behavior in the approved design maps to one of the five tasks above.
- Placeholder scan: no `TBD`, `TODO`, or unspecified implementation steps remain.
- Type consistency: the planned module names and top-level connections match the existing instantiations in `ddr3_htol_top.v`.
