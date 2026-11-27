Part 3 experiment files
- hw_add_variants/   part1_hw.s, part2_hw.s : Hussein's code with every do_add call replaced by add/addi (+ sltu for the overflow flag)
- gui_check/         4 ready-to-run 32x32 programs (matrix pinned at 0x10000) + EXPECTED_32x32_base_cache.csv
- data/              all 96 runs per layout (software/hardware add x Part1/2 x 6 sizes x 4 data caches)
- scripts/           generator + runner used with qtrvsim_cli (paths are hard-coded to my sandbox; included for transparency)
Metric: total = pipeline cycles + i-cache stalled cycles + d-cache stalled cycles (simulator's cycle counter alone ignores cache misses).
Machine: pipelined, forwarding hazard unit, branch predictor always-not-taken, i$ and d$ 1KiB direct-mapped 16B blocks, d$ write-through/no-allocate (QtRVSim default).
