# Part 3: Performance Analysis

This document answers the four questions in Part 3. Each answer gives the short version first, then the reasoning, then **where to look** in this repo for the underlying data or code.

> **Link note:** links assume this file sits in a `part3/` folder next to `data/`, `hw_add_variants/`, `gui_check/` and `scripts/`, and that the original code is in `../src/`. If your folders are named differently, edit the links.

## How we measured

- **Machine (QtRVSim, command-line build):** pipelined, forwarding hazard unit, branch predictor *always not taken*; instruction and data caches both direct-mapped, 16-byte blocks, 64 blocks (1 KiB); data cache write policy *write-through, no-allocate* (the simulator's default).
- **Test inputs:** square matrices 8, 16, 32, 64, 128 and 256. Every program was given the same matrix per size (values 0 to 100) and its output was checked against a Python reference. All runs were correct.
- **Metric:** `total time = pipeline cycles + instruction-cache stall cycles + data-cache stall cycles`. The simulator's own `cycles` counter does not change with cache size or memory speed, so using it alone would hide every cache effect.
- **Speedup** of Part 2 over Part 1 = `time(Part 1) / time(Part 2)`. Above 1 means Part 2 is faster.
- **Memory layout:** the matrix is pinned at address 0x10000 and `sum[]` is placed right after it (as the C declarations imply). See "Layout sensitivity" below for why this matters.

**Data:** [`data/results_original_layout.csv`](data/results_original_layout.csv) has all 96 runs (6 sizes × Part 1/2 × software/hardware add × 4 data-cache setups). [`data/results_padded_layout.csv`](data/results_padded_layout.csv) repeats sizes 32 to 256 with `sum[]` shifted by 64 bytes.

---

## Question 1: Parts 1 vs 2 with software add. Does one do better, and why?

**Answer: neither wins clearly. Part 1 is slightly faster at most sizes; they tie at 32x32.**

| Size | 8 | 16 | 32 | 64 | 128 | 256 |
|---|---|---|---|---|---|---|
| Speedup of Part 2 over Part 1 | 0.89 | 0.85 | 1.00 | 0.97 | 0.93 | 0.88 |

**Why:**
- Part 2 walks memory in row order, so it has fewer data-cache misses (at 32x32: 628 vs 1,309).
- But Part 2 calls the software adder 4 times per inner iteration (`sum+value`, `p+4`, `q+4`, `k+1`) against Part 1's 3. Software add is so slow that this costs Part 2 about 25% more pipeline cycles (131,431 vs 104,577 at 32x32).
- At 32x32 the two effects cancel (162,155 vs 161,716 total). At 8 and 16 the matrix almost fits in the cache, so Part 2's locality advantage is small and the extra instructions win. At 256x256 the two programs have almost the same number of misses (196,877 vs 196,620) because of cache-set conflicts (see "Layout sensitivity").

**More context:** the code is in [`../src/part1.s`](../src/part1.s) and [`../src/part2.s`](../src/part2.s). Filter the CSV to `add = sw`, `cache = base_1KiB`.

---

## Question 2: Replace software add with the `add` instruction. Do conclusions change, and why?

**Answer: yes. With hardware add, Part 2 becomes clearly faster at medium sizes.**

| Size | 8 | 16 | 32 | 64 | 128 | 256 |
|---|---|---|---|---|---|---|
| Speedup of Part 2 over Part 1 | 1.03 | 1.00 | 1.57 | 1.41 | 1.20 | 0.99 |

**Why:**
- Hardware add removes most of the instructions: pipeline cycles at 32x32 fall from 104,577 to 14,873 (Part 1) and from 131,431 to 15,798 (Part 2), roughly 7x and 8x.
- With the instruction cost gone, waiting for memory dominates (about 79% of Part 1's time at 32x32). Memory behavior is where Part 2 is better, so its advantage now shows: total time 45,883 vs 72,211.
- The 256x256 tie comes from cache-set conflicts, not from Part 2 being worse. When `sum[]` is moved off the colliding addresses, Part 2's advantage at 256x256 returns (1.43x).

**More context:** the hardware versions are [`hw_add_variants/part1_hw.s`](hw_add_variants/part1_hw.s) and [`hw_add_variants/part2_hw.s`](hw_add_variants/part2_hw.s). Every `do_add` call is replaced by `add`/`addi`, and `sltu` computes the overflow flag. Filter the CSV to `add = hw`, `cache = base_1KiB`.

---

## Question 3: Repeat with 4x the data cache. Do conclusions change? Does one parameter help more?

Three 4 KiB data caches were tested: **4x block size** (64 sets × 64-byte blocks), **4x number of blocks** (256 sets × 16-byte blocks), and **2x both** (128 sets × 32-byte blocks).

**Speedup of Part 2 over Part 1 under each cache** (above 1 = Part 2 faster):

| Add | Size | Baseline | 4x block size | 4x blocks | 2x both |
|---|---|---|---|---|---|
| software | 8 | 0.89 | 0.89 | 0.89 | 0.89 |
| software | 16 | 0.85 | 0.85 | 0.85 | 0.85 |
| software | 32 | 1.00 | 0.84 | 0.83 | 0.83 |
| software | 64 | 0.97 | 1.68 | 1.01 | 1.25 |
| software | 128 | 0.93 | 1.55 | 0.99 | 1.20 |
| software | 256 | 0.88 | 1.37 | 0.97 | 1.13 |
| hardware | 8 | 1.03 | 1.03 | 1.03 | 1.03 |
| hardware | 16 | 1.00 | 1.00 | 1.00 | 1.00 |
| hardware | 32 | 1.57 | 0.99 | 0.99 | 0.99 |
| hardware | 64 | 1.41 | 3.54 | 1.70 | 2.46 |
| hardware | 128 | 1.20 | 2.74 | 1.58 | 2.12 |
| hardware | 256 | 0.99 | 1.97 | 1.41 | 1.70 |

**Speedup of each cache vs. the 1 KiB baseline** (each program against itself, hardware add, sizes 64 to 256):

| Program | 4x block size | 4x blocks | 2x both |
|---|---|---|---|
| Part 1 | 0.38 to 0.47 (slower) | 1.12 to 1.45 | 0.68 to 0.86 (slower) |
| Part 2 | 0.94 to 0.97 (slightly slower) | 1.35 to 2.05 | 1.19 to 1.47 |

**Answer:** the conclusions change in one respect and hold in another.
- *What changes:* with software add, a cache with bigger blocks (4x block size or 2x both) turns the near-tie into a clear Part 2 win at sizes 64 and up (1.1x to 1.7x), because Part 1 gets slower while Part 2 does not. Quadrupling only the number of blocks leaves them near a tie (0.97 to 1.01x).
- *What holds:* hardware add is still the bigger lever, and Part 2 is still better with it.
- *Which parameter helps more:* **quadrupling the number of blocks is the safer and generally better choice.** It never made either program slower and helped Part 2 by up to 2.05x. **Quadrupling the block size is risky.** It makes Part 1 about 2 to 3x slower, and in the adjacent layout it also slightly hurts Part 2.

**Why:**
- *Block size hurts Part 1* because it walks down a column. Each access lands in a different block, so a 64-byte block fetch uses one of its 16 words. The miss count stays the same (65,677 vs 65,579 at 256x256 in the padded layout) while each miss costs more, so data-cache stall time rises from 3.2M to 11.1M cycles.
- *More blocks help* because they give more sets for conflicting addresses to spread over, which reduces the collisions described below.
- *Tiny matrices (8, 16)* fit in the baseline cache, so no cache change matters (0.93 to 1.12x at most).

**Caveat:** this result depends on array placement (next section). In the padded layout, 4x block size does help Part 2 (misses fall about 6x at 256x256) but only by 1.05 to 1.20x, and 4x blocks no longer helps Part 1 at all (1.00x). The ranking "more blocks is the safe choice; bigger blocks are a gamble" holds in both layouts.

**More context:** filter the CSV by `cache` (`base_1KiB`, `4x_blocksize`, `4x_numblocks`, `2x_both`).

---

## Question 4: Hardware addition or 4x data cache?

**Answer: implement addition in hardware.**

Speedup over the baseline (software add, 1 KiB data cache), best of the three 4x caches vs hardware add alone:

| Program | Size | Best 4x cache only | Hardware add only |
|---|---|---|---|
| Part 1 | 8 | 1.00x | 2.81x |
| Part 1 | 16 | 1.04x | 3.05x |
| Part 1 | 32 | 1.27x | 2.25x |
| Part 1 | 64 | 1.05x | 2.17x |
| Part 1 | 128 | 1.11x | 2.02x |
| Part 1 | 256 | 1.20x | 1.81x |
| Part 2 | 8 | 1.00x | 3.25x |
| Part 2 | 16 | 1.03x | 3.59x |
| Part 2 | 32 | 1.05x | 3.52x |
| Part 2 | 64 | 1.09x | 3.14x |
| Part 2 | 128 | 1.18x | 2.60x |
| Part 2 | 256 | 1.33x | 2.05x |

**Why:**
- Hardware add won at every size and in both programs, by roughly 1.5x to 3.5x more than the best cache.
- Software addition makes every addition (even `k++` and pointer increments) cost dozens of instructions. A cache cannot reduce instruction count.
- Doing both gives the best result (about 4.2x for Part 2), but the adder alone captures most of the benefit.
- *Cost (not measured):* a hardware adder is a very small circuit compared with 3 KiB of extra cache memory. This only strengthens the recommendation, but we did not measure area or power.

**More context:** compare `add = sw` with `add = hw` at `cache = base_1KiB`, and `add = sw` at the 4x caches.

---

## Layout sensitivity (read before quoting 256x256 numbers)

The base cache is 1 KiB and a 256x256 matrix has 1 KiB rows, so `matrix[i][k]` and `sum[k]` map to the **same cache sets** and evict each other every iteration. This is a real direct-mapped-cache effect, and it mirrors the C code where the arrays are declared back to back. But it depends on where the arrays happen to land. To measure its effect we shifted `sum[]` by 64 bytes and re-ran sizes 32 to 256 ([`data/results_padded_layout.csv`](data/results_padded_layout.csv)). Hardware-add Part 2 over Part 1 at 256x256 changed from 0.99x to 1.43x. The hardware-add conclusion in Question 4 is the same in both layouts (hardware add 2.4x to 4.1x in the padded layout, best cache 1.0x to 1.24x).

## Limitations

- All numbers come from the **command-line** QtRVSim build, not the web GUI. The 32x32 programs in [`gui_check/`](gui_check/) and the expected values in [`gui_check/EXPECTED_32x32_base_cache.csv`](gui_check/EXPECTED_32x32_base_cache.csv) are provided to cross-check.
- `total time` is our own model (cycles plus stalls).
- Switching to write-back lowers data-cache stall time but did not change any ranking in a spot check. A fixed stall floor remains that we did not fully explain.
- Cost of the hardware adder vs. extra cache was reasoned about, not measured.
- Scripts in [`scripts/`](scripts/) have file paths from the author's sandbox and are included for transparency.
