{
  pkgs,
  lib,
  ...
}: {
  programs.niri = {
    enable = true;
    package = pkgs.niri;
  };

  # Portals for Niri (screenshare, file chooser, etc.)
  xdg.portal.extraPortals = lib.mkAfter [
    pkgs.xdg-desktop-portal-gnome
    pkgs.xdg-desktop-portal-gtk
  ];
  xdg.portal.config.niri.default = ["gnome" "gtk"];

  security.polkit.enable = true;
  services.dbus.enable = true;
  services.upower.enable = true;

  # Fonts used by Pond Interface (Onest, Advent Pro, IBM Plex Mono)
  fonts.packages = with pkgs; [
    ibm-plex
    (google-fonts.override {fonts = ["Onest" "AdventPro"];})
  ];
}
