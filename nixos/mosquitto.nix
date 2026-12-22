{...}: {
  services.mosquitto = {
    enable = true;

    listeners = [
      {
        port = 1883; # tanpa "address": semua interface, dibatasi firewall di bawah
        users = {
          nodered = {
            acl = ["read kamar/#"];
            passwordFile = "/var/lib/secrets/mqtt-nodered";
          };
          esp8266 = {
            acl = ["write kamar/suhu" "write kamar/online"];
            passwordFile = "/var/lib/secrets/mqtt-esp8266";
          };
        };
      }
    ];
  };

  # hanya terbuka di hotspot. WiFi Public dan Tailscale tidak
  networking.firewall.interfaces."ap0".allowedTCPPorts = [1883];
  networking.firewall.interfaces."ap0".allowedUDPPorts = [53 67];
}
