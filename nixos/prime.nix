{pkgs, ...}: {
  hardware.nvidia = {
    powerManagement = {
      # finegrained = true enables NVIDIA runtime D3 (RTD3) power management —
      # the dGPU fully powers off when no app is using it.
      #
      # This requires offload mode (NOT sync mode). In sync mode the dGPU
      # is always driving at least one output, so RTD3 can never engage.
      finegrained = true;
    };

    prime = {
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";

      # Offload mode: Intel iGPU drives everything by default (built-in display,
      # compositing). NVIDIA only wakes up when explicitly requested via
      # `nvidia-offload` or when an app uses the PRIME render offload API
      # (e.g. DRI_PRIME=1, or __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia).
      #
      # Combined with powerManagement.finegrained = true, the dGPU enters D3
      # (full power-off) when idle — saving 5–15 W continuously on battery.
      #
      # We use a custom nvidia-offload wrapper instead of enableOffloadCmd
      # because the built-in one doesn't unset __EGL_VENDOR_LIBRARY_FILENAMES —
      # which we set globally to keep Mesa-only EGL in the Hyprland session
      # (prevents libEGL_nvidia.so from holding /dev/nvidiactl open).
      # The custom wrapper unsets that var so GLVND finds both ICDs normally.
      offload = {
        enable = true;
        enableOffloadCmd = false; # replaced by custom wrapper below
      };
    };
  };

  # Keep an explicit offload helper for applications that should render on the
  # NVIDIA GPU. This is not used to launch the Rikka compositor itself.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "nvidia-offload" ''
      export __NV_PRIME_RENDER_OFFLOAD=1
      export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
      export __GLX_VENDOR_LIBRARY_NAME=nvidia
      export __VK_LAYER_NV_optimus=NVIDIA_only
      unset __EGL_VENDOR_LIBRARY_FILENAMES
      unset VK_DRIVER_FILES
      exec "$@"
    '')
  ];

  # Compatibility layer for Rikka on Intel + NVIDIA hybrid (PRIME) laptops:
  # In hybrid mode, rikka-compositor renders on the Intel iGPU (primary display),
  # while rikka-shell enumerates all Vulkan ICDs and picks the NVIDIA dGPU
  # (DISCRETE_GPU > INTEGRATED_GPU), failing to export compatible dmabufs
  # ("compositor accepts no buffer format this GPU can export").
  # Narrowing VK_DRIVER_FILES to Intel at Rikka session login keeps compositor and
  # shell on the same iGPU, leaves discrete-only boots (no 0x8086 DRM node)
  # untouched, and still allows per-app dGPU rendering via nvidia-offload.
  environment.loginShellInit = ''
    if [ -z "''${VK_DRIVER_FILES:-}" ] && { [ "''${XDG_SESSION_DESKTOP:-}" = "rikka" ] || [ "''${XDG_CURRENT_DESKTOP:-}" = "rikka" ]; }; then
      _rikka_drm_vendors=""
      for _rikka_drm_card in /sys/class/drm/card0 /sys/class/drm/card1 /sys/class/drm/card2 /sys/class/drm/card3; do
        if [ -r "$_rikka_drm_card/device/vendor" ]; then
          _rikka_drm_vendors="$_rikka_drm_vendors $(cat "$_rikka_drm_card/device/vendor" 2>/dev/null || true)"
        fi
      done
      case "$_rikka_drm_vendors" in
        *0x8086*)
          case "$_rikka_drm_vendors" in
            *0x10de*)
              export VK_DRIVER_FILES="/run/opengl-driver/share/vulkan/icd.d/intel_icd.x86_64.json"
              ;;
          esac
          ;;
      esac
      unset _rikka_drm_vendors _rikka_drm_card
    fi
  '';
}
