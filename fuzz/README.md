# Fuzzing Core

Runs Core's quickcheck tests under libFuzzer. libFuzzer mutates the bytes that the
quickcheck generators draw their randomness from, guided by coverage counters in Core and
Base.

## Usage

Build, from the root of the repository:

    nix-shell fuzz/shell.nix
    dune build --profile fuzz ./fuzz
    F=$PWD/_build/default/fuzz/bin/core_fuzz.exe

Both parts matter. Other profiles skip this directory, and the shell sets `DUNE_WORKSPACE`
to `fuzz/workspace.dune`, which is what adds counters to Core. Without it the fuzzer builds
and runs, but cannot see into Core.

Pick a target and fuzz it, keeping interesting inputs in a corpus directory, which must
exist:

    $F --list
    T=core_fuzz_suite:map_model.ml:37
    mkdir -p /tmp/corpus/map
    $F --target=$T -max_total_time=60 /tmp/corpus/map

Without `-max_total_time` (seconds) or `-runs` it goes on until it finds a failure. A later
run with the same directory continues from what it holds. Use one directory per target.

Everything besides `--target` goes to libFuzzer; `$F --target=$T -help=1` lists its flags.

| To | Run |
| --- | --- |
| use 4 processes | `$F --target=$T -jobs=4 -workers=4 -max_total_time=60 /tmp/corpus/map` |
| report inputs slower than 5 s | add `-timeout=5` |
| replay a failure | `$F --target=$T crash-<hash>` |
| shrink the saved bytes | `$F --target=$T -minimize_crash=1 -max_total_time=60 crash-<hash>` |
| shrink a corpus | `$F --target=$T -merge=1 NEW_DIR /tmp/corpus/map` (`NEW_DIR` must exist) |
| run the suite as ordinary tests | `dune build --profile fuzz @fuzz/runtest` |

With `-jobs`, output goes to `fuzz-<n>.log` in the current directory.

### Reading the output

`ft:` counts the coverage features seen so far and `corp:` the inputs kept. If `ft:` stops
rising early, the target has little left to explore.

A failure prints the quickcheck error, with the input already shrunk, and exits with a
nonzero status. The bytes are saved in the current directory as `crash-<hash>`, or
`timeout-<hash>` for a hang; `-artifact_prefix=DIR/` saves them elsewhere.

## Adding targets

Any `let%test_unit` or `let%expect_test` that calls `Quickcheck.test`, `test_or_error` or
`iter` is a target, in `suite/` or in Core itself. To fuzz another library, add it to
`bin/dune` and to `libraries` in `driver/driver_stubs.c`.

## Things to know

- Only the first quickcheck call in a test is fuzzed.
- `~examples`, `~trials` and `~seed` are ignored. `~sizes` is used: the first input byte
  picks one of the first 256.
- `Quickcheck.test_can_generate` and `test_distinct_values` appear in `--list` but are not
  worth fuzzing: they judge a whole sample and stop early once satisfied, which is reported
  as a crash. The same goes for any `iter` that is left early through `with_return`.
- Expect-test output is not compared.
- Targets are named by line number, so they move when the file is edited.
- Coverage is OCaml's `-afl-instrument`: function entries and also branches. C stubs have
  no counters.
- Saved inputs mean something only to the same generators; changing one changes what its old
  corpus decodes to.
