#!/usr/bin/env bash
# All-in-One Interactive Helper for Jio STB (JHSD200 / JHSC200 / JHSB200) — Android 11 / Amlogic g12a
# Works on Termux (Android), Linux, macOS, and WSL.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_DIR="$HOME/jio-stb-root-tools"
TOOLKIT_REPO="https://github.com/Massacre80/jio-stb-root-tools.git"
GAPPS_URL="https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases/latest/download/Gapps-Bundle-Android-11.zip"
FORCE_COMPAT=0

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

hash_gzip_file() {
  gzip -dc "$1" | calc_sha256
  hash_status=("${PIPESTATUS[@]}")
  [ "${hash_status[0]}" -eq 0 ] && [ "${hash_status[1]}" -eq 0 ]
}

check_deps() {
  for bin in adb git curl unzip python3 gzip; do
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
  STB_IP="${STB_IP%:5555}"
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

require_connected() {
  if [ -z "${TARGET:-}" ] || ! adb devices | awk -v target="$TARGET" '$1 == target && $2 == "device" { found = 1 } END { exit !found }'; then
    echo "[x] No authorized STB connection. Use Option 9 to connect or change the IP."
    return 1
  fi
  return 0
}

check_root() {
  if ! adb_stb shell "su -c id" 2>/dev/null | grep -q "uid=0"; then
    echo "[x] Magisk root (su) not detected. Complete Options 2 & 3 first and grant su on TV."
    return 1
  fi
  return 0
}

ensure_root_toolkit() {
  if [ ! -d "$TOOLKIT_DIR" ]; then
    echo "[*] Cloning Massacre80/jio-stb-root-tools into $TOOLKIT_DIR ..."
    if ! git clone "$TOOLKIT_REPO" "$TOOLKIT_DIR"; then
      echo "[x] Failed to clone jio-stb-root-tools. Check your internet connection."
      return 1
    fi
  fi

  chmod +x "$TOOLKIT_DIR/jio_stb_root.sh" "$TOOLKIT_DIR/full_backup.sh" "$TOOLKIT_DIR/restore_backup.sh" 2>/dev/null || true

  if ! grep -q 'TMPDIR:-/tmp' "$TOOLKIT_DIR/jio_stb_root.sh"; then
    echo "[*] Applying Termux /tmp compatibility fix..."
    sed -i.bak 's|/tmp/magisk_work|${TMPDIR:-/tmp}/magisk_work|g' "$TOOLKIT_DIR/jio_stb_root.sh"
  fi
  return 0
}

opt_compat_check() {
  require_connected || return 1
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

  if { [ "$MODEL" = "JHSD200" ] || [ "$MODEL" = "JHSC200" ] || [ "$MODEL" = "JHSB200" ]; } \
     && [ "$ANDROID" = "11" ] \
     && [ "$ABI" = "armeabi-v7a" ] \
     && [ "$HARDWARE" = "amlogic" ] \
     && [ "$DT_OK" -eq 1 ]; then
    echo "[+] PASS: Supported device detected ($MODEL, Android 11, armeabi-v7a, Amlogic)."
    return 0
  else
    echo "[!] WARNING: Device does NOT match JHSD200/JHSC200/JHSB200 + Android 11 + armeabi-v7a + Amlogic g12a."
    echo "    Do NOT flash files from this repo on unsupported hardware."
    return 1
  fi
}

require_compatibility() {
  if opt_compat_check; then
    return 0
  fi

  if [ "$FORCE_COMPAT" -eq 1 ]; then
    echo "[!] --force specified: continuing despite compatibility mismatch."
    return 0
  fi

  read -rp "Override the compatibility warning and continue? [y/N]: " compat_ans
  if [[ "$compat_ans" =~ ^[Yy]$ ]]; then
    echo "[!] Compatibility check overridden by user."
    return 0
  fi
  echo "[*] Aborted safely."
  return 1
}

opt_unlock_bootloader() {
  require_connected || return
  require_compatibility || return

  VBOOT="$(adb_stb shell getprop ro.boot.verifiedbootstate | tr -d '\r')"
  if [ "$VBOOT" = "orange" ]; then
    echo "[+] Bootloader is already UNLOCKED (verifiedbootstate=orange)."
    echo "    Skip directly to Option 3 (Install Systemless Magisk)."
    return
  fi

  ensure_root_toolkit || return

  echo ""
  echo "[*] Step 1/3: Checking toolkit status & deploying temporary root (tr069native)..."
  (cd "$TOOLKIT_DIR" && ./jio_stb_root.sh --ip "$STB_IP" status)
  (cd "$TOOLKIT_DIR" && ./jio_stb_root.sh --ip "$STB_IP" root) || {
    echo "[x] Temporary root failed. Stop here and inspect the error above."
    return
  }

  echo ""
  echo "[*] Step 2/3: Running bootloader unlock --dry-run (safe preview, no writes)..."
  (cd "$TOOLKIT_DIR" && ./jio_stb_root.sh --ip "$STB_IP" unlock --dry-run) || {
    echo "[x] Dry-run failed. Do NOT proceed with unlock."
    return
  }

  echo ""
  echo "[!] Keep $TOOLKIT_DIR/backups/*/env_part.bin safe off-device and NEVER share it publicly."
  read -rp "Dry-run looked good? Proceed with ACTUAL bootloader unlock now? [y/N]: " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    echo "[*] Step 3/3: Running unlock (type YES in ALL CAPS when prompted)..."
    if ! (cd "$TOOLKIT_DIR" && ./jio_stb_root.sh --ip "$STB_IP" unlock); then
      echo "[x] Bootloader unlock failed. The STB was not confirmed unlocked."
      return
    fi
    echo ""
    echo "[*] After STB finishes rebooting (1-2 mins), use Option 9 to reconnect if IP changed, then run Option 3."
  else
    echo "[*] Aborted safely. Nothing was written to flash."
  fi
}

opt_install_magisk() {
  require_connected || return
  require_compatibility || return

  VBOOT="$(adb_stb shell getprop ro.boot.verifiedbootstate | tr -d '\r')"
  if [ "$VBOOT" = "green" ]; then
    echo "[x] Bootloader is STILL LOCKED (verifiedbootstate=green)."
    echo "    Run Option 2 (Unlock Bootloader) first — flashing patched boot on a locked bootloader can soft-brick the STB."
    return
  elif [ "$VBOOT" != "orange" ]; then
    echo "[!] Unexpected verifiedbootstate: '${VBOOT:-empty}' (expected 'orange')."
    read -rp "Continue with Magisk install anyway? [y/N]: " force_ans
    if [[ ! "$force_ans" =~ ^[Yy]$ ]]; then
      echo "[*] Aborted safely."
      return
    fi
  fi

  ensure_root_toolkit || return

  echo ""
  echo "[*] Patching stock boot with Magisk & flashing (toolkit auto-backs up boot_stock.img)..."
  if ! (cd "$TOOLKIT_DIR" && ./jio_stb_root.sh --ip "$STB_IP" magisk); then
    echo "[x] Magisk installation failed. Do not proceed until the error above is resolved."
    return
  fi

  echo ""
  echo "=== Next Steps After Magisk Reboot ==="
  echo "  1. Wait 1-2 minutes for the STB to boot."
  echo "  2. Open the Magisk app on your TV (accept 'Requires additional setup' if prompted)."
  echo "  3. Use Option 9 here to reconnect if needed, then run Option 4 (Backup) & Option 5 (GApps)."
  echo "  4. Select 'Grant' on the TV Superuser popup when prompted."
}

opt_full_backup() {
  require_connected || return
  check_root || return
  if [ -n "${PREFIX:-}" ] && [ -w "/sdcard/Download" ]; then
    BAK_DIR="/sdcard/Download/jio_stb_stock_bak"
  else
    BAK_DIR="$HOME/jio_stb_stock_bak"
  fi
  mkdir -p "$BAK_DIR"

  echo "[*] Saving backups to: $BAK_DIR"
  if [ -d "$TOOLKIT_DIR/backups" ]; then
    cp -r "$TOOLKIT_DIR/backups" "$BAK_DIR/toolkit_backups" 2>/dev/null || true
    echo "[+] Copied toolkit backups (env_part.bin / boot_stock.img)."
  fi

  echo "[*] Dumping boot, dtbo, recovery, vbmeta..."
  if ! adb_stb shell 'su -c "mkdir -p /data/local/tmp/jio_bak && for p in boot dtbo recovery vbmeta logo; do if [ -e /dev/block/by-name/\$p ]; then dd if=/dev/block/by-name/\$p of=/data/local/tmp/jio_bak/\${p}.img bs=1M || exit 1; fi; done && chmod 644 /data/local/tmp/jio_bak/*"'; then
    echo "[x] Partition dump failed. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi
  if ! adb_stb pull /data/local/tmp/jio_bak/. "$BAK_DIR/"; then
    echo "[x] Failed to pull partition backups. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi

  echo "[*] Streaming compressed super partition (~900 MiB, please wait)..."
  adb_stb exec-out 'su -c "dd if=/dev/block/by-name/super bs=4M 2>/dev/null"' | gzip -1 > "$BAK_DIR/super.img.gz"
  backup_status=("${PIPESTATUS[@]}")
  if [ "${backup_status[0]}" -ne 0 ] || [ "${backup_status[1]}" -ne 0 ]; then
    echo "[x] Super partition dump or compression failed. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    rm -f "$BAK_DIR/super.img.gz"
    return
  fi
  if ! gzip -t "$BAK_DIR/super.img.gz"; then
    echo "[x] Compressed super backup is invalid. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi

  echo "[*] Verifying SHA-256 checksum..."
  if ! LOCAL_HASH="$(hash_gzip_file "$BAK_DIR/super.img.gz")"; then
    echo "[x] Could not hash the compressed super backup. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi
  if ! STB_HASH="$(adb_stb shell 'su -c "sha256sum /dev/block/by-name/super"')"; then
    echo "[x] Could not read the STB super checksum. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi
  STB_HASH="$(printf '%s\n' "$STB_HASH" | awk '{print $1}' | tr -d '\r')"
  if [ -z "$LOCAL_HASH" ] || [ -z "$STB_HASH" ]; then
    echo "[x] Could not verify the super backup. Temporary backups remain on the STB at /data/local/tmp/jio_bak."
    return
  fi
  echo "Local SHA-256: $LOCAL_HASH"
  echo "STB   SHA-256: $STB_HASH"
  if [ -n "$LOCAL_HASH" ] && [ "$LOCAL_HASH" = "$STB_HASH" ]; then
    echo "[+] Backup verified! Copy $BAK_DIR to Google Drive or a PC."
    adb_stb shell 'su -c "rm -rf /data/local/tmp/jio_bak"' || echo "[!] Could not remove temporary STB backups at /data/local/tmp/jio_bak."
  else
    echo "[x] Checksum mismatch! Temporary backups remain on the STB at /data/local/tmp/jio_bak. Re-run backup on a stable network."
  fi
}

opt_install_gapps() {
  require_connected || return
  check_root || return
  ZIP_PATH="${TMPDIR:-/tmp}/Gapps-Bundle-Android-11.zip"

  echo "[*] Downloading latest Gapps-Bundle-Android-11.zip..."
  if ! curl -fL -o "$ZIP_PATH" "$GAPPS_URL"; then
    echo "[x] Download failed. Check internet connection or download manually from Releases."
    rm -f "$ZIP_PATH"
    return
  fi

  if ! unzip -tq "$ZIP_PATH"; then
    echo "[x] Downloaded file failed ZIP integrity validation. Aborting."
    rm -f "$ZIP_PATH"
    return
  fi

  ZIP_CONTENTS="$(unzip -Z1 "$ZIP_PATH")" || {
    echo "[x] Could not list downloaded ZIP contents. Aborting."
    rm -f "$ZIP_PATH"
    return
  }
  if ! printf '%s\n' "$ZIP_CONTENTS" | grep -Fxq "module.prop"; then
    echo "[x] Downloaded file is not a valid Magisk module. Aborting."
    rm -f "$ZIP_PATH"
    return
  fi

  echo "[*] Pushing and installing via Magisk..."
  if ! adb_stb push "$ZIP_PATH" /sdcard/Gapps-Bundle-Android-11.zip; then
    echo "[x] Failed to push the GApps ZIP. Local file retained at $ZIP_PATH."
    return
  fi
  if ! adb_stb shell "su -c 'magisk --install-module /sdcard/Gapps-Bundle-Android-11.zip'"; then
    echo "[x] Magisk module installation failed. ZIPs retained for inspection; no reboot was started."
    return
  fi
  if ! adb_stb shell rm -f /sdcard/Gapps-Bundle-Android-11.zip; then
    echo "[!] Could not remove the installed ZIP from the STB."
  fi
  rm -f "$ZIP_PATH"

  echo "[+] GApps Magisk module installed."
  read -rp "Reboot STB now? [Y/n]: " ans
  if [[ ! "$ans" =~ ^[Nn]$ ]]; then
    adb_stb reboot
    echo "[*] STB rebooting. Wait 1-2 minutes before reconnecting."
  fi
}

opt_ota_and_fixes() {
  require_connected || return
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
    echo "[*] Rebooting. After boot, open Play Store once on TV, then run Option 7."
  else
    echo "[*] Skipped GSF wipe (existing GSF registration preserved)."
  fi
}

opt_get_gsf() {
  require_connected || return
  python3 "$SCRIPT_DIR/get_gsf_id.py" "$STB_IP"
}

opt_post_reg_refresh() {
  require_connected || return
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
STB_IP=""
for arg in "$@"; do
  case "$arg" in
    --force)
      FORCE_COMPAT=1
      ;;
    -*)
      echo "[x] Unknown option: $arg"
      exit 2
      ;;
    *)
      if [ -n "$STB_IP" ]; then
        echo "[x] Only one STB IP address may be supplied."
        exit 2
      fi
      STB_IP="$arg"
      ;;
  esac
