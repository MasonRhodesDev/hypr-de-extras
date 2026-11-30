{
  description = "hypr-DE dependencies that nixpkgs-unstable lacks or ships too old";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      extraPackages = pkgs: { };

      coveredByNixpkgs = [
        [ "overskride" ]
        [ "hypridle" ]
        [ "hyprutils" ]
        [ "hyprlang" ]
        [ "hyprgraphics" ]
        [ "aquamarine" ]
        [ "hyprtoolkit" ]
        [ "hyprwayland-scanner" ]
        [ "glaze" ]
        [ "hyprland-protocols" ]
        [ "hyprlock" ]
        [ "hyprpicker" ]
        [ "hyprcursor" ]
        [ "hyprland-qt-support" ]
        [ "xdg-desktop-portal-hyprland" ]
        [ "hyprland-guiutils" ]
        [ "hyprshutdown" ]
        [
          "nerd-fonts"
          "jetbrains-mono"
        ]
        [
          "nerd-fonts"
          "symbols-only"
        ]
      ];

      versionFloors = {
        hyprland = "0.57";
        hypridle = "0.1.8";
        hyprutils = "0.8";
        hyprwayland-scanner = "0.4.4";
      };

      nixpkgsCoverage =
        pkgs:
        let
          withExtras = pkgs.extend self.overlays.default;
          attrName = lib.concatStringsSep ".";
          resolve = path: lib.attrByPath path null withExtras;
          missing = lib.filter (
            path:
            let
              pkg = resolve path;
            in
            pkg == null || !(lib.meta.availableOn pkgs.stdenv.hostPlatform pkg)
          ) coveredByNixpkgs;
          tooOld = lib.filterAttrs (
            name: floor: lib.versionOlder withExtras.${name}.version floor
          ) versionFloors;
          tooOldReport = lib.mapAttrsToList (
            name: floor: "${name} ${withExtras.${name}.version} < ${floor}"
          ) tooOld;
          evaluated = map (path: builtins.unsafeDiscardStringContext (resolve path).drvPath) coveredByNixpkgs;
        in
        assert lib.assertMsg (missing == [ ])
          "nixpkgs lacks on ${pkgs.stdenv.hostPlatform.system}: ${
            lib.concatMapStringsSep ", " attrName missing
          }";
        assert lib.assertMsg (
          tooOld == { }
        ) "below hypr-DE version floors: ${lib.concatStringsSep ", " tooOldReport}";
        pkgs.runCommand "hypr-de-nixpkgs-coverage"
          {
            passAsFile = [ "report" ];
            report = lib.concatStringsSep "\n" (
              lib.zipListsWith (
                path: drv: "${attrName path} ${(resolve path).version} ${drv}"
              ) coveredByNixpkgs evaluated
            );
          }
          ''
            cp "$reportPath" "$out"
          '';
    in
    {
      overlays.default = final: prev: extraPackages final;

      packages = forAllSystems extraPackages;

      checks = forAllSystems (pkgs: {
        nixpkgs-coverage = nixpkgsCoverage pkgs;
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
