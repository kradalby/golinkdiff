# callPackage-style, so `.override { buildGoModule = …; }` swaps the Go.
{
  lib,
  buildGoModule,
}:
buildGoModule (finalAttrs: {
  pname = "golinkdiff";
  version = "0-unstable-2026-12-01";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./go.mod
      ./go.sum
      (lib.fileset.fileFilter (f: f.hasExt "go") ./.)
    ];
  };
  # cmd/vendorhash keeps it in sync with go.mod.
  inherit ((lib.importJSON ./flakehashes.json)) vendorHash;
  # cli holds the tests; buildGoModule's check phase only runs subPackages.
  subPackages = [
    "cmd/golinkdiff"
    "cli"
  ];
  env.CGO_ENABLED = "0";
  ldflags = [ "-X github.com/kradalby/golinkdiff/cli.Version=${finalAttrs.version}" ];
  meta = {
    description = "Show what moved in go links since you last looked";
    homepage = "https://github.com/kradalby/golinkdiff";
    license = lib.licenses.eupl12;
    mainProgram = "golinkdiff";
  };
})