done
connect_stb || true

while true; do
  echo ""
  echo "==================================================="
  echo "  Jio STB All-in-One Helper (JHSD200/JHSC200/JHSB200)"
  echo "  Target: $STB_IP"
  echo "==================================================="
  echo "  1) Check Device Compatibility"
  echo "  2) Temp Root & Unlock Bootloader (dry-run + env)"
  echo "  3) Install Systemless Magisk (auto-patch boot)"
  echo "  4) Full Stock Partition Backup (+ SHA-256)"
  echo "  5) Download & Flash GApps Magisk Module"
  echo "  6) Block OTA Updates + Play Store Fixes"
  echo "  7) Extract GSF ID (for Certification)"
  echo "  8) Post-Registration Play Store Refresh (Safe)"
  echo "  9) Change STB IP / Reconnect ADB"
  echo "  0) Exit"
  echo "==================================================="
  read -rp "Choose an option [0-9]: " choice

  case "$choice" in
    1) opt_compat_check ;;
    2) opt_unlock_bootloader ;;
    3) opt_install_magisk ;;
    4) opt_full_backup ;;
    5) opt_install_gapps ;;
    6) opt_ota_and_fixes ;;
    7) opt_get_gsf ;;
    8) opt_post_reg_refresh ;;
    9) STB_IP=""; connect_stb ;;
    0) echo "Bye!"; exit 0 ;;
    *) echo "[!] Invalid choice." ;;
  esac
done
