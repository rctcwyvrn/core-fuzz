# span_ns_parse.ml

## Function
Checks that `Time_ns.Span` survives string, sexp and bin_io, and that any string it accepts as a span prints to one that reads back as the same span.

## Interface
One target per `let%expect_test`; also run by `@fuzz/runtest`.

## Implementation
The parsing target draws only characters that occur in spans, so that more inputs get past the first character.

## Assertions
- Any exception from `of_string` counts as a rejection, not a failure.
