# Fuzzing Core

Runs Core's quickcheck tests under libFuzzer. libFuzzer mutates the bytes that the
quickcheck generators draw their randomness from, guided by coverage counters in Core and
Base.

    nix-shell
    dune build --profile fuzz ./fuzz
    F=_build/default/fuzz/bin/core_fuzz.exe
    $F --list
    mkdir -p /tmp/corpus
    $F --target=core_fuzz_suite:map_model.ml:37 -max_total_time=60 /tmp/corpus

Anything after `--target` goes to libFuzzer: `-jobs`, `-merge=1`, `-minimize_crash=1`,
`-timeout` and so on. Without a time limit it runs until it finds a failure.

A failure prints the quickcheck error, with the input already shrunk, and saves the bytes
to `crash-<hash>` in the current directory. To replay it, pass that file instead of a
corpus directory.

The build must use `--profile fuzz`; other profiles skip this directory and add no
counters. `dune build --profile fuzz @fuzz/runtest` runs the suite as ordinary tests.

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
