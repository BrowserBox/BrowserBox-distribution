{
  description = "BrowserBox distribution surfaces";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      browserbox = import ./packages/nix/default.nix { inherit pkgs; };
    in {
      packages.${system}.browserbox = browserbox;
      packages.${system}.default = browserbox;
    };
}

