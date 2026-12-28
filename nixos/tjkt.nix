{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    eww
    nixd
    gns3-gui
    bun
    fnm
    distrobox
    scrcpy
    android-tools
    droidcam
    ubridge
    inetutils
    remmina
    nil
    alejandra
    app2unit
    zig
    matugen
    lsof
    # mongodb-compass
    mongosh
    postman
    docker-compose
    telegram-desktop
    popsicle
    # libreoffice-qt6-fresh
    icu.dev
    icu
    libcxx
    clang-tools
    jetbrains-toolbox
    python3
    platformio
    bruno
    arduino-ide
    mosquitto
  ];

  # Winbox setup
  programs.winbox = {
    enable = true;
    openFirewall = true;
    package = pkgs.winbox4;
  };

  # Firewall
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [80 443 3000 9000];
    allowedUDPPortRanges = [
      {
        from = 40000;
        to = 50000;
      }
    ];
  };
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };
}
