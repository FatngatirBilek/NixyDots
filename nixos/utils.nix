{
  pkgs,
  config,
  lib,
  ...
}: let
  hostname = config.var.hostname;
  keyboardLayout = config.var.keyboardLayout;
  configDir = config.var.configDirectory;
  timeZone = config.var.timeZone;
  defaultLocale = config.var.defaultLocale;
  extraLocale = config.var.extraLocale;
  autoUpgrade = config.var.autoUpgrade;
  isLaptop = hostname == "nixos" || hostname == "NixOS";
  isDesktop = hostname == "NixDesktop";
in {
  networking.hostName = lib.mkDefault hostname;

  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;

  system.autoUpgrade = {
    enable = autoUpgrade;
    dates = "04:00";
    flake = "${configDir}";
    flags = ["--update-input" "nixpkgs" "--commit-lock-file"];
    allowReboot = false;
  };

  time = {timeZone = timeZone;};
  i18n.defaultLocale = defaultLocale;
  i18n.extraLocaleSettings = {
    LC_ADDRESS = extraLocale;
    LC_IDENTIFICATION = extraLocale;
    LC_MEASUREMENT = extraLocale;
    LC_MONETARY = extraLocale;
    LC_NAME = extraLocale;
    LC_NUMERIC = extraLocale;
    LC_PAPER = extraLocale;
    LC_TELEPHONE = extraLocale;
    LC_TIME = extraLocale;
  };

  services = {
    # xserver = {
    #   xkb.layout = keyboardLayout;
    #   xkb.variant = "";
    # };

    # Rikka ships its own Secret Service provider (rikka-keyring with
    # os.rikka.Keyring1). Running gnome-keyring alongside it steals
    # org.freedesktop.secrets via PAM and breaks Rikka's keyring integration.
    gnome.gnome-keyring.enable = lib.mkForce (!(config.rikka.enable or false));

    psd = {
      enable = true;
      resyncTimer = "10m";
    };

    dbus = lib.mkMerge [
      {
        enable = true;
        implementation = "broker";
      }
      (lib.mkIf isLaptop {
        packages = with pkgs; [gcr_3 gnome-settings-daemon];
      })
      (lib.mkIf isDesktop {
        packages = [];
      })
    ];

    gvfs.enable = true;
    udisks2.enable = true;
    openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        PasswordAuthentication = true;
        AllowUsers = ["fathirbimashabri"];
      };
    };
  };

  console.keyMap = lib.mkIf (!config.console.useXkbConfig) keyboardLayout;

  environment.variables = {
    XDG_DATA_HOME = "$HOME/.local/share";
    PASSWORD_STORE_DIR = "$HOME/.local/share/password-store";
    EDITOR = "nvim";
    TERMINAL = "ghostty";
    TERM = "ghostty";
    BROWSER = "zen";
    GSK_RENDERER = "ngl";
  };

  services.libinput.enable = true;
  programs.dconf.enable = true;

  environment.pathsToLink = ["/share/zsh"];

  documentation = {
    enable = true;
    doc.enable = false;
    man.enable = true;
    dev.enable = false;
    info.enable = false;
    nixos.enable = false;
  };

  environment.systemPackages = with pkgs;
    [
      psmisc
      fd
      xwayland-satellite
      bc
      gcc
      playerctl
      git-ignore
      xdg-utils
      wget
      curl
      # ngrok
      swayimg
      openconnect
      openssl
      vim
      direnv
      appimage-run
      ntfs3g
      xclip
      android-tools
      scrcpy
      audacity
      php
      file-roller
    ]
    ++ lib.optionals isLaptop [
      xdg-desktop-portal-cosmic
    ]
    ++ lib.optionals isDesktop [
      xdg-desktop-portal-cosmic
    ];
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };
  security = {
    rtkit.enable = true;
    # polkit-agent-helper-1 is a setuid root binary that polkit authentication
    # agents (including COSMIC's built-in one via cosmic-osd) use to verify
    # passwords through PAM. COSMIC looks for it at /run/wrappers/bin/polkit-agent-helper-1,
    # but NixOS doesn't add it there by default, causing every polkit auth prompt
    # to crash with "No such file or directory".
    wrappers."polkit-agent-helper-1" = {
      setuid = true;
      owner = "root";
      group = "root";
      source = "${pkgs.polkit.out}/lib/polkit-1/polkit-agent-helper-1";
    };
  };

  xdg.portal = lib.mkMerge [
    {enable = true;}

    (lib.mkIf isLaptop {
      extraPortals = [pkgs.xdg-desktop-portal-cosmic];
      config.common.default = ["cosmic"];
    })

    (lib.mkIf isDesktop {
      extraPortals = [pkgs.xdg-desktop-portal-cosmic];
      config.common.default = ["cosmic"];
    })
  ];

  # security.polkit.extraConfig = ''
  #   polkit.addRule(function(action, subject) {
  #     if (
  #       (action.id == "org.freedesktop.udisks2.filesystem-mount-system" ||
  #        action.id == "org.freedesktop.udisks2.filesystem-mount" ||
  #        action.id == "org.freedesktop.udisks2.filesystem-mount-other-seat") &&
  #       subject.isInGroup("wheel")
  #     ) {
  #       return polkit.Result.YES;
  #     }
  #   });
  # '';
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    glib
    libxkbcommon
    nss
    nspr
    atk
    at-spi2-atk
    cups
    dbus
    gdk-pixbuf
    gtk3
    pango
    cairo
    xorg.libX11
    xorg.libXcomposite
    xorg.libXdamage
    xorg.libXext
    xorg.libXfixes
    xorg.libXrandr
    xorg.libXrender
    xorg.libXtst
    xorg.libXxf86vm
    xorg.libxcb
    xorg.libxshmfence
    alsa-lib
    mesa
    libdrm
    libgbm
    expat
  ];

  # Keep gnome-keyring available for Hyprland/Niri sessions without running
  # it via PAM or D-Bus activation inside Rikka (where rikka-keyring owns
  # org.freedesktop.secrets).
  systemd.user.services.gnome-keyring = lib.mkIf (config.rikka.enable or false) {
    description = "GNOME Keyring daemon (non-Rikka sessions)";
    wantedBy = ["graphical-session.target"];
    partOf = ["graphical-session.target"];
    after = ["graphical-session-pre.target"];
    unitConfig.ConditionEnvironment = [
      "|XDG_CURRENT_DESKTOP=Hyprland"
      "|XDG_CURRENT_DESKTOP=niri"
    ];
    serviceConfig = {
      ExecStart = "${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --foreground --components=pkcs11,secrets,ssh";
      Restart = "on-failure";
    };
  };
}
