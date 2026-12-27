# hashtbl_model.ml

## Function
Checks `Hashtbl` against `Map`, which has its own target.

## Interface
One target per `let%expect_test`; also run by `@fuzz/runtest`.

## Implementation
The table starts at size 1 so that short inputs already make it grow.

## Assertions
- The invariant is checked after every operation.
