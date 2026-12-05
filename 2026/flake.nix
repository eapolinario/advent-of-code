{
  description = "Advent of Code 2026";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      pkgsFor = system: import nixpkgs { inherit system; };
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.zig_0_17
              pkgs.zls_0_17
              pkgs.just
            ];

            shellHook = ''
              echo "Zig $(zig version)"
            '';
          };
        });

      packages = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.stdenv.mkDerivation {
            pname = "aoc-2026-day01-part1";
            version = "0.1.0";
            src = ./.;

            nativeBuildInputs = [ pkgs.zig_0_17 ];
            dontConfigure = true;

            buildPhase = ''
              runHook preBuild
              export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
              export ZIG_LOCAL_CACHE_DIR="$TMPDIR/zig-local-cache"
              zig build-exe day01/part1.zig -O ReleaseSafe -femit-bin=aoc-2026-day01-part1
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              mkdir -p "$out/bin"
              cp aoc-2026-day01-part1 "$out/bin/"
              runHook postInstall
            '';

            meta = with pkgs.lib; {
              description = "Advent of Code 2026 solutions written in Zig";
              license = licenses.mit;
              mainProgram = "aoc-2026-day01-part1";
              platforms = platforms.linux ++ platforms.darwin;
            };
          };
        });

      apps = forAllSystems (system:
        {
          default = {
            type = "app";
            program = "${self.packages.${system}.default}/bin/aoc-2026-day01-part1";
          };
        });
    };
}
