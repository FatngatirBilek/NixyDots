{...}: {
  services.mosquitto = {
    enable = true;
    # persistence sudah aktif secara default (nilai retained tersimpan di /var/lib/mosquitto)

    listeners = [
      # untuk Node-RED di laptop yang sama
      {
        address = "127.0.0.1";
        port = 1883;
        users.nodered = {
          acl = ["read psu/#" "readwrite psu/set/#"];
          passwordFile = "/var/lib/secrets/mqtt-nodered";
        };
      }
      # untuk ESP32 lewat WiFi lokal (ganti dengan IP laptop)
      {
        address = "192.168.x.x";
        port = 1883;
        users.esp32 = {
          acl = [
            "write psu/status"
            "write psu/state"
            "write psu/online"
            "read psu/set/#"
          ];
          passwordFile = "/var/lib/secrets/mqtt-esp32";
        };
      }
    ];
  };

  # buka port hanya di antarmuka WiFi
  networking.firewall.interfaces."wlp3s0".allowedTCPPorts = [1883];
}
