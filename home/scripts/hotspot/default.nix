# - ## Hotspot
#-
#- Toggle 2.4 GHz Wi-Fi AP (`NixHotspot`) for ESP32 / IoT practice without
#- locking your laptop's Wi-Fi to 2.4 GHz permanently.
#-
#- - `hotspot` / `hotspot toggle` - Toggle between ESP32 AP mode and normal 5 GHz Wi-Fi
#- - `hotspot on` - Switch active Wi-Fi to 2.4 GHz, detect its channel, and start AP on that exact channel
#- - `hotspot off` - Stop AP and restore active Wi-Fi band (auto/5 GHz)
#- - `hotspot status` - Show AP service, `iw dev` channels, and connected stations
{pkgs, ...}: let
  hotspot =
    pkgs.writeShellScriptBin "hotspot"
    # bash
    ''
      set -euo pipefail

      WIFI_IFACE="wlp0s20f3"
      AP_SSID="NixHotspot"
      AP_PASS="passwordkuat123"
      UNIT_NAME="hotspot-ap"
      STATE_CONN="/tmp/hotspot-last-wifi"
      STATE_BAND="/tmp/hotspot-last-band"

      RED=$'\033[0;31m'
      GREEN=$'\033[0;32m'
      YELLOW=$'\033[1;33m'
      BLUE=$'\033[0;34m'
      BOLD=$'\033[1m'
      RESET=$'\033[0m'

      get_active_wifi() {
        nmcli -t -f NAME,TYPE,DEVICE connection show --active \
          | awk -F: -v dev="$WIFI_IFACE" '$2 == "802-11-wireless" && $3 == dev {print $1; exit}'
      }

      get_wifi_channel() {
        iw dev "$WIFI_IFACE" info 2>/dev/null | awk '/channel/ {print $2; exit}'
      }

      is_ap_active() {
        systemctl is-active --quiet "$UNIT_NAME" 2>/dev/null || systemctl is-active --quiet create_ap 2>/dev/null
      }

      wait_wifi_ready() {
        local i state
        for i in {1..40}; do
          state=$(nmcli -t -f DEVICE,STATE device status | awk -F: -v dev="$WIFI_IFACE" '$1 == dev {print $2; exit}')
          if [[ -n "$state" && "$state" != "unmanaged" && "$state" != "unavailable" ]]; then
            return 0
          fi
          sleep 0.5
        done
        return 1
      }

      ensure_wifi_connected() {
        local conn="$1"
        if ! wait_wifi_ready; then
          echo "''${YELLOW}Warning: $WIFI_IFACE still unavailable in NetworkManager.''${RESET}"
          return 1
        fi

        local state
        state=$(nmcli -t -f DEVICE,STATE device status | awk -F: -v dev="$WIFI_IFACE" '$1 == dev {print $2; exit}')
        if [[ "$state" == "connected" ]]; then
          return 0
        fi

        echo "''${BLUE}Reconnecting ''${BOLD}$conn''${RESET}''${BLUE} on $WIFI_IFACE...''${RESET}"
        nmcli connection up "$conn" ifname "$WIFI_IFACE" >/dev/null || true
      }

      cmd_on() {
        local conn chan internet_iface
        sudo systemctl stop "$UNIT_NAME" 2>/dev/null || true
        sudo systemctl stop create_ap 2>/dev/null || true

        conn=$(get_active_wifi || true)
        internet_iface="$WIFI_IFACE"

        if [[ -n "$conn" ]]; then
          if [[ ! -f "$STATE_CONN" ]]; then
            local prev_band
            prev_band=$(nmcli -g 802-11-wireless.band connection show "$conn" 2>/dev/null || echo "")
            echo "$conn" > "$STATE_CONN"
            echo "$prev_band" > "$STATE_BAND"
          fi

          echo "''${BLUE}Switching ''${BOLD}$conn''${RESET}''${BLUE} to 2.4 GHz (bg) so AP & Wi-Fi share 1 channel...''${RESET}"
          nmcli connection modify "$conn" 802-11-wireless.band bg
          nmcli connection up "$conn" ifname "$WIFI_IFACE" >/dev/null
          sleep 1
          chan=$(get_wifi_channel || true)
        else
          echo "''${YELLOW}No active Wi-Fi on $WIFI_IFACE; starting AP on channel 11.''${RESET}"
          chan="11"
        fi

        if [[ -z "''${chan:-}" ]]; then
          chan="11"
        fi

        echo "''${BLUE}Starting ''${BOLD}$AP_SSID''${RESET}''${BLUE} on channel $chan (2.4 GHz)...''${RESET}"
        sudo systemd-run --unit="$UNIT_NAME" --description="ESP32 Hotspot ($AP_SSID)" \
          "$(command -v create_ap)" --freq-band 2.4 -c "$chan" "$WIFI_IFACE" "$internet_iface" "$AP_SSID" "$AP_PASS" >/dev/null

        local i
        for i in {1..20}; do
          ip link show ap0 >/dev/null 2>&1 && break
          sleep 0.5
        done

        if [[ -n "$conn" ]]; then
          echo "''${BLUE}Waiting for NetworkManager to re-acquire $WIFI_IFACE (~10s)...''${RESET}"
          ensure_wifi_connected "$conn"
        fi

        echo "''${GREEN}Hotspot ON.''${RESET}"
        cmd_status
      }

      cmd_off() {
        echo "''${BLUE}Stopping hotspot...''${RESET}"
        sudo systemctl stop "$UNIT_NAME" 2>/dev/null || true
        sudo systemctl stop create_ap 2>/dev/null || true
        sleep 2

        if [[ -f "$STATE_CONN" ]]; then
          local conn prev_band
          conn=$(cat "$STATE_CONN")
          prev_band=$(cat "$STATE_BAND" 2>/dev/null || echo "")
          rm -f "$STATE_CONN" "$STATE_BAND"

          echo "''${BLUE}Waiting for NetworkManager to re-acquire $WIFI_IFACE (~10s)...''${RESET}"
          wait_wifi_ready || true
          echo "''${BLUE}Restoring ''${BOLD}$conn''${RESET}''${BLUE} band to ''${prev_band:-auto (5 GHz/2.4 GHz)}...''${RESET}"
          nmcli connection modify "$conn" 802-11-wireless.band "$prev_band"
          if ! nmcli connection up "$conn" ifname "$WIFI_IFACE" >/dev/null 2>&1; then
            sleep 2
            nmcli connection up "$conn" ifname "$WIFI_IFACE" >/dev/null || true
          fi
        fi

        echo "''${GREEN}Hotspot OFF (normal Wi-Fi mode restored).''${RESET}"
      }

      cmd_status() {
        local state
        if systemctl is-active --quiet "$UNIT_NAME" 2>/dev/null; then
          state="active ($UNIT_NAME)"
        elif systemctl is-active --quiet create_ap 2>/dev/null; then
          state="active (create_ap)"
        else
          state="inactive"
        fi
        echo "''${BOLD}Hotspot service:''${RESET} $state"
        echo ""
        echo "''${BOLD}Interfaces (iw dev):''${RESET}"
        iw dev | awk '/Interface|ssid|type|channel/ {print}'
        if ip link show ap0 >/dev/null 2>&1; then
          echo ""
          echo "''${BOLD}Connected stations (ap0):''${RESET}"
          iw dev ap0 station dump || true
        fi
      }

      cmd_toggle() {
        if is_ap_active; then
          cmd_off
        else
          cmd_on
        fi
      }

      case "''${1:-toggle}" in
        on|esp32)
          cmd_on
          ;;
        off|normal)
          cmd_off
          ;;
        toggle)
          cmd_toggle
          ;;
        status)
          cmd_status
          ;;
        -h|--help|help)
          echo "Usage: hotspot [toggle|on|off|status]"
          echo "  toggle (default) : Switch between ESP32 2.4 GHz AP mode and normal Wi-Fi"
          echo "  on | esp32       : Force active Wi-Fi to 2.4 GHz and start AP on the same channel"
          echo "  off | normal     : Stop AP and restore Wi-Fi band to auto (5 GHz)"
          echo "  status           : Show AP service, iw dev channels, and connected stations"
          ;;
        *)
          echo "''${RED}Unknown command: $1''${RESET}" >&2
          echo "Usage: hotspot [toggle|on|off|status]" >&2
          exit 1
          ;;
      esac
    '';
in {
  home.packages = [hotspot];
}
