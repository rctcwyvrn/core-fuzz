# Jane Street's v0.18 preview packages, which nixpkgs does not carry (it has
# v0.17). Versions and hashes come from janestreet-lock.json.
{
  lib,
  ocamlPackages,
  fetchurl,
  # Names of packages to compile with -afl-instrument.
  instrumented ? [ ],
  # Package name -> list of patches.
  patches ? { },
}:

let
  lock = lib.importJSON ./janestreet-lock.json;

  # Provided by buildDunePackage itself.
  builtin = [
    "ocaml"
    "dune"
  ];
in
ocamlPackages.overrideScope (
  self: _super:
  {
    ppxlib = self.callPackage ./ppxlib.nix { };
  }
  // lib.mapAttrs (
    pname: pkg:
    self.buildDunePackage (
      {
        inherit pname;
        # "~" is not allowed in store paths.
        version = lib.replaceStrings [ "~" ] [ "-" ] (lib.removePrefix "v" lock.version);
        src = fetchurl {
          inherit (pkg) url sha256;
          name = "${pname}.tar.gz";
        };
        patches = patches.${pname} or [ ];
        propagatedBuildInputs = map (dep: self.${dep}) (lib.subtractLists builtin pkg.deps);
      }
      // lib.optionalAttrs (lib.elem pname instrumented) {
        OCAMLPARAM = "_,afl-instrument=1";
      }
    )
  ) lock.packages
)
