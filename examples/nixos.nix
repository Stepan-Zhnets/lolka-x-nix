{ inputs, ... }:
{
  imports = [ inputs.lolka-x.nixosModules.default ];
  programs.lolka-x = {
    enable = true;
    network = {
      mode = "system";
      interface = null;
    };
  };
}
