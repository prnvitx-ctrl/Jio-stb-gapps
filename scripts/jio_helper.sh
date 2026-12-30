#!/usr/bin/env bash
# Interactive Helper for Jio STB (JHSD200 / JHSC200) — Android 11 / Amlogic g12a
# Works on Termux (Android), Linux, macOS, and WSL.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAPPS_URL="https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases/latest/download/Gapps-Bundle-Android-11.zip"

if [ -n "${PREFIX:-}" ]; then
  mkdir -p "$PREFIX/tmp"
  export TMPDIR="$PREFIX/tmp"
fi

adb_stb() {
  adb -s "$TARGET" "$@"
}

calc_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum | awk '{print $1}'
  else
    shasum -a 256 | awk '{print $1}'
  fi
}

check_deps() {
  for bin in adb curl unzip python3 gzip; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      echo "[x] Missing required tool: $bin"
      echo "    Install prerequisites from README first."
      exit 1
    fi
  done
}

connect_stb() {
  if [ -z "${STB_IP:-}" ]; then
    read -rp "Enter Jio STB IP address (e.g. 192.168.29.xxx): " STB_IP
  fi
  TARGET="${STB_IP}:5555"
  echo "[*] Connecting to $TARGET ..."
  adb connect "$TARGET"
  if ! adb devices | grep -q "${TARGET}[[:space:]]*device"; then
    echo "[!] Device not authorized or offline. Accept USB debugging popup on TV or verify IP."
    return 1
  fi
  echo "[+] Connected to $TARGET"
  return 0
}

check_root() {
  if ! adb_stb shell "su -c id" 2>/dev/null | grep -q "uid=0"; then
    echo "[x] Magisk root (su) not detected. Complete Steps 2-4 (Unlock + Magisk) first and grant su on TV."
    return 1
  fi
  return 0
}

opt_compat_check() {
  echo ""
  echo "=== Hardware Compatibility Check ==="
  MODEL="$(adb_stb shell getprop ro.product.model | tr -d '\r')"
  DEVICE="$(adb_stb shell getprop ro.product.device | tr -d '\r')"
  ANDROID="$(adb_stb shell getprop ro.build.version.release | tr -d '\r')"
  BUILD="$(adb_stb shell getprop ro.build.fingerprint | tr -d '\r')"
  ABI="$(adb_stb shell getprop ro.product.cpu.abi | tr -d '\r')"
  HARDWARE="$(adb_stb shell getprop ro.hardware | tr -d '\r')"
  KERNEL="$(adb_stb shell uname -r | tr -d '\r')"
  VBOOT="$(adb_stb shell getprop ro.boot.verifiedbootstate | tr -d '\r')"
  COMPAT="$(adb_stb shell "cat /proc/device-tree/compatible 2>/dev/null" | tr '\0' ' ' | tr -d '\r')"
  if [ -z "$COMPAT" ]; then
    COMPAT="$(adb_stb shell "su -c 'cat /proc/device-tree/compatible' 2>/dev/null" | tr '\0' ' ' | tr -d '\r')"
  fi

  echo "Model:      $MODEL"
  echo "Device:     $DEVICE"
  echo "Android:    $ANDROID"
  echo "ABI:        $ABI"
  echo "Hardware:   $HARDWARE"
  echo "Kernel:     $KERNEL"
  echo "VBoot:      $VBOOT"
  echo "Build:      $BUILD"
  if [ -n "$COMPAT" ]; then
    echo "Compatible: $COMPAT"
  else
    echo "Compatible: (requires root — verified via ro.hardware)"
  fi
  echo ""

  DT_OK=1
    if [ -n "$COMPAT" ] && ! echo "$COMPAT" | grep -qiE "amlogic,[[:space:]]*g12a"; then
    DT_OK=0
  fi

  if { [ "$MODEL" = "JHSD200" ] || [ "$MODEL" = "JHSC200" ]; } \
     && [ "$ANDROID" = "11" ] \
     && [ "$ABI" = "armeabi-v7a" ] \
     && [ "$HARDWARE" = "amlogic" ] \
     && [ "$DT_OK" -eq 1 ]; then
    echo "[+] PASS: Supported device detected ($MODEL, Android 11, armeabi-v7a, Amlogic)."
  else
    echo "[!] WARNING: Device does NOT match JHSD200/JHSC200 + Android 11 + armeabi-v7a + Amlogic g12a."
    echo "    Do NOT flash files from this repo on unsupported hardware."
  fi
}


