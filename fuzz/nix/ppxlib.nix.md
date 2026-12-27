# ppxlib.nix

## Function
ppxlib 0.39, which the v0.18 preview ppxes require. nixpkgs stops at 0.38.

## Interface
A `buildDunePackage` derivation, used by `janestreet.nix`.

## Implementation
Depends on `sexplib0` from the preview set; mixing in the nixpkgs one would not link.

## Assertions
- Delete this file once the pinned nixpkgs has ppxlib >= 0.39.
