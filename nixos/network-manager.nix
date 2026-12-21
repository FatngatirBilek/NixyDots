{
  pkgs,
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
}
