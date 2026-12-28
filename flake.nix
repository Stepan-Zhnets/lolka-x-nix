{
  description = "Lolka X for x86_64-linux (unofficial)";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "lolka-x";
      };
      makePackage = args: import ./default.nix ({ inherit pkgs; } // args);
      package = makePackage {};
      directPackage = makePackage { network.mode = "direct"; };
      restricted = makePackage { network.mode = "system-only"; };
      app = name: { type = "app"; program = "${package}/bin/${name}"; };
    in {
      nixosModules.default = import ./module.nix { inherit makePackage; };
      homeManagerModules.default = import ./module.nix { inherit makePackage; home = true; };
      packages.${system} = {
        default = package;
        lolka-x = package;
      };
      apps.${system} = {
        default = app "lolka-x";
        system = app "lolka-x-system";
        direct = app "lolka-x-direct";
      };
      checks.${system}.direct = directPackage;
      checks.${system}.system-only = pkgs.runCommand "lolka-system-only" {} ''
        test -x "${restricted}/bin/lolka-x-system"
        test ! -e "${restricted}/bin/lolka-x-direct"
        if grep -Fq 'Action Direct' "${restricted}/share/applications/app.lolka.desktop.qt.desktop"; then exit 1; fi
        touch "$out"
      '';
      checks.${system}.desktop = pkgs.runCommand "check-lolka-desktop" {
        nativeBuildInputs = [ pkgs.desktop-file-utils ];
      } ''
        entry="${package}/share/applications/app.lolka.desktop.qt.desktop"
        desktop-file-validate "$entry"
        grep -Fx "Icon=app.lolka.desktop.qt" "$entry"
        grep -Fx "StartupWMClass=app.lolka.desktop.qt" "$entry"
        for dim in 32x32 48x48 64x64 128x128 256x256 512x512; do
          test -s "${package}/share/icons/hicolor/$dim/apps/app.lolka.desktop.qt.png"
        done
        test -x "${package}/bin/lolka-x"
        test -x "${package}/bin/lolka-x-system"
        test -x "${package}/bin/lolka-x-direct"
        touch "$out"
      '';
    };
}
