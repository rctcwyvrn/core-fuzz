open! Core

type op =
  | Set of int * int
  | Remove of int
  | Incr of int
  | Filter_even_data
  | Clear
[@@deriving quickcheck, sexp_of]

let apply table model = function
  | Set (key, data) ->
    Hashtbl.set table ~key ~data;
    Map.set model ~key ~data
  | Remove key ->
    Hashtbl.remove table key;
    Map.remove model key
  | Incr key ->
    Hashtbl.incr table key;
    Map.update model key ~f:(fun data -> Option.value data ~default:0 + 1)
  | Filter_even_data ->
    let even data = data land 1 = 0 in
    Hashtbl.filter_inplace table ~f:even;
    Map.filter model ~f:even
  | Clear ->
    Hashtbl.clear table;
    Int.Map.empty
;;

let%expect_test "Hashtbl agrees with Map" =
  Quickcheck.test
    [%quickcheck.generator: op list]
    ~shrinker:[%quickcheck.shrinker: op list]
    ~sexp_of:[%sexp_of: op list]
    ~f:(fun ops ->
      let table = Int.Table.create ~size:1 () in
      let model =
        List.fold ops ~init:Int.Map.empty ~f:(fun model op ->
          let model = apply table model op in
          Hashtbl.invariant ignore ignore table;
          model)
      in
      let contents =
        Hashtbl.to_alist table |> List.sort ~compare:[%compare: int * int]
      in
      [%test_result: (int * int) list] contents ~expect:(Map.to_alist model))
;;
