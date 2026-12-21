{
  pkgs,
  lib,
  ...
}: {
  networking.networkmanager = {
    enable = true;
    unmanaged = ["interface-name:ap0"];
    plugins = with pkgs; [
      networkmanager-openconnect
      networkmanager-openvpn
    ];
  };
  systemd.services.NetworkManager-wait-online.enable = false;
  environment.systemPackages = with pkgs; [
    linux-wifi-hotspot
  ];

  services.create_ap = {
    enable = true;
    settings = {
      INTERNET_IFACE = "wlp0s20f3";
      WIFI_IFACE = "wlp0s20f3";
      SSID = "NixHotspot";
      PASSPHRASE = "passwordkuat123";
      FREQ_BAND = "2.4";
    };
  };

  systemd.services.create_ap.wantedBy = lib.mkForce [];
}
