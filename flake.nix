{
  description = "__PROJECT__";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        projectVersion = "0.1.0";

        hashes = {
          x86_64-linux = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          aarch64-linux = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          x86_64-darwin = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          aarch64-darwin = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
        };

        platformMap = {
          x86_64-linux = "linux_amd64";
          aarch64-linux = "linux_arm64";
          x86_64-darwin = "darwin_amd64";
          aarch64-darwin = "darwin_arm64";
        };

        platform = platformMap.${system} or (throw "Unsupported system: ${system}");

        bin = pkgs.stdenv.mkDerivation {
          pname = "__PROJECT__";
          version = projectVersion;

          src = pkgs.fetchurl {
            url = "https://github.com/zachthieme/__PROJECT__/releases/download/v${projectVersion}/__BINARY___${platform}.tar.gz";
            hash = hashes.${system} or (throw "No hash for system: ${system}");
          };

          sourceRoot = ".";
          dontBuild = true;
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/bin
            cp __BINARY__ $out/bin/
          '';
        };

        src = pkgs.buildGoModule {
          pname = "__PROJECT__";
          version = projectVersion;
          src = ./.;

          vendorHash = null;

          ldflags = [ "-s" "-w" ];
        };
      in
      {
        packages = {
          default = bin;
          __PROJECT__ = bin;
          __PROJECT__-src = src;
        };
      });
}
