open! Base

external listing : unit -> bool = "core_fuzz_listing"
external print_target : string -> unit = "core_fuzz_print_target"
external exit_now : int -> 'a = "core_fuzz_exit_now"
external set_coverage : bool -> unit = "core_fuzz_set_coverage" [@@noalloc]
external start : (string -> bool) -> unit = "core_fuzz_start"

let run_one prepare bytes =
  let result =
    Or_error.try_with_join ~backtrace:true (fun () ->
      let test = prepare bytes in
      set_coverage true;
      test ())
  in
  set_coverage false;
  match result with
  | Ok () -> true
  | Error error ->
    Stdio.eprintf "%s\n%!" (Error.to_string_hum error);
    false
;;

let list_current_test () =
  match Or_null.to_option (Ppx_inline_test_lib.get_current_test ()) with
  | None -> ()
  | Some { filename; line_number; _ } ->
    let library = (Sys.get_argv ()).(2) in
    print_target (Printf.sprintf "%s:%s:%d" library filename line_number)
;;

let () =
  set_coverage false;
  Base_quickcheck.Fuzz_hook.loop
  := Some
       (fun prepare ->
         if listing () then list_current_test () else start (run_one prepare))
;;

let finish () =
  (* Exiting normally would make ppx_expect compare the output of tests that we cut
     short. *)
  if listing () then exit_now 0;
  Stdio.eprintf "core_fuzz: no quickcheck test at that target; see --list\n%!";
  exit_now 2
;;
