# gen_lock.py

## Function
Writes `janestreet-lock.json` from Jane Street's opam repository. Run it when Core's version
changes.

## Interface
    git clone --depth 1 https://github.com/janestreet/opam-repository /tmp/js-opam
    python3 fuzz/nix/gen_lock.py /tmp/js-opam 'v0.18~preview.133.03+642' core \
      > fuzz/nix/janestreet-lock.json

## Implementation
Follows `depends` from the root packages. Names the repository does not have at that version
are left for nixpkgs. The roots are omitted from the output: they are built from this tree.

## Assertions
- Opam constraints are ignored, so a bump may need newer packages than nixpkgs has.
