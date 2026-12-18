{
    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
        nixpkgs-pin.url = "github:nixos/nixpkgs/2786a2a72088ecf32aea5b3ec52099e6a7cff78f";
    };

    outputs = inputs@{ nixpkgs, ... }: let
        inherit (nixpkgs) lib;
        systems = [ "x86_64-linux" ];
        overlays = [
        ];
        perSystem = attr: lib.genAttrs systems (system: attr { pkgs = import nixpkgs { inherit system overlays; }; inherit system; });
    in {
        description = "dynamic loader for windows";
        packages = perSystem ({ pkgs, ... }: rec {
            libdynload-windows = pkgs.callPackage ./package.nix {};
            default = libdynload-windows;
        });
        devShells = perSystem ({ pkgs, ... }: {
            default = pkgs.mkShellNoCC {
                inputsFrom = [
                    ( pkgs.callPackage ./shell.nix {} )
                ];
                packages = with pkgs; [
                    git jujutsu
                    nil bash-language-server shellcheck lua-language-server clang-tools
                    secretspec age
                ];
                shellHook = /*bash*/ ''
                    export NIX_FRAGMENT="default"
                    export JJ_CONFIG="''${JJ_CONFIG:-''${XDG_CONFIG_HOME:-$HOME/.config}/jj/config.toml}:$PWD/.jj.toml:$PWD/.jj/local.toml"
                '';
            };
        });
    };
}
