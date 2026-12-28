{
  inputs,
  config,
  pkgs,
  lib,
  ...
}: {
  rikka = {
    enable = true;
    fetch.enable = false;
    configuration.flake = config.var.configDirectory;
    configuration.modules = "${config.var.configDirectory}/rikka";
    apps.packages.enable = true;
  };

  system.nixos = {
    distroName = lib.mkForce "NixOS";
    distroId = lib.mkForce "nixos";
  };

  services.displayManager.ly = {
    enable = true;
    settings = {
      bigclock = "en";
      clear_password = true;
    };
  };

  environment.systemPackages = with pkgs; [
    # Enables v4l2loopback GUI utilities.
    v4l-utils
  ];
  imports = [
    ../../nixos/nvidia.nix # CHANGEME: Remove this line if you don't have an Nvidia GPU
    ../../nixos/intel.nix # CHANGEME: Remove this line if you don't have an Intel GPU
    ../../nixos/prime.nix # Prime
    ../../nixos/battery.nix # Laptop power management (TLP, auto-cpufreq, NVIDIA RTD3)

    ../../nixos/audio.nix
    ../../nixos/bluetooth.nix
    ../../nixos/fonts.nix
    ../../nixos/home-manager.nix
    ../../nixos/network-manager.nix
    ../../nixos/nix.nix
    ../../nixos/systemd-boot.nix
    ../../nixos/timezone.nix
    # ../../nixos/tuigreet.nix
    ../../nixos/users.nix
    ../../nixos/utils.nix
    ../../nixos/variables-config.nix
    ../../nixos/podman.nix
    ../../nixos/warp.nix
    ../../nixos/tjkt.nix
    ../../nixos/wine.nix
    ../../nixos/fcitx.nix
    ../../nixos/overrides.nix
    ../../nixos/hyprland.nix
    ../../nixos/niri.nix
    ../../nixos/tabletdriver.nix
    # ../../nixos/greeter.nix
    ../../nixos/lanzaboote.nix # Secure boot
    ../../nixos/games.nix
    ../../nixos/printing.nix
    ../../nixos/onlyoffice.nix
    # ../../nixos/packettracer.nix
    ../../nixos/ollama.nix
    ../../nixos/linux-sense.nix
    ../../nixos/mosquitto.nix
    ./hardware-configuration.nix
    ./variables.nix
  ];
  # security.wrappers.ubridge = {
  #   # something for gns3
  #   source = "${pkgs.ubridge}/bin/ubridge";
  #   capabilities = "cap_net_admin,cap_net_raw=ep";
  #   owner = "root";
  #   group = "ubridge";
  #   permissions = "u+rx,g+rx,o+rx";
  # };
  # users.groups.ubridge = {};
  services.gns3-server = {
    enable = true;
    ubridge.enable = true;
  };
  time.hardwareClockInLocalTime = true;
  # nixpkgs.overlays = [
  #   # temporary fix for broken symlinks
  #   (final: prev: {
  #     vimix-icon-theme = prev.vimix-icon-theme.overrideAttrs (oldAttrs: {
  #       dontCheckForBrokenSymlinks = true;
  #     });
  #   })
  # ];
  programs = {
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        icu
      ];
    };
    /*
       ssh = {
      startAgent = true;
    };
    */

    virt-manager = {
      enable = true;
    };
  };
  # users.extraGroups.vboxusers.members = ["${config.var.username}"];
  users.groups.libvirtd.members = ["${config.var.username}"];
  users.groups.i2c.members = ["${config.var.username}"];

  # Udev rules to allow i2c group access to DDC/CI devices
  services.udev.extraRules = ''
    # Allow access to /dev/i2c-* for users in i2c group (DDC/CI)
    SUBSYSTEM=="i2c-dev", GROUP="i2c", MODE="0660"
    SUBSYSTEM=="i2c", GROUP="i2c", MODE="0660"
  '';

  virtualisation = {
    waydroid.enable = true;
    # virtualbox = {
    #   host.enable = true;
    # };
    vmware.host.enable = false;
    vmware.guest.enable = false;
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        runAsRoot = true;
        swtpm.enable = true;
        /*
           ovmf = {
          enable = true;
          packages = [
            (pkgs.OVMF.override {
              secureBoot = true;
              tpmSupport = true;
            })
            .fd
          ];
        };
        */
      };
    };
  };
  # kde connect
  programs.kdeconnect.enable = true;

  # local send
  programs.localsend.enable = true;

  # services.desktopManager.gnome.enable = true;

  # Fix: userspace threads stuck in drm_mode_getconnector (D-state) block the
  # kernel freezer during suspend, causing "Device or resource busy" failures.
  #
  # Root cause: cosmic-applets (and other COSMIC processes) open /dev/dri/card*
  # *transiently* (open → ioctl → close) to query connector info for power
  # management decisions.  Because the fd is open only briefly, lsof-based
  # detection misses them entirely — we must stop ALL user-owned cosmic processes.
  #
  # We scope pkill to the login user (-u) so cosmic-greeter-daemon (UID 987
  # system user) is never touched; stopping that kills the greeter session and
  # produces a blank grey screen with a frozen cursor on resume.
  #
  # The 2 s sleep lets any thread already inside a kernel DRM call finish its
  # in-flight mutex wait and return to userspace before nvidia-suspend grabs DRM
  # locks and turns that wait into a permanent deadlock.
  #
  # Skip cgroup user-session freeze (times out after 60 s); SIGSTOP handles it.
  # This applies to both COSMIC and Hyprland sessions.
  systemd.services =
    builtins.listToAttrs (map (service: {
        name = service;
        value.environment.SYSTEMD_SLEEP_FREEZE_USER_SESSIONS = "0";
      }) [
        "systemd-suspend"
        "systemd-hibernate"
        "systemd-hybrid-sleep"
        "systemd-suspend-then-hibernate"
      ])
    // {
      "cosmic-suspend-fix" = {
        description = "Stop COSMIC compositor DRM polling before NVIDIA suspend";
        before = ["nvidia-suspend.service" "nvidia-hibernate.service" "systemd-suspend.service" "systemd-hibernate.service"];
        wantedBy = ["systemd-suspend.service" "systemd-hibernate.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "cosmic-suspend-stop" ''
            # Stop every cosmic-* process owned by the login user.
            # Using -u scopes the kill to fathirbimashabri only, so
            # cosmic-greeter-daemon (UID 987 system user) is never touched.
            # This catches transient DRM openers (e.g. cosmic-applets opens
            # card* briefly for drm_mode_getconnector) that lsof would miss.
            ${pkgs.procps}/bin/pkill -STOP -u "${config.var.username}" -f "cosmic" || true

            # Give any thread already inside a kernel DRM call up to 2 s to
            # acquire its mutex and return to userspace before nvidia-suspend
            # grabs DRM locks and causes a deadlock.
            sleep 2
          '';
        };
      };
      "cosmic-resume-fix" = {
        description = "Resume COSMIC compositor after suspend";
        after = ["systemd-suspend.service" "systemd-hibernate.service" "nvidia-resume.service" "nvidia-hibernate.service"];
        wantedBy = ["systemd-suspend.service" "systemd-hibernate.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "cosmic-resume-cont" ''
            # Resume every user-owned cosmic-* process that was stopped.
            ${pkgs.procps}/bin/pkill -CONT -u "${config.var.username}" -f "cosmic" || true
          '';
        };
      };
      # Compatibility layer for Rikka KMS suspend/resume race:
      # Switching to an unused VT before suspend lets systemd-logind pause
      # rikka-compositor cleanly before DRM master is revoked; switching back
      # after resume (once i915/nvidia/logind have settled) avoids
      # "failed to restore outputs: Permission denied (os error 13)".
      "rikka-suspend-fix" = {
        description = "Switch away from Rikka VT before suspend";
        before = ["nvidia-suspend.service" "nvidia-hibernate.service" "systemd-suspend.service" "systemd-hibernate.service"];
        wantedBy = ["systemd-suspend.service" "systemd-hibernate.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "rikka-suspend-vt" ''
            rm -f /run/rikka-resume-vt
            for sid in $(${pkgs.systemd}/bin/loginctl list-sessions --no-legend | ${pkgs.gawk}/bin/awk '{print $1}'); do
              active="$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p Active --value 2>/dev/null || true)"
              desktop="$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p Desktop --value 2>/dev/null || true)"
              vtnr="$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p VTNr --value 2>/dev/null || true)"
              if [ "$active" = "yes" ] && [ "$desktop" = "rikka" ] && [ -n "$vtnr" ] && [ "$vtnr" -gt 0 ] 2>/dev/null; then
                echo "$vtnr" > /run/rikka-resume-vt
                ${pkgs.kbd}/bin/chvt 6
                sleep 0.5
                break
              fi
            done
          '';
        };
      };
      "rikka-resume-fix" = {
        description = "Switch back to Rikka VT after resume";
        after = ["systemd-suspend.service" "systemd-hibernate.service" "nvidia-resume.service" "nvidia-hibernate.service"];
        wantedBy = ["systemd-suspend.service" "systemd-hibernate.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "rikka-resume-vt" ''
            if [ -r /run/rikka-resume-vt ]; then
              vtnr="$(cat /run/rikka-resume-vt)"
              rm -f /run/rikka-resume-vt
              if [ -n "$vtnr" ] && [ "$vtnr" -gt 0 ] 2>/dev/null; then
                sleep 1
                ${pkgs.kbd}/bin/chvt "$vtnr"
              fi
            fi
          '';
        };
      };
      # Fix: libvirt's virt-secret-init-encryption.service hardcodes /usr/bin/sh
      # which doesn't exist on NixOS. Use list syntax to first clear ExecStart
      # (empty string) then set the new value — required for drop-in overrides.
      "virt-secret-init-encryption" = {
        serviceConfig = {
          ExecStart = [
            "" # clear the upstream ExecStart from the libvirt package
            (pkgs.writeShellScript "virt-secret-init-encryption" ''
              umask 0077
              dd if=/dev/random status=none bs=32 count=1 | \
                systemd-creds encrypt --name=secrets-encryption-key - \
                /var/lib/libvirt/secrets/secrets-encryption-key
            '')
          ];
        };
      };
      # On-demand heavy services (do not auto-start at boot; socket-activated or manual start)
      "waydroid-container".wantedBy = lib.mkForce [];
      "libvirtd".wantedBy = lib.mkForce [];
      "cloudflare-warp".wantedBy = lib.mkForce [];
      "cups".wantedBy = lib.mkForce [];
    };

  systemd.user.services."opentabletdriver".wantedBy = lib.mkForce [];

  # Compressed in-RAM swap (ZRAM) + tuned swappiness to reduce NVMe swap thrashing
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };
  boot.kernel.sysctl = {
    "vm.swappiness" = lib.mkForce 30;
    "vm.page-cluster" = 0;
  };

  services.displayManager.cosmic-greeter.enable = false;
  # environment.sessionVariables.COSMIC_DATA_CONTROL_ENABLED = 1;
  # NOTE: __EGL_VENDOR_LIBRARY_FILENAMES, VK_DRIVER_FILES, and AQ_DRM_DEVICES
  # are intentionally NOT set here. They are managed exclusively by the
  # gpu-mode toggle script via ~/.config/environment.d/00-gpu-override.conf:
  #   rtd3 mode → Intel only (card1), Mesa EGL, Intel Vulkan → NVIDIA enters D3cold
  #   hdmi mode → Intel+NVIDIA (card1:card0), both EGL/Vulkan ICDs → HDMI works
  services.desktopManager.cosmic.enable = false;
  home-manager.users."${config.var.username}" = import ./home.nix {inherit pkgs config lib inputs;};
  services.flatpak.enable = true;

  # Power Profile
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  # Game
  # programs.gamescope.enable = true;
  programs.gamemode.enable = true;

  # Linux Sense (Acer Nitro/Predator profiles, fans, RGB keyboard and battery)
  services.linux-sense.enable = true;

  boot.extraModulePackages = [
    config.boot.kernelPackages.v4l2loopback
  ];
  boot.extraModprobeConfig = ''
    options v4l2loopback exclusive_caps=1
  '';
  boot.kernelModules = [
    "wmi"
    "sparse-keymap"
    "video"
    "v4l2loopback"
    "i2c-dev" # Enable DDC-CI for external monitor brightness control
  ];

  # Blacklist spd5118 (DDR5 RAM SPD temperature sensor hub driver).
  # On this Acer laptop it fails to resume from suspend with error -6 (ENXIO),
  # causing the entire suspend/resume cycle to fail or hang.
  # The driver provides no useful functionality (just RAM temp readings)
  # and is safe to disable entirely.
  boot.blacklistedKernelModules = ["spd5118"];

  # Don't touch this
  system.stateVersion = "24.05";
}
