# driver_stubs.c

## Function
Connects three programs that each expect to own the process: the OCaml runtime,
ppx_inline_test's runner and libFuzzer.

## Interface
- `__wrap_main`: the program's entry point. Handles `--list` and `--target=LIB:FILE:LINE`.
- `core_fuzz_start f`: runs libFuzzer with `f : string -> bool`; does not return.
- `core_fuzz_set_coverage`: sends counter updates to libFuzzer or to a scratch array.
- `core_fuzz_listing`, `core_fuzz_print_target`, `core_fuzz_exit_now`: used by `--list`.
- `libraries`: the libraries `--list` searches.

## Implementation
- ppx_inline_test reads `Sys.argv` during module initialisation, so its arguments have to be
  there before OCaml starts. `--wrap=main` lets us rewrite argv without a second process.
- libFuzzer gets the original argv, because it re-runs itself with it for `-jobs`, `-merge`
  and `-minimize_crash`. It ignores arguments that start with `--`.
- OCaml's instrumentation writes through `caml_afl_area_ptr`. We point that at an array in
  the `__libfuzzer_extra_counters` section, which libFuzzer clears and reads on every run.
- libFuzzer installs signal handlers without `SA_ONSTACK`. OCaml 5 code runs on
  heap-allocated stacks that may be too small for them, so the first run adds the flag. It
  cannot be done earlier: the handlers do not exist yet.
- ppx_expect has redirected stdout and stderr by the time a test body runs;
  `core_fuzz_start` restores stderr from the copy made at startup.
- `--list` forks per library because ppx_inline_test runs one library per process.

## Assertions
- `COUNTERS` equals `INITIAL_AFL_AREA_SIZE` in OCaml's `runtime/afl.c`.
- `caml_afl_area_ptr` is only changed after `caml_setup_afl` has run, i.e. from OCaml code.
- `libraries` matches the libraries with quickcheck tests linked by `bin/dune`.
