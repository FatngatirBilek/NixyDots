{
  pkgs,
  inputs,
  options,
  lib,
  config,
  ...
}: let
  pondPkg = pkgs.callPackage ../../../pkgs/pond-interface.nix {
    src = inputs.pond-interface;
  };
  qmlPath = "${pondPkg}/lib/qt-6/qml";

  # Wrap quickshell so `qs -c pond-shell` and lockscreen always see Pond's QML modules
  # regardless of stale environment variables in existing shells.
  quickshellPond = pkgs.symlinkJoin {
    name = "quickshell-pond";
    paths = [pkgs.quickshell];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for bin in "$out/bin/"*; do
        if [ -f "$bin" ] && [ -x "$bin" ]; then
          wrapProgram "$bin" \
            --prefix QML_IMPORT_PATH : "${qmlPath}" \
            --prefix QML2_IMPORT_PATH : "${qmlPath}"
        fi
      done
    '';
  };
in {
  home.packages = with pkgs; [
    pondPkg
    quickshellPond
    vicinae
    capitaine-cursors
    ddcutil
    brightnessctl
    iw
    playerctl
    wl-clipboard
    fastfetch
    zenity
    grim
    pulseaudio
    (python3.withPackages (ps: [
      ps.pyqt6
      ps.pygobject3
    ]))
  ];

  home.sessionVariables = {
    QML_IMPORT_PATH = qmlPath;
    QML2_IMPORT_PATH = qmlPath;
  };

  xdg.configFile = {
    # Quickshell configuration for Pond (`qs -c pond-shell`)
    "quickshell/pond-shell".source = "${pondPkg}/share/pond-interface/shell";

    # Kitty theme & agent-status watcher from Pond
    "kitty/themes/default.conf".source = "${pondPkg}/share/pond-interface/config/kitty/themes/default.conf";
    "kitty/current-theme.conf".source = "${pondPkg}/share/pond-interface/config/kitty/themes/default.conf";
  };

  # Custom Vicinae themes matching Pond's Appearance themes (`vicinae theme set pond-<name>`)
  xdg.dataFile = {
    "vicinae/themes/pond-daylight.toml".text = ''
      [meta]
      name = "Pond Daylight"
      description = "Warm translucent Pond Daylight theme"
      variant = "dark"
      inherits = "vicinae-dark"

      [colors.core]
      accent = "#D1C9FF"
      accent_foreground = "#1C1A0C"
      background = "#202020"
      foreground = "#FFFFFF"
      secondary_background = "#292929"
      border = "#2F2F2F"

      [colors.main_window]
      border = "#3A3A3A"
      footer = { background = "#191A1B" }

      [colors.input]
      border = "#3A3A3A"
      border_focus = "#D1C9FF"

      [colors.list.item.selection]
      background = "#383838"
      foreground = "#FFFFFF"
      secondary_background = "#383838"
      secondary_foreground = "#D9D9D9"

      [colors.grid.item]
      background = "#292929"
      hover = { outline = "#707070" }
      selection = { outline = "#D1C9FF" }
    '';

    "vicinae/themes/pond-hazel.toml".text = ''
      [meta]
      name = "Pond Hazel"
      description = "Warm Pond Hazel theme"
      variant = "dark"
      inherits = "vicinae-dark"

      [colors.core]
      accent = "#D1C9FF"
      accent_foreground = "#1C1A0C"
      background = "#2C271B"
      foreground = "#FFF7E9"
      secondary_background = "#3D3322"
      border = "#45372B"

      [colors.main_window]
      border = "#5A4A35"
      footer = { background = "#221B15" }

      [colors.input]
      border = "#45372B"
      border_focus = "#D1C9FF"

      [colors.list.item.selection]
      background = "#4A3E2A"
      foreground = "#FFF7E9"
      secondary_background = "#4A3E2A"
      secondary_foreground = "#FFF3E0"

      [colors.grid.item]
      background = "#3D3322"
      hover = { outline = "#806B46" }
      selection = { outline = "#D1C9FF" }
    '';

    "vicinae/themes/pond-wisteria.toml".text = ''
      [meta]
      name = "Pond Wisteria"
      description = "Pond Wisteria theme"
      variant = "dark"
      inherits = "vicinae-dark"

      [colors.core]
      accent = "#D8B9FD"
      accent_foreground = "#1B1B33"
      background = "#1B1B33"
      foreground = "#FFF7E9"
      secondary_background = "#271D31"
      border = "#453A55"

      [colors.main_window]
      border = "#453A55"
      footer = { background = "#1D1C37" }

      [colors.input]
      border = "#453A55"
      border_focus = "#D8B9FD"

      [colors.list.item.selection]
      background = "#3A3256"
      foreground = "#FFF7E9"
      secondary_background = "#3A3256"
      secondary_foreground = "#D1C9FF"

      [colors.grid.item]
      background = "#271D31"
      hover = { outline = "#D8B9FD" }
      selection = { outline = "#D1C9FF" }
    '';

    "vicinae/themes/pond-north.toml".text = ''
      [meta]
      name = "Pond North"
      description = "Pond North theme"
      variant = "dark"
      inherits = "vicinae-dark"

      [colors.core]
      accent = "#99DAEE"
      accent_foreground = "#081015"
      background = "#102025"
      foreground = "#E0F1FB"
      secondary_background = "#0F171A"
      border = "#29383E"

      [colors.main_window]
      border = "#29383E"
      footer = { background = "#081015" }

      [colors.input]
      border = "#29383E"
      border_focus = "#99DAEE"

      [colors.list.item.selection]
      background = "#1E353D"
      foreground = "#E0F1FB"
      secondary_background = "#1E353D"
      secondary_foreground = "#B4C7E8"

      [colors.grid.item]
      background = "#182B31"
      hover = { outline = "#99DAEE" }
      selection = { outline = "#D1C9FF" }
    '';
  };

  # Configure Vicinae blur, opacity, rounding, and default Pond theme while keeping settings.json mutable
  home.activation.pondVicinaeConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
        vicinae_cfg="${config.xdg.configHome}/vicinae/settings.json"
        mkdir -p "$(dirname "$vicinae_cfg")"
        ${pkgs.python3}/bin/python3 - "$vicinae_cfg" <<'PY'
    import json, pathlib, re, sys
    p = pathlib.Path(sys.argv[1])
    raw = p.read_text() if p.exists() else "{}"
    clean = "\n".join(line for line in raw.splitlines() if not re.match(r"^\s*//", line))
    try:
        data = json.loads(clean or "{}")
    except json.JSONDecodeError:
        data = {}
    lw = data.setdefault("launcher_window", {})
    lw.setdefault("opacity", 0.8)
    lw.setdefault("material", "blur")
    lw.setdefault("rounding", 16)
    lw.setdefault("compact_mode", {}).setdefault("enabled", True)
    td = data.setdefault("theme", {}).setdefault("dark", {})
    if not td.get("name") or td.get("name") == "vicinae-dark":
        td["name"] = "pond-daylight"
    p.write_text(json.dumps(data, indent=2) + "\n")
    PY
  '';

  programs.kitty.extraConfig = ''
    include current-theme.conf
    watcher ${pondPkg}/share/pond-interface/config/kitty/agent-status.py
  '';

  programs.niri = {
    settings = {
      prefer-no-csd = true;
      screenshot-path = null;

      hotkey-overlay.skip-at-startup = true;

      environment = {
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
        QT_QPA_PLATFORM = "wayland";
        QT_QPA_PLATFORMTHEME = "gtk3";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        XDG_CURRENT_DESKTOP = "niri";
        XDG_SESSION_TYPE = "wayland";
        QML_IMPORT_PATH = qmlPath;
        QML2_IMPORT_PATH = qmlPath;
      };

      cursor = {
        theme = "capitaine-cursors";
        size = 24;
      };

      outputs."eDP-1".scale = 1.25;

      spawn-at-startup = [
        {sh = "${pkgs.dbus}/bin/dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE";}
        {sh = "qs -c pond-shell";}
        {command = ["python3" "${pondPkg}/share/pond-interface/shell/settings/display/control.py" "publish"];}
        {command = ["vicinae" "server"];}
      ];

      input = {
        keyboard.numlock = true;
        touchpad = {
          tap = true;
          natural-scroll = true;
        };
        mouse = {
          accel-profile = "flat";
          accel-speed = -0.5;
        };
        workspace-auto-back-and-forth = true;
      };

      layout = {
        gaps = 10;
        center-focused-column = "never";
        always-center-single-column = true;
        background-color = "transparent";

        focus-ring = {
          width = 2;
          active.color = "#8a8a8a99";
          inactive.color = "#50505055";
        };

        border.enable = false;

        preset-column-widths = [
          {proportion = 0.33333;}
          {proportion = 0.5;}
          {proportion = 0.66667;}
        ];
      };

      animations = {
        workspace-switch.kind.spring = {
          damping-ratio = 1.0;
          stiffness = 1000;
          epsilon = 0.0001;
        };
        window-open.kind.easing = {
          duration-ms = 200;
          curve = "ease-out-quad";
        };
        window-close.kind.easing = {
          duration-ms = 200;
          curve = "ease-out-cubic";
        };
        horizontal-view-movement.kind.spring = {
          damping-ratio = 1.0;
          stiffness = 900;
          epsilon = 0.0001;
        };
        window-movement.kind.spring = {
          damping-ratio = 1.0;
          stiffness = 800;
          epsilon = 0.0001;
        };
        window-resize.kind.spring = {
          damping-ratio = 1.0;
          stiffness = 1000;
          epsilon = 0.0001;
        };
        config-notification-open-close.kind.spring = {
          damping-ratio = 0.6;
          stiffness = 1200;
          epsilon = 0.001;
        };
        screenshot-ui-open.kind.easing = {
          duration-ms = 300;
          curve = "ease-out-quad";
        };
        overview-open-close.kind.spring = {
          damping-ratio = 1.0;
          stiffness = 900;
          epsilon = 0.0001;
        };
      };

      gestures = {
        hot-corners.enable = false;
        dnd-edge-view-scroll.max-speed = 0;
      };

      debug.honor-xdg-activation-with-invalid-serial = [];

      layer-rules = [
        {
          matches = [{namespace = "^pond-wallpaper$";}];
          place-within-backdrop = true;
        }
      ];

      window-rules = [
        {
          geometry-corner-radius = {
            top-left = 12.0;
            top-right = 12.0;
            bottom-left = 12.0;
            bottom-right = 12.0;
          };
          clip-to-geometry = true;
        }
        {
          matches = [{app-id = "steam";}];
          excludes = [{title = "^[Ss]team$";}];
          open-floating = true;
        }
        {
          matches = [
            {
              app-id = "steam";
              title = "^notificationtoasts_\\d+_desktop$";
            }
          ];
          default-floating-position = {
            x = 10;
            y = 10;
            relative-to = "bottom-right";
          };
          open-focused = false;
        }
      ];

      binds = {
        "Mod+Shift+Escape".action.show-hotkey-overlay = [];

        # Applications
        "Mod+T" = {
          hotkey-overlay.title = "Open Terminal: Ghostty";
          action.spawn = ["ghostty"];
        };
        "Mod+E" = {
          hotkey-overlay.title = "File Manager: Nautilus";
          action.spawn = ["nautilus"];
        };
        "Mod+D" = {
          repeat = false;
          hotkey-overlay.title = "Open Launcher";
          action.spawn = ["vicinae" "toggle"];
        };
        "Mod+V" = {
          repeat = false;
          hotkey-overlay.title = "Open Clipboard History";
          action.spawn = ["vicinae" "vicinae://launch/clipboard/history?toggle=true"];
        };
        "Mod+Period" = {
          repeat = false;
          hotkey-overlay.title = "Search Emojis";
          action.spawn = ["vicinae" "vicinae://launch/core/search-emojis?toggle=true"];
        };
        "Mod+K" = {
          hotkey-overlay.title = "Switch Keyboard Language";
          action.switch-layout = "next";
        };
        "Mod+L" = {
          hotkey-overlay.title = "Lock Screen";
          action.spawn-sh = "qs -p ${pondPkg}/share/pond-interface/lockscreen ipc call lockscreen lock || qs -d -p ${pondPkg}/share/pond-interface/lockscreen";
        };
        "Mod+B" = {
          repeat = false;
          hotkey-overlay.title = "Expand/Collapse Sidebar";
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "sidebar" "toggle"];
        };
        "Mod+Comma" = {
          repeat = false;
          hotkey-overlay.title = "Toggle Settings";
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "settings" "toggle"];
        };

        # Media Controls
        "XF86AudioRaiseVolume" = {
          allow-when-locked = true;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "volume" "increase"];
        };
        "XF86AudioLowerVolume" = {
          allow-when-locked = true;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "volume" "decrease"];
        };
        "XF86AudioMute" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "volume" "muteOutput"];
        };
        "XF86AudioMicMute" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "volume" "muteInput"];
        };
        "XF86AudioNext" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "media" "next"];
        };
        "XF86AudioPrev" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "media" "previous"];
        };
        "XF86AudioPlay" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "media" "playPause"];
        };
        "XF86AudioPause" = {
          allow-when-locked = true;
          repeat = false;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "media" "playPause"];
        };

        # Brightness Controls
        "XF86MonBrightnessUp" = {
          allow-when-locked = true;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "brightness" "increase"];
        };
        "XF86MonBrightnessDown" = {
          allow-when-locked = true;
          action.spawn = ["qs" "-c" "pond-shell" "ipc" "call" "brightness" "decrease"];
        };

        # Window Movement and Focus
        "Mod+Q".action.close-window = [];

        "Mod+Left".action.focus-column-left = [];
        "Mod+Right".action.focus-column-right = [];
        "Mod+Up".action.focus-window-or-workspace-up = [];
        "Mod+Down".action.focus-window-or-workspace-down = [];

        "Mod+Ctrl+Left".action.move-column-left = [];
        "Mod+Ctrl+Right".action.move-column-right = [];
        "Mod+Ctrl+Up".action.move-window-up-or-to-workspace-up = [];
        "Mod+Ctrl+Down".action.move-window-down-or-to-workspace-down = [];

        "Mod+Home".action.focus-column-first = [];
        "Mod+End".action.focus-column-last = [];
        "Mod+Ctrl+Home".action.move-column-to-first = [];
        "Mod+Ctrl+End".action.move-column-to-last = [];

        "Mod+Shift+Left".action.focus-monitor-left = [];
        "Mod+Shift+Right".action.focus-monitor-right = [];
        "Mod+Shift+Up".action.focus-monitor-up = [];
        "Mod+Shift+Down".action.focus-monitor-down = [];

        "Mod+Shift+Ctrl+Left".action.move-column-to-monitor-left = [];
        "Mod+Shift+Ctrl+Right".action.move-column-to-monitor-right = [];
        "Mod+Shift+Ctrl+Up".action.move-column-to-monitor-up = [];
        "Mod+Shift+Ctrl+Down".action.move-column-to-monitor-down = [];

        # Workspace Switching
        "Mod+WheelScrollDown" = {
          cooldown-ms = 10;
          action.focus-workspace-down = [];
        };
        "Mod+WheelScrollUp" = {
          cooldown-ms = 10;
          action.focus-workspace-up = [];
        };
        "Mod+Ctrl+WheelScrollDown" = {
          cooldown-ms = 10;
          action.move-column-to-workspace-down = [];
        };
        "Mod+Ctrl+WheelScrollUp" = {
          cooldown-ms = 10;
          action.move-column-to-workspace-up = [];
        };

        "Mod+WheelScrollRight".action.focus-column-right = [];
        "Mod+WheelScrollLeft".action.focus-column-left = [];
        "Mod+Ctrl+WheelScrollRight".action.move-column-right = [];
        "Mod+Ctrl+WheelScrollLeft".action.move-column-left = [];

        "Mod+Shift+WheelScrollDown".action.focus-column-right = [];
        "Mod+Shift+WheelScrollUp".action.focus-column-left = [];
        "Mod+Ctrl+Shift+WheelScrollDown".action.move-column-right = [];
        "Mod+Ctrl+Shift+WheelScrollUp".action.move-column-left = [];

        "Mod+1".action.focus-workspace = 1;
        "Mod+2".action.focus-workspace = 2;
        "Mod+3".action.focus-workspace = 3;
        "Mod+4".action.focus-workspace = 4;
        "Mod+5".action.focus-workspace = 5;
        "Mod+6".action.focus-workspace = 6;
        "Mod+7".action.focus-workspace = 7;
        "Mod+8".action.focus-workspace = 8;
        "Mod+9".action.focus-workspace = 9;

        "Mod+Ctrl+1".action.move-column-to-workspace = 1;
        "Mod+Ctrl+2".action.move-column-to-workspace = 2;
        "Mod+Ctrl+3".action.move-column-to-workspace = 3;
        "Mod+Ctrl+4".action.move-column-to-workspace = 4;
        "Mod+Ctrl+5".action.move-column-to-workspace = 5;
        "Mod+Ctrl+6".action.move-column-to-workspace = 6;
        "Mod+Ctrl+7".action.move-column-to-workspace = 7;
        "Mod+Ctrl+8".action.move-column-to-workspace = 8;
        "Mod+Ctrl+9".action.move-column-to-workspace = 9;

        "Mod+Tab".action.focus-workspace-previous = [];

        # Layout Controls
        "Mod+Ctrl+F".action.expand-column-to-available-width = [];
        "Mod+C".action.center-column = [];
        "Mod+Ctrl+C".action.center-visible-columns = [];
        "Mod+Minus".action.set-column-width = "-10%";
        "Mod+Equal".action.set-column-width = "+10%";
        "Mod+Plus".action.set-column-width = "+10%";
        "Mod+Shift+Minus".action.set-window-height = "-10%";
        "Mod+Shift+Equal".action.set-window-height = "+10%";
        "Mod+Shift+Plus".action.set-window-height = "+10%";

        # Modes
        "Mod+Shift+T".action.toggle-window-floating = [];
        "Mod+F".action.fullscreen-window = [];
        "Mod+W".action.toggle-column-tabbed-display = [];
        "Mod+O" = {
          repeat = false;
          action.toggle-overview = [];
        };

        # Screenshots
        "Mod+S".action.screenshot = [];
        "Mod+Shift+S".action.screenshot = [];

        # Emergency Escape Key
        "Mod+Escape" = {
          allow-inhibiting = false;
          action.toggle-keyboard-shortcuts-inhibit = [];
        };

        # Exit / Power
        "Ctrl+Alt+Delete".action.quit = [];
        "Mod+Shift+P".action.power-off-monitors = [];
      };
    };

    # Append Niri 26.x background-effect rules to the rendered settings without overriding them
    config =
      options.programs.niri.config.default
      ++ (with inputs.niri.lib.kdl; [
        (plain "window-rule" [
          (leaf "match" {app-id = "kitty";})
          (plain "background-effect" [
            (leaf "blur" true)
            (leaf "xray" false)
          ])
        ])
        (plain "layer-rule" [
          (leaf "match" {namespace = "^pond-((sidebar|volume|brightness|keyboard)$|calendar-|battery-|notification-|settings-)";})
          (leaf "match" {namespace = "^vicinae$";})
          (plain "background-effect" [
            (leaf "xray" false)
            (leaf "saturation" 1.0)
          ])
        ])
      ]);
  };
}
