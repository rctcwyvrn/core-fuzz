# map_model.ml

## Function
Checks `Map` against a sorted association list, covering the balanced-tree operations: set, remove, split, append, merge_skewed and filter_keys.

## Interface
One target per `let%expect_test`; also run by `@fuzz/runtest`.

## Implementation
`Map.invariants` is checked after every operation, so a failure points at the operation that broke the tree.

## Assertions
- The model must not use `Map`.