opt_full_backup() {
  check_root || return
  if [ -n "${PREFIX:-}" ] && [ -w "/sdcard/Download" ]; then
    BAK_DIR="/sdcard/Download/jio_stb_stock_bak"
  else
    BAK_DIR="$HOME/jio_stb_stock_bak"
  fi
  mkdir -p "$BAK_DIR"

  echo "[*] Saving backups to: $BAK_DIR"
  if [ -d "$HOME/jio-stb-root-tools/backups" ]; then
    cp -r "$HOME/jio-stb-root-tools/backups" "$BAK_DIR/toolkit_backups" 2>/dev/null || true
    echo "[+] Copied toolkit backups (env_part.bin / boot_stock.img)."
  fi

  echo "[*] Dumping boot, dtbo, recovery, vbmeta..."
  adb_stb shell 'su -c "mkdir -p /data/local/tmp/jio_bak && for p in boot dtbo recovery vbmeta; do dd if=/dev/block/by-name/$p of=/data/local/tmp/jio_bak/${p}.img bs=1M; done && chmod 644 /data/local/tmp/jio_bak/*"'
  adb_stb pull /data/local/tmp/jio_bak/. "$BAK_DIR/"
  adb_stb shell 'su -c "rm -rf /data/local/tmp/jio_bak"'

  echo "[*] Streaming compressed super partition (~900 MiB, please wait)..."
  adb_stb exec-out 'su -c "dd if=/dev/block/by-name/super bs=4M 2>/dev/null"' | gzip -1 > "$BAK_DIR/super.img.gz"

  echo "[*] Verifying SHA-256 checksum..."
  LOCAL_HASH="$(gzip -dc "$BAK_DIR/super.img.gz" | calc_sha256)"
  STB_HASH="$(adb_stb shell 'su -c "sha256sum /dev/block/by-name/super"' | awk '{print $1}' | tr -d '\r')"
  echo "Local SHA-256: $LOCAL_HASH"
  echo "STB   SHA-256: $STB_HASH"
  if [ -n "$LOCAL_HASH" ] && [ "$LOCAL_HASH" = "$STB_HASH" ]; then
    echo "[+] Backup verified! Copy $BAK_DIR to Google Drive or a PC."
  else
    echo "[x] Checksum mismatch! Re-run backup on a stable network."
  fi
}

opt_install_gapps() {
  check_root || return
  ZIP_PATH="${TMPDIR:-/tmp}/Gapps-Bundle-Android-11.zip"

  echo "[*] Downloading latest Gapps-Bundle-Android-11.zip..."
  if ! curl -fL -o "$ZIP_PATH" "$GAPPS_URL"; then
    echo "[x] Download failed. Check internet connection or download manually from Releases."
    return
  fi

  if ! unzip -l "$ZIP_PATH" | grep -q "module.prop"; then
    echo "[x] Downloaded file is not a valid Magisk module. Aborting."
    return
  fi

  echo "[*] Pushing and installing via Magisk..."
  adb_stb push "$ZIP_PATH" /sdcard/Gapps-Bundle-Android-11.zip
  adb_stb shell "su -c 'magisk --install-module /sdcard/Gapps-Bundle-Android-11.zip'"
  adb_stb shell rm -f /sdcard/Gapps-Bundle-Android-11.zip
  rm -f "$ZIP_PATH"

  echo "[+] GApps Magisk module installed."
  read -rp "Reboot STB now? [Y/n]: " ans
  if [[ ! "$ans" =~ ^[Nn]$ ]]; then
    adb_stb reboot
    echo "[*] STB rebooting. Wait 1-2 minutes before reconnecting."
  fi
}

