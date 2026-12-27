# 32-Bit MIPS Processor (Single-Cycle to Out-of-Order + SIMD)

![HDL](https://img.shields.io/badge/HDL-Verilog-blue.svg)
![Simulation](https://img.shields.io/badge/Simulation-Icarus%20Verilog%20%7C%20GTKWave-orange.svg)
![Synthesis](https://img.shields.io/badge/Synthesis-Yosys%20%7C%20Sky130-purple.svg)

A learning-focused 32-bit MIPS-style processor written in Verilog. Rather than starting with an out-of-order design from scratch, the repository records the step-by-step evolution from a simple single-cycle datapath in March 2025 to a single-issue Tomasulo-style out-of-order core with branch prediction, a cache, packed SIMD arithmetic, and self-checking testbenches by December 2026.

---

## Project Evolution

```
[V1: Single-Cycle] ──> [V2: 5-Stage Pipeline] ──> [V3: Forwarding & Stalls]
                                                          │
[V6: SIMD + Cache + DV] <── [V5: OoO (Tomasulo + ROB)] <── [V4: 2-Bit BHT/BTB]
```

| Stage | Timeframe | What Was Added | Main Files (in `rtl/` unless noted) |
| :--- | :--- | :--- | :--- |
| **V1** | Mar 2025 | Basic single-cycle datapath, controller, and jump support | `pc.v`, `alu_behaviour.v`, `alu_decoder.v`, `main_decoder.v`, `reg_file.v` |
| **V2** | Mar 2025 | Split into a 5-stage in-order pipeline (`IF`, `ID`, `EX`, `MEM`, `WB`) | `if_id.v`, `id_ex.v`, `ex_mem.v`, `mem_wb.v` |
| **V3** | Apr–May 2025 | Data forwarding and load-use stall handling | `fwd_unit.v`, `stall_unit.v` |
| **V4** | Jan 2026 | Branch prediction (`bht.v`), schematics/visuals (`viz/`), and an initial OpenLane run | `bht.v`, `bu.v`, `budecoder.v`, `jdecoder.v`, `viz/`, `metrics.csv` |
| **V5** | Apr–Sep 2026 | Single-issue Tomasulo out-of-order core with instruction queue, reservation stations, ROB, load/store buffers, and a shared CDB arbiter | `top.v`, `intruction_queue.v`, `issue_logic.v`, `reservation_station.v`, `rob.v`, `lb.v`, `sb.v`, `cdb_arb.v` |
| **V6** | Oct–Dec 2026 | 2-way cache (`dm_cache.v`), SDC constraints, packed 8-bit/16-bit SIMD add/sub units, bug fixes, and self-checking testbenches | `dm_cache.v`, `constraints/constraints.sdc`, `simd_decoder.v`, `simd_issue.v`, `addb.v`, `addh.v`, `subb.v`, `subh.v`, `sim/tb_top.v`, `sim/tb_simd.v` |

The active `top.v` only wires up the **V5/V6 out-of-order core**. Earlier V1–V4 pipeline and single-cycle files are kept in `rtl/` to preserve the history of the project.

---

## Earlier Design: 5-Stage In-Order Pipeline (V2–V4)

Before moving to out-of-order execution, the core was built as a classic 5-stage pipeline with forwarding and stall logic:

```mermaid
graph LR
    subgraph IF ["1. Instruction Fetch (IF)"]
        PC["Program Counter"] --> IMEM["Instruction Memory"]
        BHT["2-Bit BHT / BTB"] -. "Predicted Target" .-> PC
    end

    subgraph ID ["2. Instruction Decode (ID)"]
        IMEM --> IF_ID["IF/ID Register"]
        IF_ID --> CTRL["Main & ALU Decoder"]
        IF_ID --> RF["32x32 Register File"]
    end

    subgraph EX ["3. Execution (EX)"]
        CTRL --> ID_EX["ID/EX Register"]
        RF --> ID_EX
        ID_EX --> FWD["Forwarding & Stall Unit"]
        FWD --> ALU["32-bit ALU"]
        ALU --> BR_EVAL["Branch Evaluation"]
    end

    subgraph MEM ["4. Memory Access (MEM)"]
        ALU --> EX_MEM["EX/MEM Register"]
        EX_MEM --> DMEM["Data Memory"]
    end

    subgraph WB ["5. Write-Back (WB)"]
        DMEM --> MEM_WB["MEM/WB Register"]
        EX_MEM --> MEM_WB
        MEM_WB --> RF
    end
```

---

## Current Core: Out-of-Order Execution (V5–V6)

The current `top.v` is a **single-issue, single-commit** out-of-order core:
- Fetches **1 instruction/cycle** from a 16-instruction ROM (`ins_mem.v`) into an 8-entry FIFO (`intruction_queue.v`).
- Issues and renames **1 instruction/cycle** using a 4-bit tag per register inside `reg_file.v` (`qi[0:31]`).
- Dispatches into 6 instances of a 9-entry `reservation_station.v` (`Add`, `Load`, `Store`, `Branch`, `SIMD Add`, `SIMD Sub`).
- Arbitrates **1 result/cycle** onto a single 36-bit Common Data Bus (`cdb_arb.v`) with fixed priority: `ld > add > br > addb > addh > subb > subh`.
- Commits **1 entry/cycle** in order from a 15-entry circular Reorder Buffer (`rob.v`).

```mermaid
graph TD
    FETCH["Instruction Fetch (ins_mem)"] --> IQ["Instruction Queue (8-entry FIFO)"]
    IQ --> ISSUE["Control & Issue Logic"]
    ISSUE --> RF["Register File + RAT Tags (reg_file)"]
    ISSUE --> ROB["Reorder Buffer (15 entries)"]
    ISSUE --> RS_ADD["Add RS"]
    ISSUE --> RS_MEM["Load / Store RS"]
    ISSUE --> RS_BR["Branch RS"]
    ISSUE --> RS_SIMD["SIMD Add / Sub RS"]

    RS_ADD --> ALU["Integer Adder (int_add)"]
    RS_MEM --> LSB["Load / Store Buffers (lb, sb)"]
    LSB --> CACHE["2-Way Cache (dm_cache)"]
    RS_BR --> BU["Branch Unit (bu)"]
    RS_SIMD --> SIMD["Packed Units (addb, addh, subb, subh)"]

    ALU --> CDB["CDB Arbiter (36-bit, single bus)"]
    LSB --> CDB
    BU --> CDB
    SIMD --> CDB

    CDB --> RS_ADD
    CDB --> RS_MEM
    CDB --> RS_BR
    CDB --> RS_SIMD
    CDB --> ROB

    ROB --> RF
    ROB --> LSB
```

### Branch Prediction (`bht.v`, `bu.v`)

`bht.v` combines a **16-entry** 2-bit saturating counter table (BHT) and a 32-bit target table (BTB). Each entry uses a 27-bit tag, a valid bit, and a 2-bit state initialized to `00` (Strongly Not Taken), replaced in round-robin order:

```
          Taken (1)                     Taken (1)
       ┌──────────────┐              ┌──────────────┐
       │              ▼              │              ▼
    ┌─────┐        ┌─────┐        ┌─────┐        ┌─────┐
    │ 00  │        │ 01  │        │ 10  │        │ 11  │
    │ SN  │        │ WN  │        │ WT  │        │ ST  │
    └─────┘        └─────┘        └─────┘        └─────┘
       ▲              │              ▲              │
       └──────────────┘              └──────────────┘
         Not Taken (0)                 Not Taken (0)
```

`bu.v` evaluates `beq` and `bne`. When a branch reaches the head of the ROB and turns out to be mispredicted, the ROB triggers a flush of the queue, reservation stations, and younger entries, and redirects the PC to the recovery address.

### Load & Store Buffers (`lb.v`, `sb.v`)

Both are **7-entry** buffers for **32-bit word** memory operations (not byte loads/stores):
- `lb.v` holds pending load addresses and supports forwarding when a load address matches an active store address in `sb.v`.
- `sb.v` buffers pending stores and only releases them to memory/cache after the matching ROB entry commits.

### Packed SIMD Arithmetic (V6)

To try out basic data-level parallelism, the core adds 4 combinational packed arithmetic units that split a 32-bit register into independent lanes (no carry across lane boundaries):

```
4x 8-Bit Packed Mode (addb, subb):
┌──────────────┬──────────────┬──────────────┬──────────────┐
│  Byte 3      │  Byte 2      │  Byte 1      │  Byte 0      │
│  [31:24]     │  [23:16]     │  [15:8]      │  [7:0]       │
└──────────────┴──────────────┴──────────────┴──────────────┘

2x 16-Bit Packed Mode (addh, subh):
┌─────────────────────────────┬─────────────────────────────┐
│  Half-Word 1                │  Half-Word 0                │
│  [31:16]                    │  [15:0]                     │
└─────────────────────────────┴─────────────────────────────┘
```

`simd_decoder.v` checks `ins[31:25]` for four encodings:
- `7'd66` → `addb.v` (4× 8-bit add)
- `7'd64` → `addh.v` (2× 16-bit add)
- `7'd98` → `subb.v` (4× 8-bit subtract)
- `7'd96` → `subh.v` (2× 16-bit subtract)

`simd_issue.v`, `packed_logic.v`, `dmux_32.v`, and `f_dmux.v` route operands and tags between the SIMD reservation stations (`r5`, `r6`) and these four units.

### Cache (`dm_cache.v`)

Despite the filename `dm_cache.v`, the module currently implements a **2-way set-associative, write-back, write-allocate cache** with **1,024 sets** and **1× 32-bit word per line** (8 KB total data), using a 1-bit LRU, valid bits, and dirty bits per way:

```
32-Bit Word Address Breakdown:
┌───────────────────────────────────────┬───────────────────┐
│                 TAG                   │       INDEX       │
│               [31:10]                 │       [9:0]       │
└───────────────────────────────────────┴───────────────────┘
```

There are no byte/word offset bits in the cache index logic.

---

## Repository Structure

```
Mips_32_processor/
├── rtl/                     # 52 Verilog files (active OoO+SIMD core + earlier V1–V4 files)
├── sim/
│   ├── tb_top.v             # 80-cycle self-checking testbench for top.v (16 checks)
│   ├── tb_simd.v            # Standalone 8-vector SIMD testbench
│   ├── uut.v                # Older testbench from an earlier top-level port list
│   └── *.vcd / *.vvp / *.png
├── synth/
│   ├── synth.ys             # Yosys script targeting Sky130 standard cells
│   └── *.v                  # Generated gate-level netlists
├── constraints/
│   └── constraints.sdc      # Timing constraints (10 ns clock target, 2 ns I/O delays)
├── viz/                     # RTL schematic PDF and layout/module screenshots
├── manufacturability.rpt    # OpenLane DRC/LVS summary (Jan 2026 run)
├── metrics.csv              # OpenLane metrics (Jan 2026 run)
└── README.md
```

---

## Simulation & Synthesis

### Prerequisites
- `iverilog` (Icarus Verilog)
- `gtkwave`
- `yosys` (optional, for synthesis with a local Sky130 PDK)

### Run the Testbenches

```bash
# 1. Full core self-checking testbench (16 checks over 80 cycles)
iverilog -o sim/top_sim.vvp rtl/*.v sim/tb_top.v
vvp sim/top_sim.vvp
gtkwave sim/top_wave.vcd

# 2. Standalone SIMD testbench (8 packed-vector checks)
iverilog -o sim/simd_sim.vvp rtl/addb.v rtl/addh.v rtl/subb.v rtl/subh.v sim/tb_simd.v
vvp sim/simd_sim.vvp
gtkwave sim/simd_wave.vcd
```

`sim/tb_top.v` checks the 16-instruction program in `ins_mem.v`, covering RAW `add`, `lw` + dependent `add`, a `beq` misprediction flush and redirect, all four SIMD ops, `sw` writeback to `main_mem[0]`, and flags confirming mispredict recovery and memory write occurred.

### Synthesis Flow (Yosys)

```
rtl/*.v ──> Yosys (synth/synth.ys) ──> synth/top_gate2.v (Sky130 netlist)
```

```bash
# Requires Sky130 liberty file at the path configured in synth/synth.ys
yosys synth/synth.ys
```

---

## Physical Design Notes (OpenLane)

The checked-in `manufacturability.rpt` and `metrics.csv` are from an earlier OpenLane run (`RUN_2026.01.19_20.50.40`, before the OoO, cache, and SIMD additions). Recorded results from that run:
- **Cell count:** 9,792
- **Die area:** 0.1383 mm² (62.73% utilization)
- **DRC / LVS:** 0 Magic DRC violations, LVS clean (12,749 nets)
- **Timing:** `flow failed` against the 10 ns target (`critical_path_ns = 67.96`, `wns = -137.01 ns`, `spef_wns = -204.86 ns`; suggested period ~214.86 ns / ~4.65 MHz).

No GDSII files are stored in the repository.

---

## Current Limitations & Known Quirks

- **Unwired scalar ops:** `controlunit.v` and `issue_logic.v` decode `subr`, `mulr`, and `divr`, but `top.v` does not instantiate a scalar subtractor, multiplier, or divider reservation station or functional unit.
- **Unused legacy files:** Earlier V1–V4 files (`alu_behaviour.v`, `if_id.v`, `id_ex.v`, `ex_mem.v`, `mem_wb.v`, `fwd_unit.v`, `stall_unit.v`, etc.), `im_rs.v`, `br_rs.v`, and the empty stub `processor_die.v` remain in `rtl/` and are not instantiated by `top.v`.
- **Cache quirks:** `dm_cache.v` has unused `wm`/`rm` inputs, asserts `inval` only on way-1 write hits, and scans all 1,024 sets for dirty entries in a `for` loop on every non-reset cycle.
- **Fixed test program:** `ins_mem.v` is a hardcoded 16-instruction ROM tailored to `sim/tb_top.v`.

---

## Author

**Shaurya** — [@shausindustries](https://github.com/shausindustries)
