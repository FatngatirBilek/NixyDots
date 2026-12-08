{
  lib,
  stdenv,
  cmake,
  ninja,
  pkg-config,
  qt6,
  kdePackages,
  wayland,
  src,
}:
stdenv.mkDerivation {
  pname = "pond-interface";
  version = "unstable";
  inherit src;

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    kdePackages.networkmanager-qt
    wayland
  ];

  dontWrapQtApps = true;

  cmakeFlags = [
    "-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON"
  ];

  postPatch = ''
    # Replace hardcoded Arch /usr/share/pond-interface and /etc/skel paths
    for f in \
      shell/shell.qml \
      shell/settings/session.py \
      config/applications/pond-manual.desktop \
      config/fastfetch/config.jsonc \
      config/kitty/etc/kitty.conf \
      config/niri/shell/config.kdl \
      config/niri/cfg/keybinds.kdl
    do
      substituteInPlace "$f" \
        --replace-quiet "/usr/share/pond-interface" "$out/share/pond-interface"
    done

    substituteInPlace shell/settings/system/keybinds.py \
      --replace-quiet "/etc/skel/.config/niri/cfg/keybinds.kdl" "$out/share/pond-interface/config/niri/cfg/keybinds.kdl"

    # Replace hardcoded /usr/bin/* paths with PATH lookups
    substituteInPlace shell/wifi/State.qml \
      --replace-quiet '"/usr/bin/nmcli"' '"nmcli"' \
      --replace-quiet '"/usr/bin/iw"' '"iw"'

    substituteInPlace lockscreen/session/Shell.qml \
      --replace-quiet '"/usr/bin/systemctl"' '"systemctl"'

    substituteInPlace lockscreen/session/SessionInfo.qml \
      --replace-quiet '"/usr/bin/id"' '"id"' \
      --replace-quiet '"/usr/bin/getent"' '"getent"'

    substituteInPlace shell/settings/system/control.py \
      --replace-quiet "'/usr/bin/timedatectl'" "'timedatectl'"

    substituteInPlace config/niri/shell/config.kdl \
      --replace-quiet '"/usr/bin/vicinae"' '"vicinae"' \
      --replace-quiet '"/usr/bin/qs' '"qs'

    substituteInPlace config/niri/cfg/keybinds.kdl \
      --replace-quiet '"/usr/bin/vicinae"' '"vicinae"' \
      --replace-quiet '"/usr/bin/qs' '"qs'

    # Unblock bluetooth via rfkill before powering adapter on
    substituteInPlace shell/bluetooth/actions.py \
      --replace-quiet "import sys" "import subprocess
import sys" \
      --replace-quiet "            if action == 'power':" "            if action == 'power':
                if bool(job.get('enabled')):
                    subprocess.run(['rfkill', 'unblock', 'bluetooth'], check=False)"

    # Allow Escape key to close Wi-Fi, Audio, and Bluetooth panels
    substituteInPlace shell/Sidebar.qml \
      --replace-quiet "WlrLayershell.keyboardFocus: workspacesCard.dragSession.active" "WlrLayershell.keyboardFocus: workspacesCard.dragSession.active || root.panelOpen
  onActivePanelChanged: if (activePanel) activePanel.forceActiveFocus()"

    substituteInPlace shell/CardStack.qml \
      --replace-quiet "  width: 336" "  Keys.onEscapePressed: closeAll()
  width: 336"

    # Fix Vicinae theme switching for Daylight (pond-daylight) and Unthemed (vicinae-dark)
    substituteInPlace shell/settings/appearance/State.qml \
      --replace-quiet 'const themed = ["hazel", "wisteria", "north"].includes(result.theme);' 'const themed = ["daylight", "hazel", "wisteria", "north"].includes(result.theme);' \
      --replace-quiet 'themed ? "pond-" + result.theme : "default"' 'themed ? "pond-" + result.theme : "vicinae-dark"'
  '';

  postBuild = ''
    cmake -S ../screenshot/native -B screenshot-native -G Ninja -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
    cmake --build screenshot-native
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/pond-interface"
    cp -r ../shell ../lockscreen ../wallpaper ../screenshot ../config "$out/share/pond-interface/"

    # Install compiled Pond.System QML module
    mkdir -p "$out/lib/qt-6/qml/Pond"
    cp -r Pond/System "$out/lib/qt-6/qml/Pond/System"
    cp -P libpond_system.so* "$out/lib/qt-6/qml/Pond/System/"

    # Expose Pond.Wallpaper and Pond.Daylight QML modules
    ln -s "$out/share/pond-interface/wallpaper/desktop" "$out/lib/qt-6/qml/Pond/Wallpaper"
    ln -s "$out/share/pond-interface/wallpaper/daylight" "$out/lib/qt-6/qml/Pond/Daylight"

    # Expose Pond.Screenshot and compiled Pond.Screenshot.Native QML modules
    mkdir -p "$out/lib/qt-6/qml/Pond/Screenshot"
    for item in "$out/share/pond-interface/screenshot"/*; do
      base="$(basename "$item")"
      if [ "$base" != "native" ]; then
        ln -s "$item" "$out/lib/qt-6/qml/Pond/Screenshot/$base"
      fi
    done
    cp -r screenshot-native/Pond/Screenshot/Native "$out/lib/qt-6/qml/Pond/Screenshot/Native"
    cp -P screenshot-native/libpond_screenshot_drag.so* "$out/lib/qt-6/qml/Pond/Screenshot/Native/"

    # Desktop entry
    mkdir -p "$out/share/applications"
    cp "$out/share/pond-interface/config/applications/pond-manual.desktop" "$out/share/applications/"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Pond desktop interface for Niri (Quickshell, lockscreen, wallpaper, configs)";
    homepage = "https://github.com/bflycomputer/pond-interface";
    license = licenses.bsd3;
    platforms = platforms.linux;
  };
}
