{
    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
        nixpkgs-pin.url = "github:nixos/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d";
    };

    outputs = inputs@{ nixpkgs, ... }: let
        inherit (nixpkgs) lib;
        systems = [ "x86_64-linux" ];
        overlays = [];
        perSystem = attr: lib.genAttrs systems (system: attr { pkgs = import nixpkgs { inherit system overlays; }; inherit system; });
    in {
        description = "dynamic loader for windows";
        packages = perSystem ({ pkgs, ... }: rec {
            libdynload = pkgs.callPackage ./package.nix {};
            default = libdynload;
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

        sbxShell = {
            id = "libdynload";
            mounts = { "." = "rw"; };
            covers = [
                ".build"
                ".zig-cache"
                "examples/windows-self-c/.build"
                "examples/windows-self-c/.cache"
                "examples/windows-self-c/.zig-cache"
                "examples/windows-self-cpp/.build"
                "examples/windows-self-cpp/.cache"
                "examples/windows-self-cpp/.zig-cache"
                "examples/windows-self-zig/.zig-cache"
                "examples/windows-self-zig/.build"
            ];
            hook.initEnd = /*bash*/ ''
                if command -v nvim &> /dev/null; then
                    export EDITOR=nvim
                fi

                if (( $# == 0 )) && command -v zellij &> /dev/null; then
                    zellij_args=()
                    if [[ -f "$PWD/.nyx-sbx/share/zellij.kdl" ]]; then
                        zellij_args+=(--layout "$PWD/.nyx-sbx/share/zellij.kdl")
                    fi
                    exec zellij "''${zellij_args[@]}" attach --create main
                fi
            '';
        };
    };
}
