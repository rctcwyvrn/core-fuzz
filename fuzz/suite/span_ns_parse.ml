open! Core
module Span = Time_ns.Span

let%expect_test "Time_ns.Span survives string, sexp and bin_io" =
  Quickcheck.test
    [%quickcheck.generator: Span.t]
    ~shrinker:[%quickcheck.shrinker: Span.t]
    ~sexp_of:[%sexp_of: Span.t]
    ~f:(fun span ->
      [%test_result: Span.t] (Span.of_string (Span.to_string span)) ~expect:span;
      [%test_result: Span.t] ([%of_sexp: Span.t] ([%sexp_of: Span.t] span)) ~expect:span;
      let bin = Bin_prot.Writer.to_string Span.bin_writer_t span in
      [%test_result: Span.t]
        (Bin_prot.Reader.of_string Span.bin_reader_t bin)
        ~expect:span)
;;

let%expect_test "a string that parses as a Time_ns.Span prints to one that parses back" =
  let char = Quickcheck.Generator.of_list (String.to_list "0123456789.-+_edhmsnu") in
  Quickcheck.test (String.gen' char) ~sexp_of:[%sexp_of: string] ~f:(fun string ->
    match Option.try_with (fun () -> Span.of_string string) with
    | None -> ()
    | Some span ->
      [%test_result: Span.t] (Span.of_string (Span.to_string span)) ~expect:span)
;;
