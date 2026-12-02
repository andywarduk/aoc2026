# Advent of Code 2026 (Zig)

Requires Zig 0.17.1 (`brew install zig`).

| Command | Purpose |
| --- | --- |
| `./NewDay.sh N` | Create `dayNN/main.zig` from `template/main.zig` |
| `./GetInput.sh N` | Download `inputs/dayNN.txt` (needs session cookie in `token.txt`) |
| `./Run.sh N` | Build and run day N (debug) |
| `./Test.sh N` | Run day N's tests |
| `./TestAll.sh` | Run all tests |
| `./RunRel.sh N` | ReleaseFast build, timed run, stats written to `stats/` |
| `./RunRelAll.sh` | `RunRel.sh` for every existing day |

Days are discovered automatically by `build.zig` - no registration needed.
Direct equivalents: `zig build dayNN`, `zig build test-dayNN`, `zig build test`.

Shared helpers live in `aoc/` (`aoc.input.read`, `aoc.input.lines`,
`aoc.input.parseLines`, `aoc.input.firstLine`, `aoc.printAnswers`).
