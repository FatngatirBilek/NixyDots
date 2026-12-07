# Clipman allows you to save and retrieve clipboard history.
{
  pkgs,
  lib,
  ...
}: let
  clipboard-clear = pkgs.writeShellScriptBin "clipboard-clear" ''
    clipman clear --all
  '';

  clipboard = pkgs.writeShellScriptBin "clipboard" ''
    clipman pick --tool=wofi
  '';
in {
  home.packages = with pkgs; [clipman clipboard clipboard-clear];
  services.clipman.enable = true;

  # Vicinae handles clipboard history on Niri; keep clipman scoped to Hyprland
  systemd.user.services.clipman.Unit.ConditionEnvironment = lib.mkForce "XDG_CURRENT_DESKTOP=Hyprland";
}
