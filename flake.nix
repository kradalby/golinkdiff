{
  description = "golinkdiff — what moved in go links since you last looked";

  # Inputs are tack pins (.tack/pins.toml); `tack update` moves them. These
  # placeholders exist only so a plain flake can `follows` them.
  inputs = {
    empty = {
      url = "file+https://raw.githubusercontent.com/NixOS/nixpkgs/619c39f6eac5d1ed6b8f073a9414baf7034b2356/nixos/tests/empty-file";
      flake = false;
    };
    nixpkgs.follows = "empty";
    go.follows = "empty";
    flake-utils.follows = "empty";
  };

  outputs =
    { ... }@args:
    let
      inputs = (import ./.tack) {
        overrides = args.tackOverrides or { };
        flakeInputs = args;
      };
      inherit (inputs) nixpkgs flake-utils;
      kn = inputs.kranix.lib;
      callApp = pkgs: kn.callGoApp pkgs inputs.go ./package.nix { };
    in
    {
      overlays.default = final: _: { golinkdiff = callApp final; };
    }
    # eachDefaultSystem still lists x86_64-darwin, which nixpkgs 26.11 dropped:
    # evaluating any output for it throws.
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        golinkdiff = callApp pkgs;
        c = {
          inherit pkgs;
          root = ./.;
          pname = "golinkdiff";
          inherit (golinkdiff) vendorHash;
          # nixpkgs lags Go releases; kranix builds Go and its tools from this pin.
          goSource = inputs.go;
          package = golinkdiff;
        };
        tools = kn.goDevTools c;
      in
      {
        packages.default = golinkdiff;
        formatter = kn.formatter c;
        devShells.default = pkgs.mkShell {
          packages = [
            tools.go
            tools.gopls
            tools.golangci-lint
            tools.gofumpt
            # The treefmt wrapper, configured identically to the formatting check
            # (gofumpt + goimports -local + nixfmt). Run `treefmt` or `nix fmt`.
            (kn.formatter c)
            pkgs.prek
            # Not a flake check: it fetches the live vulnerability database.
            tools.govulncheck
            pkgs.gnumake
          ];
        };
        checks = {
          build = golinkdiff;
          gotest = kn.goTest (c // { goRace = true; });
          golangci-lint = kn.goLint c;
          formatting = kn.goFormat c;
        };
      }
    );
}
