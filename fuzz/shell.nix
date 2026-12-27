# Development shell for Core's fuzzer. Use from the repository root:
# nix-shell fuzz/shell.nix
#
# Nix owns everything here: the toolchain, and also the OCaml libraries, since
# this tree needs Jane Street's v0.18 previews and the fuzzer needs some of them
# patched or instrumented (see nix/).
{
  # nixos-unstable, December 2026. Fixes OCaml 5.4 (5.3 is too old:
  # basement uses Stdlib.Atomic.Loc), dune 3.23 and LLVM 21;
  # driver/ links the libFuzzer from that LLVM's compiler-rt.
  pkgs ? import (fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6.tar.gz";
    sha256 = "sha256-NxW4dvb9hbBje56jymYsBWiG0ychvcbDJknuLDnO7zE=";
  }) { },
}:

let
  ocamlPackages = pkgs.callPackage ./nix/janestreet.nix {
    ocamlPackages = pkgs.ocaml-ng.ocamlPackages_5_4;
    instrumented = [ "base" ];
    patches = {
      splittable_random = [ ./nix/patches/splittable_random.patch ];
      base_quickcheck = [ ./nix/patches/base_quickcheck.patch ];
    };
  };
  lock = pkgs.lib.importJSON ./nix/janestreet-lock.json;
in
pkgs.mkShell {
  packages = [
    ocamlPackages.ocaml
    ocamlPackages.findlib
    pkgs.dune_3
  ]
  ++ map (name: ocamlPackages.${name}) (builtins.attrNames lock.packages);

  # Holds libclang_rt.fuzzer_no_main-x86_64.a.
  LIBFUZZER_DIR = "${pkgs.llvmPackages.compiler-rt}/lib/linux";

  # Adds the coverage counters to Core. A string, so that dune sees this file and
  # not a copy in the nix store.
  DUNE_WORKSPACE = toString ./workspace.dune;
}