opt_ota_and_fixes() {
  echo "[*] Blocking silent Jio OTA updates (keeping tr069client intact)..."
  adb_stb shell settings put global adb_allowed_connection_time 0
  adb_stb shell settings put global ota_disable_automatic_update 1
  adb_stb shell pm disable-user --user 0 com.jio.httpupdate || true
  adb_stb shell pm disable-user --user 0 com.jio.usbupdate || true

  echo "[*] Applying network & Play Store permission fixes..."
  adb_stb shell settings put global captive_portal_detection_enabled 0
  adb_stb shell settings put global captive_portal_mode 0
  adb_stb shell settings put global private_dns_mode off
  adb_stb shell settings put global auto_time 1
  adb_stb shell settings put global auto_time_zone 1

  adb_stb shell pm enable --user 0 com.android.providers.downloads || true
  adb_stb shell pm enable --user 0 com.android.vending || true
  adb_stb shell appops set com.android.vending REQUEST_INSTALL_PACKAGES allow
  adb_stb shell appops set --uid com.android.vending MANAGE_EXTERNAL_STORAGE allow

  echo "[+] OTA block & Play Store permissions applied."
  echo ""
  read -rp "Is this a FIRST-TIME GApps setup (BEFORE registering GSF ID)? Wipe GSF/Play Store for clean start? [y/N]: " clean_ans
  if [[ "$clean_ans" =~ ^[Yy]$ ]]; then
    echo "[*] Clearing Play Store, GMS, GSF, and Download Manager..."
    adb_stb shell pm clear com.android.vending
    adb_stb shell pm clear com.google.android.gms
    adb_stb shell pm clear com.google.android.gsf
    adb_stb shell pm clear com.android.providers.downloads
    adb_stb reboot
    echo "[*] Rebooting. After boot, open Play Store once on TV, then run Option 5."
  else
    echo "[*] Skipped GSF wipe (existing GSF registration preserved)."
  fi
}

opt_get_gsf() {
  python3 "$SCRIPT_DIR/get_gsf_id.py" "$STB_IP"
}

opt_post_reg_refresh() {
  echo "[*] Refreshing Play Store & Play Services (GSF is NOT touched)..."
  adb_stb shell pm enable --user 0 com.android.providers.downloads || true
  adb_stb shell pm enable --user 0 com.android.vending || true
  adb_stb shell pm clear com.android.vending
  adb_stb shell pm clear com.google.android.gms
  adb_stb shell pm clear com.android.providers.downloads
  adb_stb reboot
  echo "[+] Rebooting STB. Wait 1-2 minutes, then test Play Store downloads."
}

# --- Main ---
check_deps
STB_IP="${1:-}"
connect_stb || true

while true; do
  echo ""
  echo "=============================================="
  echo "  Jio STB Helper (JHSD200 / JHSC200) | $STB_IP"
  echo "=============================================="
  echo "  1) Check Device Compatibility"
  echo "  2) Full Stock Partition Backup (+ SHA-256)"
  echo "  3) Download & Flash GApps Magisk Module"
  echo "  4) Block OTA Updates + Play Store Fixes"
  echo "  5) Extract 19-Digit GSF ID (for Certification)"
  echo "  6) Post-Registration Play Store Refresh (Safe)"
  echo "  7) Change STB IP / Reconnect ADB"
  echo "  0) Exit"
  echo "=============================================="
  read -rp "Choose an option [0-7]: " choice

  case "$choice" in
    1) opt_compat_check ;;
    2) opt_full_backup ;;
    3) opt_install_gapps ;;
    4) opt_ota_and_fixes ;;
    5) opt_get_gsf ;;
    6) opt_post_reg_refresh ;;
    7) STB_IP=""; connect_stb ;;
    0) echo "Bye!"; exit 0 ;;
    *) echo "[!] Invalid choice." ;;
  esac
done
