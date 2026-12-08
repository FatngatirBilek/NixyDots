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

  # hyprland.nix sets GDK_BACKEND="wayland,x11" globally, which makes
  # xdg-desktop-portal-gnome refuse to expose ScreenCast/portal dialogs.
  systemd.user.services.xdg-desktop-portal-gnome.serviceConfig.UnsetEnvironment = "GDK_BACKEND";

  # Fonts used by Pond Interface (Onest, Advent Pro, IBM Plex Mono)
  fonts.packages = with pkgs; [
    ibm-plex
    (google-fonts.override {fonts = ["Onest" "AdventPro"];})
  ];
}
