# fdeque_model.ml

## Function
Checks `Fdeque` against a list.

## Interface
One target per `let%expect_test`; also run by `@fuzz/runtest`.

## Implementation
Both ends are peeked after every step, because the front/back lists rebalance lazily.

## Assertions
- The model must not use `Fdeque`.
