{
  description = "shly command-line tool and POSIX shell library";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { nixpkgs, ... }:
    {
      packages = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ] (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          shly = pkgs.stdenvNoCC.mkDerivation {
            name = "shly";
            src = ./src;
            dontBuild = true;

            installPhase = ''
              runHook preInstall
              install -Dm755 shly "$out/bin/shly"
              install -Dm644 shly.sh "$out/share/shly/shly.sh"
              substituteInPlace "$out/bin/shly" \
                --replace-fail 'shly_library=$(dirname "$0")/shly.sh' \
                "shly_library=$out/share/shly/shly.sh"
              runHook postInstall
            '';

            meta = {
              description = "Command-line tool and POSIX shell library";
              mainProgram = "shly";
              license = pkgs.lib.licenses.unlicense;
            };
          };
        in
        {
          inherit shly;
          default = shly;
        });
    };
}
