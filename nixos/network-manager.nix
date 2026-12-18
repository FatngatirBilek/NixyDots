{
  pkgs,
  lib,
  ...
}: {
  networking.networkmanager = {
    enable = true;
    plugins = with pkgs; [
      networkmanager-openconnect
      networkmanager-openvpn
    ];
  };
  systemd.services.NetworkManager-wait-online.enable = false;
  services.create_ap = {
    enable = true;
    settings = {
      INTERNET_IFACE = "wlp0s20f3";
      WIFI_IFACE = "wlp0s20f3";
      SSID = "NixHotspot";
      PASSPHRASE = "passwordkuat123";
    };
  };

  systemd.services.create_ap.wantedBy = lib.mkForce [];
}
