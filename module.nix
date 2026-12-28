{ makePackage, home ? false }:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.lolka-x;
  supported = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
  package = makePackage { network = cfg.network; };
in {
  options.programs.lolka-x = {
    enable = lib.mkEnableOption "Lolka X";
    network = {
      mode = lib.mkOption {
        type = lib.types.enum [ "system" "direct" "system-only" ];
        default = "system";
        description = "Use system routes, prefer direct connections, or exclude direct mode entirely. Direct connections may reveal your public IP.";
      };
      interface = lib.mkOption {
        type = lib.types.nullOr (lib.types.strMatching "[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,14}");
        default = null;
        example = "enp3s0";
        description = "Physical network interface for direct mode. Null selects the lowest-metric usable uplink.";
      };
    };
  };
  config = lib.mkIf cfg.enable ({
    assertions = [
      { assertion = supported; message = "Lolka X 2.0.81 requires x86_64-linux."; }
    ];
  } // (if home then {
    home.packages = lib.optional supported package;
  } else {
    environment.systemPackages = lib.optional supported package;
  }));
}
