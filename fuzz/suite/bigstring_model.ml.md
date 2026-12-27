# bigstring_model.ml

## Function
Checks `Bigstring` blit, sub and find, which are C stubs, against `Bytes` and `String`.

## Interface
One target per `let%expect_test`; also run by `@fuzz/runtest`.

## Implementation
Positions are wrapped into range; otherwise nearly every input would only test the bounds check. The stubs have no counters, so guidance here is weak.

## Assertions
- `clamp` always yields ranges that are valid in both strings.
