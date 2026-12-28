{ inputs, ... }:
{
  imports = [ inputs.lolka-x.homeManagerModules.default ];
  programs.lolka-x = {
    enable = true;
    network = {
      mode = "system";
      interface = null;
    };
  };
}
