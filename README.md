# Jio STB (JHSD200 / Franklin) — Bootloader Unlock, Magisk Root & Systemless GApps

![Device](https://img.shields.io/badge/Device-Jio%20STB%20JHSD200%20%28franklin%29-blue)
![SoC](https://img.shields.io/badge/SoC-Amlogic%20S905X2%20%28g12a%29-orange)
![Android](https://img.shields.io/badge/Android-11%20%28Jio%20UHDHybridSTB%29-green)
![Root](https://img.shields.io/badge/Root-Magisk%20%28Systemless%29-00AF9C)
[![Releases](https://img.shields.io/badge/Releases-Download%20GApps-brightgreen)](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)

A verified, **Fastboot-free & TWRP-free** guide to unlocking the bootloader, achieving systemless Magisk root, and installing Android TV GApps on the **Jio UHD Hybrid Set-Top Box (`JHSD200`, codename `franklin`)** using the `tr069native` temporary root toolchain over network ADB (tested from an Android phone via Termux).

---

> [!CAUTION]
> **Read Before Proceeding**
> - **No Fastboot / No TWRP Required:** Stock Jio firmware restricts standard `fastboot flashing unlock` / recovery flashing. Do **not** run `adb reboot bootloader` or generic `fastboot flash` commands.
> - **Firmware-Specific:** Verified on `JHSD200` build **`11.3.46`** (`Jio/UHDHybridSTB/franklin:11/11.3.46/20260917:user/release-keys`). Do **not** use `JMSC200A`, `JMSB200A`, or `JMSD200A` files.
> - **Irreversible Brick Risk:** Always back up `env` and `boot` before flashing. The unlock tool writes both redundant copies of the U-Boot `env` partition with valid CRC32; a bad write can brick the box.
> - **Warranty & Terms:** Modifying an ISP-provided STB may void warranty or service terms. Proceed at your own risk.

---

## 📦 Downloads (Releases)

All pre-tested flashable modules and custom files for this repository are hosted in the **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** section:

- **`Gapps-Bundle-Android-11.zip`** (~87.1 MB) — Systemless Magisk module containing Android TV 11 GApps (`armeabi-v7a`), permissions/sysconfig whitelists, and a custom boot animation.
- **Additional Custom Files / Modules** — Check the latest release notes in **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** for any extra custom APKs, helper files, or updated bundles uploaded alongside the GApps module.

---

## 🖥️ Tested Hardware & Build

| Specification | Value |
| :--- | :--- |
| **Model** | Jio UHD Hybrid STB (`JHSD200`) |
| **Codename** | `franklin` |
| **SoC** | Amlogic S905X2 (`amlogic,g12a`) |
| **Userspace ABI** | `armeabi-v7a` (32-bit) |
| **RAM / Storage** | 2 GB DDR4 / 8 GB eMMC (~3.9 GB `/data`) |
| **Stock Firmware** | Android 11 / Build `11.3.46` (Kernel `4.9.269`) |
| **Root Method** | Systemless Magisk (patched `boot` partition) |
| **Unlock Method** | Direct U-Boot `env` partition patch (`lock=10001000 -> 10100000`) |

### Observed Partition Layout

| Partition | Start Sector | Size (Sectors) | Size |
| :--- | :--- | :--- | :--- |
| `env` | `2531328` | `16384` | 8 MiB (`8,388,608` bytes) |
| `boot` | `2809856` | `32768` | 16 MiB (`16,777,216` bytes) |
| `super` | — | — | ~1.71 GiB |

---

## 📋 Prerequisites

- **Network ADB enabled** on the STB (`port 5555`).
- **Android Phone with Termux** (recommended) or Linux/PC with `adb`.
  ```bash
  pkg update && pkg upgrade -y
  pkg install android-tools git python curl unzip sqlite -y
  termux-setup-storage
  ```
- **Same Wi-Fi/LAN** between your phone/PC and the STB.
- **[Massacre80/jio-stb-root-tools](https://github.com/Massacre80/jio-stb-root-tools)** (`jio_stb_root.sh` toolkit).
- **`Gapps-Bundle-Android-11.zip`** (and any extra files you need) from this repo's **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** page.
- Optional: **USB mouse** for easier Magisk app navigation on TV.

---

## 🛠️ Step 1: Connect & Verify Device

```bash
adb connect <STB_IP>:5555
adb devices
```

Confirm model, firmware, and ABI:

```bash
adb shell getprop ro.product.model
adb shell getprop ro.build.fingerprint
adb shell getprop ro.product.cpu.abi
```

Expected:
- Model: `JHSD200`
- Fingerprint: `Jio/UHDHybridSTB/franklin:11/11.3.46/...`
- ABI: `armeabi-v7a`

Clone the toolkit and set permissions:

```bash
cd ~
git clone [https://github.com/Massacre80/jio-stb-root-tools.git](https://github.com/Massacre80/jio-stb-root-tools.git)
cd jio-stb-root-tools
chmod +x jio_stb_root.sh full_backup.sh restore_backup.sh
```

Check current status:

```bash
./jio_stb_root.sh --ip <STB_IP> status
```

---

## 🔑 Step 2: Deploy Temporary Root (`tr069native`)

Because Magisk `su` is not installed yet, the toolkit establishes temporary root via the `tr069native` domain:

```bash
./jio_stb_root.sh --ip <STB_IP> root
```

Expected output:
```text
[+] ROOT SHELL ACTIVE: uid=0(root) gid=0(root) ... context=u:r:tr069native:s0
[+] usage: adb -s <STB_IP>:5555 shell "/data/local/tmp/root.sh '<cmd>'"
```

---

## 💾 Step 3: Mandatory Backups

> [!IMPORTANT]
> Never unlock or flash Magisk without keeping off-device copies of your stock `env` and `boot` partitions.

- **Pre-Magisk (Automatic):** `full_backup.sh` relies on Magisk `su`, so do **not** expect a full backup before Step 5. Instead, `jio_stb_root.sh` automatically dumps and saves the mandatory backups during the `unlock` and `magisk` stages:
  - `backups/<timestamp>/env_part.bin` (8 MiB stock U-Boot environment)
  - `backups/<timestamp>/env_unlocked.bin` (unlocked env reference — do **not** restore this to relock)
  - `backups/<timestamp>/boot_stock.img` (16 MiB stock boot image)
- **Post-Magisk (Full Backup):** Once Magisk `su` is active after **Step 5**, run `./full_backup.sh --ip <STB_IP>` and/or stream your full `super` partition (`~1.71 GiB`) directly to your phone/PC:

```bash
mkdir -p ~/jhsd200_stock_bak
adb -s <STB_IP>:5555 exec-out 'su -c "dd if=/dev/block/by-name/super bs=4M 2>/dev/null"' \
  | gzip -1 > ~/jhsd200_stock_bak/super.img.gz

# Verify SHA-256 (both hashes must match)
gzip -dc ~/jhsd200_stock_bak/super.img.gz | sha256sum
adb -s <STB_IP>:5555 shell 'su -c "sha256sum /dev/block/by-name/super"'
```

> [!NOTE]
> On `JHSD200` build `11.3.46`, `full_backup.sh` may show non-blocking warnings (`cannot read main disk size`, `tail_gpt: dd: -512 < 0`, or `shasum: No such file or directory`). Always copy `env_part.bin`, `boot_stock.img`, and `super.img.gz` off the device (Google Drive / PC).

---

## 🔓 Step 4: Unlock Bootloader via `env` Partition Patch

### 4.1 Dry-Run First
```bash
./jio_stb_root.sh --ip <STB_IP> unlock --dry-run
```

Verify the output shows:
- `env` partition (`start=2531328, size=16384 sectors`)
- Local and `/sdcard/env_part.bin` backup created
- Patch preview (`lock=10001000 -> 10100000`)

### 4.2 Perform Actual Unlock
```bash
./jio_stb_root.sh --ip <STB_IP> unlock
```

When prompted:
```text
>>> WRITE the unlocked env to flash? ... Type YES to continue:
```
Type **`YES`** in ALL CAPS and press Enter. *(Lowercase `yes` aborts safely with `[x] aborted by user`.)*

What the script does:
1. Backs up both redundant copies (`0x0` and `0x10000`, 64 KiB each).
2. Patches lock bit `10001000` → `10100000` while keeping `EnableSelinux=enforcing`.
3. Recomputes and validates the device-unique CRC32 checksum.
4. Writes `env`, reads it back to `/sdcard/env_verify.bin`, and verifies the CRC.
5. Reboots the STB and waits for ADB.

Success confirmation:
```text
[+] BOOTLOADER UNLOCKED (device_state=unlocked, verifiedbootstate=orange)
STEP 2 COMPLETE: Bootloader is now UNLOCKED
```

> [!NOTE]
> Give the box 1–2 minutes to boot fully. If DHCP assigns a new IP after reboot, reconnect with `adb connect <NEW_IP>:5555`.

---

## 🧬 Step 5: Systemless Magisk Installation

### 5.1 Fix Termux `/tmp` Permission Issue
Termux cannot write directly to `/tmp`. Patch the script to use `$TMPDIR`:

```bash
mkdir -p "$PREFIX/tmp"
export TMPDIR="$PREFIX/tmp"
sed -i 's|/tmp/magisk_work|${TMPDIR:-/tmp}/magisk_work|g' jio_stb_root.sh
```

### 5.2 Run Magisk Stage
```bash
./jio_stb_root.sh --ip <STB_IP> magisk
```

The script will:
1. Download Magisk (configured version).
2. Dump stock `boot` (`16,777,216` bytes) → `backups/<timestamp>/boot_stock.img`.
3. Push `boot_patch.sh` kit and patch headlessly (`BOOTMODE=true`).
4. Flash patched `boot_magisk.img` and verify SHA-256 readback.
5. Install the Magisk APK and reboot.

> [!NOTE]
> `Failed to patch` messages for DTB/fstab during `boot_patch.sh` are normal on Amlogic because `dtbo`/`dt` live on separate partitions.

### 5.3 First Boot & Approving Root Access
1. After reboot, open the **Magisk** app on the TV (use a USB mouse if needed).
2. If a **"Requires additional setup"** dialog appears, accept and let it reboot once.
3. Run the verification command from Termux:
   ```bash
   adb connect <STB_IP>:5555
   adb shell "su -c id"
   ```
4. When the **Superuser Request** popup appears on the TV screen, select **Grant** (you can confirm `Shell` is enabled under Magisk's **Superuser** tab afterward).

Expected output:
```text
uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0
```

---

## 🛡️ Step 6: Post-Root Setup & Systemless GApps

### 6.1 Block Silent Jio OTA Updates (Recommended)
Prevent background Jio firmware updates from overwriting your patched `boot` image or locking ADB:

```bash
adb shell settings put global adb_allowed_connection_time 0
adb shell settings put global ota_disable_automatic_update 1
adb shell pm disable-user --user 0 com.jio.httpupdate
adb shell pm disable-user --user 0 com.jio.usbupdate
```

> [!TIP]
> Do **not** disable `com.jio.tr069client` on `JHSD200` if you rely on it for ADB/temp-root recovery.

### 6.2 Install Systemless GApps Magisk Module
Download **`Gapps-Bundle-Android-11.zip`** (and any extra custom files you want) from this repository's **[Releases](https://github.com/prnvitx-ctrl/Jio-stb-gapps/releases)** page.

> [!WARNING]
> Standard `MindTheGapps/11.0.0-arm-ATV` recovery zips are **not** Magisk modules and will fail in Magisk. Always use the Magisk-module bundle from **Releases** (must contain `module.prop`).

#### What's Inside `Gapps-Bundle-Android-11.zip` (~87.1 MB compressed / ~126.2 MB unpacked)
- **Core Services:** `GoogleServicesFramework` (GSF), `PrebuiltGmsCorePano` (Android TV Play Services), `GoogleFeedback`, `GoogleOneTimeInitializer`, `SssAuthbridgePrebuilt`
- **Android TV Apps:** `Tubesky` (Google Play Store for Android TV), `Katniss` (Google Assistant), `AtvRemoteService` (Android TV Remote Service), `Backdrop` (Ambient Mode), `talkback` (Accessibility), `GoogleCalendarSyncAdapter`
- **Permissions & Whitelists:** `privapp-permissions-google-se.xml`, `privapp-permissions-google-p.xml`, `privapp-permissions-atv-product.xml`, `google.xml`, `google_atv.xml`, `google-hiddenapi-package-whitelist.xml`
- **Boot Animation:** Custom `system/media/bootanimation.zip`

Verify the zip contains `module.prop`, push it to the STB, and install via Magisk:

```bash
unzip -l Gapps-Bundle-Android-11.zip | grep module.prop
adb push Gapps-Bundle-Android-11.zip /sdcard/
adb shell "su -c 'magisk --install-module /sdcard/Gapps-Bundle-Android-11.zip'"
adb reboot
```

*(If you also downloaded additional custom modules or APKs from **Releases**, install Magisk `.zip` modules with `magisk --install-module` and standard `.apk` files with `adb install -r <file>.apk`.)*

### 6.3 Fix Play Store "Pending" / "Something went wrong" / Uncertified

Follow this **exact order** — clearing `com.google.android.gsf` *after* registering will generate a brand-new GSF ID and invalidate your registration.

#### A. Network Fixes, Permissions & Clean Reset (Do This First)
```bash
# Disable captive portal / Private DNS interference & sync time
adb shell settings put global captive_portal_detection_enabled 0
adb shell settings put global captive_portal_mode 0
adb shell settings put global private_dns_mode off
adb shell settings put global auto_time 1
adb shell settings put global auto_time_zone 1

# Mark your Wi-Fi SSID as unmetered (replace <YOUR_SSID>)
adb shell cmd netpolicy set metered-network "<YOUR_SSID>" false

# Enable Play Store & grant install/storage ops
adb shell pm enable --user 0 com.android.vending
adb shell appops set com.android.vending REQUEST_INSTALL_PACKAGES allow
adb shell appops set --uid com.android.vending MANAGE_EXTERNAL_STORAGE allow

# Clean reset before generating the GSF ID you will register
adb shell pm clear com.android.vending
adb shell pm clear com.google.android.gms
adb shell pm clear com.google.android.gsf
adb shell pm clear com.android.providers.downloads
adb reboot
```

#### B. Extract Your 19-Digit GSF ID & Register Device
After reboot, wait 1–2 minutes and open the **Play Store** once on the TV so `gservices.db` initializes. Then extract the real 19-digit GSF ID from Termux (do **not** use `settings get secure android_id`, which returns the 16-char SSAID):

```bash
adb shell "su -c 'cp /data/data/com.google.android.gsf/databases/gservices.db /sdcard/gservices.db && chmod 644 /sdcard/gservices.db'"
adb pull /sdcard/gservices.db ~/gservices.db
adb shell rm -f /sdcard/gservices.db
sqlite3 ~/gservices.db "select * from main where name = 'android_id';"
```

Example output:
```text
android_id|1234567890123456789
```

Register that 19-digit number at: **https://www.google.com/android/uncertified**

#### C. Refresh Play Store Without Wiping GSF
Wait **15–60 minutes** for Google's servers to sync, then clear **only** Play Store and Play Services (**do not clear `com.google.android.gsf`**) and reboot:

```bash
adb shell pm clear com.android.vending
adb shell pm clear com.google.android.gms
adb shell pm clear com.android.providers.downloads
adb reboot
```

> [!NOTE]
> - `WRITE_EXTERNAL_STORAGE` is deprecated on Android 11 and may throw `Failed transaction (2147483646)` if granted incorrectly; Play Store does not require it.
> - **`jio-fixes.zip`** from `JMSB200A` / `JMSK200A` repos is **not verified for `JHSD200` / `11.3.46`** and replaces firmware-specific system files (`PackageInstaller.apk`, `services.jar`). Do not flash it blindly.

### 6.4 Jio SSO / Live TV Login Fix (Optional)
Run this **only** if JioTV+ or Jio STB SSO login stops working after rooting:

```bash
adb shell pm clear com.jio.jiopay
adb shell pm clear com.media.jio.sso.stb
adb shell pm enable --user 0 com.jio.myjiotv
adb shell am start -n com.media.jio.sso.stb/.activity.MediaLoginActivity
```

> [!NOTE]
> `com.jio.myjio` is a mobile package and may return `Failed` on the STB. List installed Jio packages with `adb shell pm list packages jio`.

### 6.5 Fix Remote Sending Multiple Swipes Per Click (Optional)
Replace weak remote batteries first, then adjust key-repeat timing:

```bash
adb shell settings put secure key_repeat_timeout 1000
adb shell settings put secure key_repeat_delay 300
```

If it persists, inspect raw input events with `adb shell getevent -lt`.

---

## 🔄 Recovery / Unbrick

### Remove Bad Magisk Modules (Soft Bootloop Recovery)
If the box boots far enough for network ADB to connect:

```bash
adb shell "su -c 'magisk --remove-modules'"
adb reboot
```

### Restore Stock `boot` or `env`
Check the exact restore options supported by your cloned copy of the toolkit before running:

```bash
./restore_backup.sh --help
./jio_stb_root.sh --help
```

To manually restore your stock `boot` image over root shell (unrooting while keeping bootloader unlocked):

```bash
adb push backups/<timestamp>/boot_stock.img /data/local/tmp/boot_stock.img
adb shell "su -c 'dd if=/data/local/tmp/boot_stock.img of=/dev/block/by-name/boot bs=1M && sync'"
adb reboot
```

*(Only restore `env_part.bin` via `restore_backup.sh` if you intend to relock the bootloader — never relock while running a modified `boot` or `super` image.)*

---

## ❓ Troubleshooting

| Issue | Cause / Fix |
| :--- | :--- |
| `failed to authenticate` on ADB | Accept the "Allow USB debugging" prompt on TV and run `adb connect <IP>:5555` again. |
| `Connection refused` after reboot | DHCP likely assigned a new IP. Check TV network settings or scan your subnet for port `5555`. |
| `cd: .../jio-stb-root-tools: No such file` | Clone the repo first: `git clone https://github.com/Massacre80/jio-stb-root-tools.git`. |
| `no su` during `full_backup.sh` | `full_backup.sh` requires Magisk `su`. Finish Step 5 first; `unlock`/`magisk` automatically back up `env_part.bin` and `boot_stock.img`. |
| `cannot read main disk size` / `tail_gpt: dd: -512 < 0` | Known quirk on `11.3.46`; verify `env_part.bin`, `boot_stock.img`, and manual `super.img.gz` backup instead. |
| `mktemp: failed to create directory '/tmp/magisk_work.XXXXXX'` | Termux `/tmp` is not writable; export `TMPDIR="$PREFIX/tmp"` and patch `jio_stb_root.sh` (Step 5.1). |
| Unlock aborts with `[x] aborted by user` | Confirmation requires exact uppercase `YES`, not `yes`. |
| `sqlite3: inaccessible or not found` on TV | Stock TV lacks `sqlite3`. Pull `gservices.db` to Termux (`pkg install sqlite -y`) and query locally. |
| `WRITE_EXTERNAL_STORAGE` / `Failed transaction (2147483646)` | Prefix commands with `adb shell` from Termux; Android 11 does not need legacy write storage grant for Play Store. |
| Play Store stuck on "Pending" | Follow Step 6.3 in exact order; do **not** clear `com.google.android.gsf` after registering your 19-digit ID. |
| Remote sends 2–3 swipes per click | Replace batteries and set `key_repeat_timeout 1000` / `key_repeat_delay 300`. |

---

## 🙏 Credits & Disclaimer

- **[Massacre80/jio-stb-root-tools](https://github.com/Massacre80/jio-stb-root-tools)** — `tr069native` temporary root, `env` unlock, and Magisk automation.
- **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)** — Magisk systemless root framework.
- **OpenJioSTB / Systemless GApps community** — Android TV 11 GApps Magisk module packaging.
- For educational and personal-device preservation purposes only. Not affiliated with Reliance Jio.
