# driver.ml, driver.mli

## Function
Takes over quickcheck tests, through the `Fuzz_hook` that our base_quickcheck patch adds,
and gives them to libFuzzer.

## Interface
- Linking the module installs the hook.
- `finish`: the last thing the executable calls. Never returns.

## Implementation
- `prepare bytes` generates the input, and the closure it returns runs the property. Coverage
  is on only for the second part, so the fuzzer is not rewarded for exploring generators.
- Any exception, including one from a generator or `Stack_overflow`, is a failure. The
  shrunk error is printed here; the C side then aborts so that libFuzzer saves the input.
- `finish` leaves with `_exit`: a normal exit would have ppx_expect check the output of tests
  that were cut short.
- `list_current_test` takes the library name from the argv built by `__wrap_main`.

## Assertions
- Initialised before any test module: first in `libraries` in `bin/dune`.
- The driver itself is not built with `-afl-instrument`.
