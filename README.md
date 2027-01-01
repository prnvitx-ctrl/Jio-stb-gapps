# Jio STB (JHSD200 / JHSC200 / JHSB200) — Bootloader Unlock, Magisk Root & Systemless GApps

![Device](https://img.shields.io/badge/Device-Jio%20STB%20JHSD200%20%2F%20JHSC200%20%2F%20JHSB200-blue)
![SoC](https://img.shields.io/badge/SoC-Amlogic%20S905X2%20%28g12a%29-orange)
![Android](https://img.shields.io/badge/Android-11%20%28Jio%20UHDHybridSTB%29-green)
![Root](https://img.shields.io/badge/Root-Magisk%20%28Systemless%29-00AF9C)
[![Releases](https://img.shields.io/badge/Releases-Download%20GApps-brightgreen)](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)

A universal, **Fastboot-free & TWRP-free** guide to unlocking the bootloader, installing systemless Magisk root, and adding Android TV 11 GApps on the **Jio UHD Hybrid Set-Top Box (`JHSD200`, `JHSC200`, and `JHSB200`)** over network ADB. `JHSD200` (build `11.3.46`) and `JHSB200` (v5) are tested and verified; `JHSC200` and other `JHSB200` revisions are supported on matching Android 11, `armeabi-v7a`, `amlogic,g12a` hardware. Works from an **Android phone (Termux)**, **Linux**, **macOS**, or **Windows (WSL / Git Bash)**.

---
## 📸 Screenshots

| Home Screen (Monet) | Google Play Store |
| :---: | :---: |
| <img width="1920" height="1080" alt="TV screenshot 2026-12-29 14 52 27" src="https://github.com/user-attachments/assets/4480870b-9e3c-4691-b483-e5d23d8309b5" /> | <img width="1920" height="1080" alt="TV screenshot 2026-12-29 14 52 45" src="https://github.com/user-attachments/assets/c198da00-3afa-412f-8351-3c80d690e878" /> |

| Google Assistant | Android Settings |
| :---: | :---: |
| <img width="1920" height="1080" alt="TV screenshot 2026-12-29 14 53 37" src="https://github.com/user-attachments/assets/18238d91-3984-4290-ac33-4b8103cb1ea8" /> | <img width="1920" height="1080" alt="TV screenshot 2026-12-29 14 56 54" src="https://github.com/user-attachments/assets/5410c039-8e89-4c3d-9179-b52655b18d26" /> |


> [!CAUTION]
> **Read Before Proceeding**
> - **Network ADB Required First:** This guide assumes **Network ADB (`port 5555`) is already enabled** on your Jio STB. If `adb connect` says `Connection refused`, enable network ADB for your firmware first before starting.
> - **No Fastboot / No TWRP:** Stock Jio firmware restricts standard `fastboot flashing unlock` and recovery flashing. Do **not** run `adb reboot bootloader` or generic `fastboot flash` commands.
> - **Model & Chipset Lock:** **`JHSD200`** (build `11.3.46`) and **`JHSB200`** (v5) are tested and verified on Android 11, `armeabi-v7a`, `amlogic,g12a`; **`JHSC200`** is supported on matching hardware. Do **not** follow this guide or flash these files on `JMSB200A`, `JMSC200A`, `JMSD200A`, or other chipsets.
> - **Brick Risk & Warranty:** The unlock step patches both redundant copies of the U-Boot `env` partition. Always run `--dry-run` first and keep off-device backups. Modifying an ISP-provided STB may void warranty or service terms — proceed at your own risk.

---

## 📦 Downloads (Releases)

All pre-tested flashable modules and custom files are hosted in the **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** section:

- **`Gapps-Bundle-Android-11.zip`** (~87.1 MiB) — Systemless Magisk module containing Android TV 11 GApps (`armeabi-v7a`), privileged permissions/sysconfig whitelists, and a custom boot animation.
- **Additional Custom Files / Modules** — Check the latest release notes in **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** for any extra APKs, helper tools, or updated bundles.

## ⚡ All-in-One Interactive Helper Script (Recommended for Beginners)

Avoid long copy-paste errors in Termux or PC terminals by running the interactive menu script in `scripts/`. It walks through the entire process step-by-step — hardware check, bootloader unlock (via `Massacre80/jio-stb-root-tools` with automatic dry-run & Termux `/tmp` fix), systemless Magisk install, SHA-256 verified backup, GApps flashing, OTA blocking, GSF ID extraction, and safe post-registration Play Store refresh:

```bash
git clone https://github.com/prnvitx-ctrl/Jio-stb-gapps.git
cd Jio-stb-gapps
bash scripts/jio_helper.sh
```

*(Prefer running every command manually? Follow Steps 1–6 below. You can also run `python3 scripts/get_gsf_id.py <STB_IP>` standalone anytime.)*

---

## 🖥️ Supported Hardware & Reference Build

| Specification | Value |
| :--- | :--- |
| **Supported Models** | Jio UHD Hybrid STB (`JHSD200` & `JHSB200 v5` verified; `JHSC200` supported) |
| **Reference Codename** | `franklin` (`JHSD200`; check Step 1 output on `JHSC200` / `JHSB200`) |
| **SoC** | Amlogic S905X2 (`amlogic,g12a`) |
| **Userspace ABI** | `armeabi-v7a` (32-bit) |
| **RAM / Storage** | 2 GB DDR4 / 8 GB eMMC (~3.9 GB `/data`) |
| **Wi-Fi / BT** | Realtek `RTL8822CS` (`024C:C822`) *(on JHSD200)* |
| **Reference Firmware** | Android 11 / Build `11.3.46` (Kernel `4.9.269`) |
| **Root Method** | Systemless Magisk (patched `boot` partition) |
| **Unlock Method** | Direct U-Boot `env` partition patch (`lock=10001000 -> 10100000`) |

### Reference Partition Sizes (`JHSD200` — toolkit auto-detects layout)

| Partition | Size |
| :--- | :--- |
| `env` | 8 MiB (`8,388,608` bytes) |
| `boot` | 16 MiB (`16,777,216` bytes) |
| `recovery` | 24 MiB (`25,165,824` bytes) |
| `dtbo` | 8 MiB (`8,388,608` bytes) |
| `vbmeta` | 2 MiB (`2,097,152` bytes) |
| `super` | ~1.71 GiB (`1,837,105,152` bytes) |

---

## 📋 Prerequisites

- **Network ADB enabled** on the STB (`port 5555`), connected to the **same Wi-Fi/LAN** as your phone or PC.
- **One of the following environments:**
  - **Android Phone with Termux (Easiest / No PC needed):**
    ```bash
    pkg update && pkg upgrade -y
    pkg install android-tools git python curl unzip gzip -y
    termux-setup-storage
    ```
  - **Linux (Debian / Ubuntu / WSL):**
    ```bash
    sudo apt update && sudo apt install -y adb git python3 curl unzip gzip
    ```
  - **macOS (Homebrew):**
    ```bash
    brew install android-platform-tools git python curl unzip gzip
    ```
- Optional: **USB mouse** plugged into the STB for easier Magisk app navigation on TV.

---

## 🛠️ Step 1: Set STB IP, Connect & Verify Hardware

Find your STB's local IP address in **TV Settings → Network** (for example, `192.168.1.100`) and store it in a shell variable so every command below uses it automatically:

```bash
export STB_IP="192.168.x.x"   # Replace with your STB's actual IP
adb connect "$STB_IP:5555"
adb devices
```

> [!TIP]
> If the STB gets a new IP address from your router after any reboot, update it once with `export STB_IP="<NEW_IP>"` and run `adb connect "$STB_IP:5555"`.

Run the compatibility check **before changing anything**:

```bash
adb -s "$STB_IP:5555" shell '
echo "Model:    $(getprop ro.product.model)"
echo "Device:   $(getprop ro.product.device)"
echo "Android:  $(getprop ro.build.version.release)"
echo "Build:    $(getprop ro.build.fingerprint)"
echo "ABI:      $(getprop ro.product.cpu.abi)"
echo "Hardware: $(getprop ro.hardware)"
echo "Kernel:   $(uname -r)"
echo "VBoot:    $(getprop ro.boot.verifiedbootstate)"
'

```

**Stop here unless your output matches:**
- `Model`: `JHSD200`, `JHSC200`, or `JHSB200`
- `Android`: `11`
- `ABI`: `armeabi-v7a`
- `Hardware`: `amlogic`

Clone the root toolkit and check status:

```bash
cd ~
git clone https://github.com/Massacre80/jio-stb-root-tools.git
cd jio-stb-root-tools
chmod +x jio_stb_root.sh full_backup.sh restore_backup.sh
./jio_stb_root.sh --ip "$STB_IP" status
```

---

## 🔑 Step 2: Deploy Temporary Root (`tr069native`)

Because Magisk `su` is not installed yet, activate temporary root via `tr069native`:

```bash
./jio_stb_root.sh --ip "$STB_IP" root
```

Expected output:
```text
[+] ROOT SHELL ACTIVE: uid=0(root) gid=0(root) ... context=u:r:tr069native:s0
[+] usage: adb -s <STB_IP>:5555 shell "/data/local/tmp/root.sh '<cmd>'"
```

---

## 🔓 Step 3: Unlock Bootloader via `env` Partition Patch

> [!IMPORTANT]
> The `unlock` step automatically backs up your stock `env` partition (`backups/<timestamp>/env_part.bin` and `/sdcard/env_part.bin`) before writing anything. Keep a copy of `env_part.bin` off-device and **never share it publicly** (it contains your STB's unique MAC address and serial number).

### 3.1 Dry-Run First
```bash
./jio_stb_root.sh --ip "$STB_IP" unlock --dry-run
```

Confirm the output detects the `env` partition, creates a backup, and previews `lock=10001000 -> 10100000`.

### 3.2 Perform Actual Unlock
```bash
./jio_stb_root.sh --ip "$STB_IP" unlock
```

When prompted:
```text
>>> WRITE the unlocked env to flash? ... Type YES to continue:
```
Type **`YES`** in ALL CAPS and press Enter. *(Lowercase `yes` aborts safely.)*

The script backs up both redundant 64 KiB `env` copies (`0x0` and `0x10000`), patches `lock=10001000 -> 10100000` (keeping `EnableSelinux=enforcing`), recalculates your device's unique CRC32, verifies readback, and reboots the STB.

Expected confirmation:
```text
[+] BOOTLOADER UNLOCKED (device_state=unlocked, verifiedbootstate=orange)
```

Wait **1–2 minutes** for the STB to finish booting, then reconnect (update `STB_IP` first if DHCP changed it):

```bash
adb connect "$STB_IP:5555"
```

---

## 🧬 Step 4: Install Systemless Magisk

### 4.1 Universal `/tmp` Compatibility Fix
Termux does not allow writing directly to `/tmp`. Run this once (safe on Termux, Linux, macOS, and WSL):

```bash
if [ -n "$PREFIX" ]; then
  mkdir -p "$PREFIX/tmp"
  export TMPDIR="$PREFIX/tmp"
fi
sed -i.bak 's|/tmp/magisk_work|${TMPDIR:-/tmp}/magisk_work|g' jio_stb_root.sh
```

### 4.2 Patch & Flash `boot` via Toolkit
```bash
./jio_stb_root.sh --ip "$STB_IP" magisk
```

This automatically dumps `backups/<timestamp>/boot_stock.img` (`16 MiB`), patches it headlessly with Magisk, flashes and verifies SHA-256 readback, installs the Magisk APK, and reboots.

> [!NOTE]
> `Failed to patch` warnings for DTB/fstab during `boot_patch.sh` are normal on Amlogic because `dtbo`/`dt` live on separate partitions.

### 4.3 Approve Root Access on First Boot
1. Wait **1–2 minutes** after reboot, then open the **Magisk** app on the TV (use a USB mouse if D-pad navigation is limited).
2. If Magisk prompts **"Requires additional setup"**, accept and let it reboot once.
3. Reconnect and trigger the superuser prompt from your terminal:
   ```bash
   adb connect "$STB_IP:5555"
   adb -s "$STB_IP:5555" shell "su -c id"
   ```
4. Select **Grant** on the TV popup. Expected output:
   ```text
   uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0
   ```

---

## 💾 Step 5: Complete Stock Partition Backup (Mandatory Before Modding)

Now that Magisk `su` is active, save a verified copy of all critical partitions (`boot`, `dtbo`, `recovery`, `vbmeta`, `logo`, and `super`) to a folder you can easily copy to Google Drive or a PC:

```bash
# On Termux (visible in Phone File Manager -> Download):
export BAK_DIR="/sdcard/Download/jio_stb_stock_bak"
# On Linux / macOS / WSL, uncomment the line below instead:
# export BAK_DIR="$HOME/jio_stb_stock_bak"

mkdir -p "$BAK_DIR"

# 1. Copy env_part.bin & boot_stock.img from the toolkit's backups/ folder
cp -r ~/jio-stb-root-tools/backups "$BAK_DIR/toolkit_backups" 2>/dev/null || true

# 2. Back up boot, dtbo, recovery, vbmeta, and logo (~58 MiB total)
adb -s "$STB_IP:5555" shell 'su -c "mkdir -p /data/local/tmp/jio_bak && for p in boot dtbo recovery vbmeta logo; do if [ -e /dev/block/by-name/\$p ]; then dd if=/dev/block/by-name/\$p of=/data/local/tmp/jio_bak/\${p}.img bs=1M; fi; done && chmod 644 /data/local/tmp/jio_bak/*"'
if adb -s "$STB_IP:5555" pull /data/local/tmp/jio_bak/. "$BAK_DIR/"; then
  adb -s "$STB_IP:5555" shell 'su -c "rm -rf /data/local/tmp/jio_bak"'
else
  echo "[x] Failed to pull partition backups (temp copy kept on STB)."
fi

# 3. Stream compressed super partition (~900 MiB compressed, zero STB space used)
adb -s "$STB_IP:5555" exec-out 'su -c "dd if=/dev/block/by-name/super bs=4M 2>/dev/null"' \
  | gzip -1 > "$BAK_DIR/super.img.gz"

# 4. Verify SHA-256 (both hashes MUST match; macOS users can replace sha256sum with 'shasum -a 256')
echo "---LOCAL_SHA256---" && gzip -dc "$BAK_DIR/super.img.gz" | sha256sum
echo "---STB_SHA256---" && adb -s "$STB_IP:5555" shell 'su -c "sha256sum /dev/block/by-name/super"'
```

Move or upload `$BAK_DIR` to **Google Drive / PC** so your backups stay safe even if your phone is reset. *(Note: `full_backup.sh` from the toolkit can also be run now, though non-blocking warnings like `cannot read main disk size` or `tail_gpt: dd: -512 < 0` are expected on Android 11 builds.)*


---

## 🛡️ Step 6: Block OTA Updates & Install Systemless GApps

### 6.1 Block Silent Jio OTA Updates (Recommended)
Prevent automatic firmware updates from overwriting your Magisk-patched `boot` image or locking ADB:

```bash
adb -s "$STB_IP:5555" shell settings put global adb_allowed_connection_time 0
adb -s "$STB_IP:5555" shell settings put global ota_disable_automatic_update 1
adb -s "$STB_IP:5555" shell pm disable-user --user 0 com.jio.httpupdate
adb -s "$STB_IP:5555" shell pm disable-user --user 0 com.jio.usbupdate
```

> [!TIP]
> Do **not** disable `com.jio.tr069client` on `JHSD200 / JHSC200 / JHSB200` if your ADB/temp-root recovery flow depends on it.

### 6.2 Download & Install `Gapps-Bundle-Android-11.zip`

> [!WARNING]
> Standard `MindTheGapps` recovery zips are **not** Magisk modules and will fail in Magisk. Always use the Magisk-module bundle from this repo's **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** page (must contain `module.prop`).

#### What's Inside `Gapps-Bundle-Android-11.zip` (~87.1 MiB compressed / ~126.2 MiB unpacked)
- **Core Services:** `GoogleServicesFramework` (GSF), `PrebuiltGmsCorePano` (Android TV Play Services), `GoogleFeedback`, `GoogleOneTimeInitializer`, `SssAuthbridgePrebuilt`
- **Android TV Apps:** `Tubesky` (Google Play Store for Android TV), `Katniss` (Google Assistant), `AtvRemoteService` (Android TV Remote Service), `Backdrop` (Ambient Mode), `talkback` (Accessibility), `GoogleCalendarSyncAdapter`
- **Permissions & Whitelists:** `privapp-permissions-google-se.xml`, `privapp-permissions-google-p.xml`, `privapp-permissions-atv-product.xml`, `google.xml`, `google_atv.xml`, `google-hiddenapi-package-whitelist.xml`
- **Boot Animation:** Custom `system/media/bootanimation.zip`

Download directly from **Releases**, verify, install via Magisk, and clean up the temporary zip on `/sdcard`:

```bash
cd ~
curl -fL -o Gapps-Bundle-Android-11.zip \
  "https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases/latest/download/Gapps-Bundle-Android-11.zip"

# Verify it is a valid Magisk module
unzip -l Gapps-Bundle-Android-11.zip | grep -q "module.prop" && echo "OK: Valid Magisk module"

# Push, install via Magisk, remove /sdcard copy to save space, and reboot
adb connect "$STB_IP:5555"
adb -s "$STB_IP:5555" push Gapps-Bundle-Android-11.zip /sdcard/Gapps-Bundle-Android-11.zip
adb -s "$STB_IP:5555" shell "su -c 'magisk --install-module /sdcard/Gapps-Bundle-Android-11.zip'"
adb -s "$STB_IP:5555" shell rm -f /sdcard/Gapps-Bundle-Android-11.zip
adb -s "$STB_IP:5555" reboot
```

*(If you downloaded the zip manually in a browser, replace `Gapps-Bundle-Android-11.zip` in the `adb push` command with its actual path, e.g. `/sdcard/Download/Gapps-Bundle-Android-11.zip`. For any extra `.apk` files from **Releases**, install them with `adb -s "$STB_IP:5555" install -r <file>.apk`.)*

---

### 6.3 Fix Play Store "Pending" / "Something went wrong" / Uncertified

Follow these three steps in **exact order**. Clearing `com.google.android.gsf` *after* registering generates a new GSF ID and invalidates your registration.

#### A. Network Fixes, Permissions & Clean Reset (Do This First)
Wait **1–2 minutes** after the Step 6.2 reboot, reconnect, and run:

```bash
adb connect "$STB_IP:5555"

# Disable captive portal / Private DNS interference & sync system time
adb -s "$STB_IP:5555" shell settings put global captive_portal_detection_enabled 0
adb -s "$STB_IP:5555" shell settings put global captive_portal_mode 0
adb -s "$STB_IP:5555" shell settings put global private_dns_mode off
adb -s "$STB_IP:5555" shell settings put global auto_time 1
adb -s "$STB_IP:5555" shell settings put global auto_time_zone 1

# Enable Play Store & grant install/storage permissions
adb -s "$STB_IP:5555" shell pm enable --user 0 com.android.vending
adb -s "$STB_IP:5555" shell appops set com.android.vending REQUEST_INSTALL_PACKAGES allow
adb -s "$STB_IP:5555" shell appops set --uid com.android.vending MANAGE_EXTERNAL_STORAGE allow

# Clean reset BEFORE generating the GSF ID you will register
adb -s "$STB_IP:5555" shell pm clear com.android.vending
adb -s "$STB_IP:5555" shell pm clear com.google.android.gms
adb -s "$STB_IP:5555" shell pm clear com.google.android.gsf
adb -s "$STB_IP:5555" shell pm clear com.android.providers.downloads
adb -s "$STB_IP:5555" reboot
```

*(Wi-Fi users only — skip if connected via Ethernet: check your exact saved Wi-Fi SSID with `adb -s "$STB_IP:5555" shell cmd netpolicy list wifi-networks`, then mark it unmetered using `adb -s "$STB_IP:5555" shell cmd netpolicy set metered-network "<EXACT_SSID>" false`.)*

#### B. Extract Your 19-Digit GSF ID & Register Device
1. Wait **1–2 minutes** after reboot and open the **Google Play Store** once on the TV so `gservices.db` initializes.
2. Reconnect and extract your 19-digit GSF ID using Python (works on Termux, Linux, macOS, and WSL — no separate `sqlite3` package needed; do **not** use `settings get secure android_id`, which returns the 16-char SSAID):

```bash
adb connect "$STB_IP:5555"
adb -s "$STB_IP:5555" shell "su -c 'cp /data/data/com.google.android.gsf/databases/gservices.db /sdcard/gservices.db && chmod 644 /sdcard/gservices.db'"
adb -s "$STB_IP:5555" pull /sdcard/gservices.db ./gservices.db
adb -s "$STB_IP:5555" shell rm -f /sdcard/gservices.db

python3 -c "import sqlite3; row=sqlite3.connect('gservices.db').execute(\"SELECT value FROM main WHERE name='android_id'\").fetchone(); print('GSF ID:', row[0] if row else 'Not generated yet — open Play Store on TV, wait 1 min, and retry')"
rm -f ./gservices.db
```

3. Register that 19-digit number at: **https://www.google.com/android/uncertified** (using the **same Gmail account** signed in on your TV Play Store).

#### C. Refresh Play Store Without Wiping GSF
Wait **15–60 minutes** for Google's servers to sync, then clear **only** Play Store, Play Services, and Download Manager (**do not clear `com.google.android.gsf`**) and reboot:

```bash
adb connect "$STB_IP:5555"
adb -s "$STB_IP:5555" shell pm clear com.android.vending
adb -s "$STB_IP:5555" shell pm clear com.google.android.gms
adb -s "$STB_IP:5555" shell pm clear com.android.providers.downloads
adb -s "$STB_IP:5555" reboot
```

> [!NOTE]
> - `WRITE_EXTERNAL_STORAGE` is deprecated on Android 11 and may return `Failed transaction (2147483646)` if invoked manually; Play Store does not require it.
> - **`jio-fixes.zip`** from `JMSB200A` / `JMSK200A` repos is **not verified for `JHSD200 / JHSC200 / JHSB200`** and replaces firmware-specific system files (`PackageInstaller.apk`, `services.jar`). Do not flash it blindly.

---

### 6.4 Optional Tweaks

- **Fix Jio SSO / JioTV+ Login (only run if Jio login breaks after rooting):**
  ```bash
  adb -s "$STB_IP:5555" shell pm clear com.jio.jiopay
  adb -s "$STB_IP:5555" shell pm clear com.media.jio.sso.stb
  adb -s "$STB_IP:5555" shell pm enable --user 0 com.jio.myjiotv
  adb -s "$STB_IP:5555" shell am start -n com.media.jio.sso.stb/.activity.MediaLoginActivity
  ```
- **Fix Remote Sending Multiple Swipes Per Click:**
  Replace weak batteries first, then adjust key-repeat timing:
  ```bash
  adb -s "$STB_IP:5555" shell settings put secure key_repeat_timeout 1000
  adb -s "$STB_IP:5555" shell settings put secure key_repeat_delay 300
  ```

---

## 🔄 Recovery / Unroot

### Remove Bad Magisk Modules (Soft Bootloop Recovery)
If the box boots far enough for network ADB to connect:

```bash
adb connect "$STB_IP:5555"
adb -s "$STB_IP:5555" shell "su -c 'magisk --remove-modules'"
adb -s "$STB_IP:5555" reboot
```

### Unroot / Restore Stock `boot`
To remove Magisk while keeping the bootloader unlocked:

```bash
adb connect "$STB_IP:5555"
adb -s "$STB_IP:5555" push "$BAK_DIR/toolkit_backups/"*/boot_stock.img /data/local/tmp/boot_stock.img
adb -s "$STB_IP:5555" shell "su -c 'dd if=/data/local/tmp/boot_stock.img of=/dev/block/by-name/boot bs=1M && rm -f /data/local/tmp/boot_stock.img && sync'"
adb -s "$STB_IP:5555" reboot
```

To inspect the toolkit's built-in restore options (such as restoring `env_part.bin` to relock):
```bash
cd ~/jio-stb-root-tools
./restore_backup.sh --help
./jio_stb_root.sh --help
```

> [!CAUTION]
> Never relock the bootloader (`env_part.bin`) while running a modified `boot` or `super` partition. Always restore stock `boot` and stock `super` first.

---

## ❓ Troubleshooting

### MediaShell / Google Cast (Android TV)

Some Jio JHS firmware versions may have MediaShell disabled or may ship with an outdated factory version.

FranklinGApps does not bundle MediaShell. The package may already exist in the device firmware.

**Package name:** `com.google.android.apps.mediashell`

#### 1. Check if MediaShell is installed

```bash
adb shell pm list packages | grep -i mediashell
```

Expected output:

```plaintext
package:com.google.android.apps.mediashell
```

#### **2. Check if MediaShell is disabled**

```bash
adb shell pm list packages -d | grep -i mediashell
```

If the package appears in the output, it is disabled for the current Android user.

#### **3. Enable MediaShell using Magisk**

Make sure Magisk root access is working, then run:

```bash
adb shell su -c "pm enable --user 0 com.google.android.apps.mediashell"
```

Expected output:

```plaintext
Package com.google.android.apps.mediashell new state: enabled
```

#### **4. Verify MediaShell is enabled**

```bash
adb shell pm list packages -e | grep -i mediashell
```

The package should now appear in the enabled package list.

#### **5. Update MediaShell / Google Cast**

If the factory-installed version is outdated:

1. Open Google Play Store on your STB.
2. Search for **MediaShell** or **Google Cast**.
3. Depending on the Play Store listing, MediaShell may appear under the name **Cast**.
4. Open the matching system component listing and install the available update.
5. Restart the STB if required.

> [!NOTE]
>
> - Enabling MediaShell and updating it are separate operations.
> - Enabling the package does not install a newer version.
> - The factory APK location and version may differ between firmware revisions.
> - Package identification and the factory/update installation layout were verified on a Jio B200 V5.
> - This is a firmware-dependent troubleshooting step, not a mandatory installation step.
> - These instructions are intended only for supported Jio JHS-series STBs.

---

## 🧰 General Troubleshooting

| Issue | Cause / Fix |
| :--- | :--- |
| `Connection refused` on `adb connect` | Ensure network ADB (`:5555`) is enabled and check whether DHCP assigned a new IP after reboot (`export STB_IP="<NEW_IP>"`). |
| `failed to authenticate` / `unauthorized` | Accept the **Allow USB debugging** popup on the TV screen and run `adb connect "$STB_IP:5555"` again. |
| `error: more than one device/emulator` | Always pass `-s "$STB_IP:5555"` or run `adb disconnect` before connecting. |
| `curl` returns 404 on GApps download | Open the **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** page manually and download the latest `Gapps-Bundle-Android-11.zip` asset. |
| Python 3 is not found | Install Python 3 and ensure it is available in Git Bash's `PATH`. |
| `mktemp: failed to create directory '/tmp/magisk_work.XXXXXX'` | Run Step 4.1 to set `TMPDIR="$PREFIX/tmp"` and patch `jio_stb_root.sh`. |
| Unlock aborts with `[x] aborted by user` | Confirmation requires exact uppercase `YES`, not `yes`. |
| `Not generated yet` when reading GSF ID | Open **Play Store** on the TV, wait 1–2 minutes while connected to the internet, then re-run Option 7 / Step 6.3B. |
| Play Store says "Something went wrong" / "Not Play Protect certified" | Re-check your current 19-digit GSF ID, ensure it is registered on the **same Gmail account** at `google.com/android/uncertified`, wait 15–60 minutes, then clear only `vending` + `gms` (never `gsf`) and reboot. |
| Remote sends 2–3 swipes per click | Replace batteries and apply `key_repeat_timeout 1000` / `key_repeat_delay 300`. |

---

## 🙏 Credits & Disclaimer

- **[Massacre80/jio-stb-root-tools](https://github.com/Massacre80/jio-stb-root-tools)** — `tr069native` temporary root, `env` unlock, and Magisk automation.
- **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)** — Magisk systemless root framework.
- **[xevanta](https://github.com/xevanta)** — "Gapps-Bundle-Android-11.zip" and MediaShell / Google Cast Troubleshooting.
- **OpenJioSTB / Systemless GApps community** — Android TV 11 GApps Magisk module packaging.
- Maintained for educational and personal-device preservation purposes only. Not affiliated with Reliance Jio.

