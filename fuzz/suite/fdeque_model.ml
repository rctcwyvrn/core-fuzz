open! Core

type op =
  | Enqueue_front of int
  | Enqueue_back of int
  | Drop_front
  | Drop_back
  | Rev
[@@deriving quickcheck, sexp_of]

let apply (deque, model) = function
  | Enqueue_front x -> Fdeque.enqueue_front deque x, x :: model
  | Enqueue_back x -> Fdeque.enqueue_back deque x, model @ [ x ]
  | Drop_front ->
    ( Option.value_map (Fdeque.dequeue_front deque) ~default:deque ~f:snd
    , List.drop model 1 )
  | Drop_back ->
    ( Option.value_map (Fdeque.dequeue_back deque) ~default:deque ~f:snd
    , List.take model (List.length model - 1) )
  | Rev -> Fdeque.rev deque, List.rev model
;;

let%expect_test "Fdeque agrees with a list" =
  Quickcheck.test
    [%quickcheck.generator: op list]
    ~shrinker:[%quickcheck.shrinker: op list]
    ~sexp_of:[%sexp_of: op list]
    ~f:(fun ops ->
      let deque, model =
        List.fold ops ~init:(Fdeque.empty, []) ~f:(fun state op ->
          let deque, model = apply state op in
          Fdeque.invariant ignore deque;
          [%test_result: int option] (Fdeque.peek_front deque) ~expect:(List.hd model);
          [%test_result: int option] (Fdeque.peek_back deque) ~expect:(List.last model);
          deque, model)
      in
      [%test_result: int list] (Fdeque.to_list deque) ~expect:model;
      [%test_result: int] (Fdeque.length deque) ~expect:(List.length model))
;;
