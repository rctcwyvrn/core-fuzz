open! Core

type op =
  | Set of int * int
  | Remove of int
  | Split_and_append of int
  | Merge_skewed of (int * int) list
  | Filter_even_keys
[@@deriving quickcheck, sexp_of]

(* The model is an association list sorted by key. *)
let model_set model key data =
  List.filter model ~f:(fun (k, _) -> k <> key) @ [ key, data ]
  |> List.sort ~compare:(fun (a, _) (b, _) -> Int.compare a b)
;;

let apply (map, model) = function
  | Set (key, data) -> Map.set map ~key ~data, model_set model key data
  | Remove key -> Map.remove map key, List.filter model ~f:(fun (k, _) -> k <> key)
  | Split_and_append key ->
    let below, at, above = Map.split map key in
    let above =
      Option.fold at ~init:above ~f:(fun above (key, data) -> Map.set above ~key ~data)
    in
    (match Map.append ~lower_part:below ~upper_part:above with
     | `Ok map -> map, model
     | `Overlapping_key_ranges -> failwith "split produced overlapping halves")
  | Merge_skewed alist ->
    let other = Int.Map.of_alist_reduce alist ~f:(fun _ last -> last) in
    ( Map.merge_skewed map other ~combine:(fun ~key:_ _ theirs -> theirs)
    , List.fold alist ~init:model ~f:(fun model (key, data) -> model_set model key data) )
  | Filter_even_keys ->
    let even key = key land 1 = 0 in
    Map.filter_keys map ~f:even, List.filter model ~f:(fun (key, _) -> even key)
;;

let%expect_test "Map agrees with a sorted association list" =
  Quickcheck.test
    [%quickcheck.generator: op list]
    ~shrinker:[%quickcheck.shrinker: op list]
    ~sexp_of:[%sexp_of: op list]
    ~f:(fun ops ->
      let map, model =
        List.fold ops ~init:(Int.Map.empty, []) ~f:(fun state op ->
          let map, model = apply state op in
          assert (Map.invariants map);
          map, model)
      in
      [%test_result: (int * int) list] (Map.to_alist map) ~expect:model;
      [%test_result: int] (Map.length map) ~expect:(List.length model))
;;
