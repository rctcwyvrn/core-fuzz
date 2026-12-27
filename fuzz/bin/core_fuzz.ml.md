# core_fuzz.ml

## Function
The fuzzer executable. Everything happens while its libraries initialise: tests register and
run, and the requested one starts libFuzzer.

## Interface
Command line: see `../README.md`.

## Implementation
Reaching this module means that no fuzzing happened, so it only calls `Driver.finish`.

## Assertions
- `dune` lists `core_fuzz_driver` first and links with `-linkall` and `--wrap=main`.
