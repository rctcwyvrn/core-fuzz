# janestreet.nix

## Function
Builds the Jane Street packages Core depends on at the version of this tree, since nixpkgs
only has v0.17.

## Interface
Takes `ocamlPackages` and returns it with those packages replaced.
- `instrumented`: packages to build with `-afl-instrument`.
- `patches`: package name to list of patches.

## Implementation
Sources, hashes and dependencies come from `janestreet-lock.json`. The two patches:
- `splittable_random.patch` adds `of_bytes`, a state that draws from fuzzer input.
  - After the input runs out it continues from a *fixed* seed. Seeding from the input would
    make every mutation change all later draws, which stopped the fuzzer making progress.
  - `split` returns a pseudo-random state, because generated functions copy theirs on each
    call and must be deterministic.
  - Ranges use as few bytes as they need, and floats two, since generators make most choices
    with floats.
  - `detach` gives bookkeeping draws a separate state.
- `base_quickcheck.patch` adds `Fuzz_hook` and calls it from `Test.run` and
  `Test.with_sample`. `Test.result` is not hooked. List generators `detach` the distribution
  of sizes, so that a list's length does not move its elements within the input.

## Assertions
- Without the hook, and without `of_bytes`, patched packages behave exactly like the
  originals.
- `base_quickcheck` and `splittable_random` are never in `instrumented`.
