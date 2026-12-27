open! Core

type input =
  { src : string
  ; dst : string
  ; src_pos : int
  ; dst_pos : int
  ; len : int
  ; char : char
  }
[@@deriving quickcheck, sexp_of]

(* Arbitrary positions are nearly always out of bounds, so wrap them into range. *)
let clamp { src; dst; src_pos; dst_pos; len; char } =
  let src_pos = src_pos % (String.length src + 1) in
  let dst_pos = dst_pos % (String.length dst + 1) in
  let room = Int.min (String.length src - src_pos) (String.length dst - dst_pos) in
  { src; dst; src_pos; dst_pos; len = len % (room + 1); char }
;;

let%expect_test "Bigstring agrees with Bytes" =
  Quickcheck.test
    [%quickcheck.generator: input]
    ~shrinker:[%quickcheck.shrinker: input]
    ~sexp_of:[%sexp_of: input]
    ~f:(fun input ->
      let { src; dst; src_pos; dst_pos; len; char } = clamp input in
      let big_src = Bigstring.of_string src in
      let big_dst = Bigstring.of_string dst in
      Bigstring.blit ~src:big_src ~src_pos ~dst:big_dst ~dst_pos ~len;
      let dst = Bytes.of_string dst in
      Bytes.From_string.blit ~src ~src_pos ~dst ~dst_pos ~len;
      [%test_result: string] (Bigstring.to_string big_dst) ~expect:(Bytes.to_string dst);
      [%test_result: string]
        (Bigstring.to_string big_src ~pos:src_pos ~len)
        ~expect:(String.sub src ~pos:src_pos ~len);
      [%test_result: int option]
        (Bigstring.find char big_src ~pos:src_pos)
        ~expect:(String.index_from src src_pos char))
;;
