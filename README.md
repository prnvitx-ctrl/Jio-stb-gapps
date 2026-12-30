# Jio STB (JHSD200 / Franklin) — Bootloader Unlock & Systemless Magisk Root Guide

![Device](https://img.shields.io/badge/Device-Jio%20STB%20JHSD200%20(franklin)-blue)
![SoC](https://img.shields.io/badge/SoC-Amlogic%20S905X2%20(g12a)-orange)
![Android](https://img.shields.io/badge/Android-11%20(Jio%20UHDHybridSTB)-green)
![Root](https://img.shields.io/badge/Root-Magisk%20(Systemless)-00AF9C)

A verified, **Fastboot-free & TWRP-free** guide to unlocking the bootloader and achieving systemless Magisk root on the **Jio UHD Hybrid Set-Top Box (`JHSD200`, codename `franklin`)** using the `tr069native` temporary root toolchain over network ADB (tested from an Android phone via Termux).

---

> [!CAUTION]
> **Read Before Proceeding**
> - **No Fastboot / No TWRP:** Stock Jio bootloader disables standard `fastboot flashing unlock` / recovery flashing. Do **not** run `adb reboot bootloader` or `fastboot flash` commands from generic guides.
> - **Firmware-Specific:** Verified on `JHSD200` build **`11.3.46`** (`Jio/UHDHybridSTB/franklin:11/11.3.46/20260917:user/release-keys`). Do not use `JMSC200A` / `JMSB200A` / `JMSD200A` files.
> - **Irreversible Brick Risk:** Always back up `env` and `boot` before flashing. The unlock tool writes both redundant copies of the U-Boot `env` partition with valid CRC32; a bad write can brick the box.
> - **Warranty & Terms:** Modifying an ISP-provided STB may void warranty/service terms. Use at your own risk.

---

## 📦 Tested Hardware & Build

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
  - In Termux:
    ```bash
    pkg update && pkg upgrade -y
    pkg install android-tools git python curl unzip sqlite -y
    termux-setup-storage
    ```
- **Same Wi-Fi/LAN** between phone/PC and STB.
- **[Massacre80/jio-stb-root-tools](https://github.com/Massacre80/jio-stb-root-tools)** (or compatible `jio_stb_root.sh` toolkit).
- Optional: USB mouse for easier Magisk app navigation on TV.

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
git clone https://github.com/Massacre80/jio-stb-root-tools.git
cd jio-stb-root-tools
chmod +x jio_stb_root.sh full_backup.sh restore_backup.sh
```

Check status:

```bash
./jio_stb_root.sh --ip <STB_IP> status
```

---

## 🔑 Step 2: Deploy Temporary Root (`tr069native`)

Because Magisk `su` is not present yet, the toolkit uses a temporary root via the `tr069native` domain:

```bash
./jio_stb_root.sh --ip <STB_IP> root
```

Expected output:
```text
[+] ROOT SHELL ACTIVE: uid=0(root) gid=0(root) ... context=u:r:tr069native:s0
[+] usage: adb -s <STB_IP>:5555 shell "/data/local/tmp/root.sh '<cmd>'"
```

---

## 💾 Step 3: Backup Stock Partitions

> [!IMPORTANT]
> Never unlock or flash Magisk without backups of `env` and stock `boot`.

### 3.1 Pre-Magisk Backup Workaround
Before Magisk is installed, `su` does not exist on the device, so `full_backup.sh` (`su -c ...`) fails unless adapted:

```bash
sed -i 's/su -c/sh -c/g' full_backup.sh
./full_backup.sh --ip <STB_IP>
```

> [!NOTE]
> On `JHSD200` build `11.3.46`, `full_backup.sh` may report:
> - `cannot read main disk size` / `tail_gpt: dd: -512 < 0`
> - `Magisk su not available — skipping /data/vendor/mediadrm`
> - `find: 'shasum': No such file or directory`
>
> These are non-blocking on this build. The mandatory `env_part.bin` and `boot_stock.img` backups are still created during the `unlock` and `magisk` stages.

### 3.2 Mandatory Backups To Keep Safe
Ensure you copy these outside the phone/STB (e.g., Google Drive / SD card / PC):
- `backups/<timestamp>/env_part.bin` (8 MiB stock U-Boot environment)
- `backups/<timestamp>/env_unlocked.bin` (unlocked env reference; do not restore to relock)
- `backups/<timestamp>/boot_stock.img` (16 MiB stock boot image)

---

## 🔓 Step 4: Unlock Bootloader via `env` Partition Patch

### 4.1 Dry-Run First
```bash
./jio_stb_root.sh --ip <STB_IP> unlock --dry-run
```

Output confirms:
- `env` partition (`start=2531328, size=16384 sectors`)
- Local and `/sdcard/env_part.bin` backup
- Patch preview (`lock=10001000 -> 10100000`)

### 4.2 Perform Actual Unlock
```bash
./jio_stb_root.sh --ip <STB_IP> unlock
```

When prompted:
```text
>>> WRITE the unlocked env to flash? ... Type YES to continue:
```
Type **`YES`** in ALL CAPS and press Enter.  
*(Lowercase `yes` aborts safely with `[x] aborted by user`.)*

What the script does:
1. Backs up both redundant copies (`0x0` and `0x10000`, 64 KiB each).
2. Patches lock bit `10001000` → `10100000` while keeping `EnableSelinux=enforcing`.
3. Recomputes/validates CRC32 (`crc=0xed83a9eb` on stock `11.3.46`).
4. Writes `env`, reads back to `/sdcard/env_verify.bin`, verifies CRC.
5. Reboots STB and waits for ADB.

Success confirmation:
```text
[+] BOOTLOADER UNLOCKED (device_state=unlocked, verifiedbootstate=orange)
STEP 2 COMPLETE: Bootloader is now UNLOCKED
```

> [!NOTE]
> If DHCP assigns a new IP after reboot, run `adb connect <NEW_IP>:5555` before continuing. Give the box 1–2 minutes to boot fully.

---

## 🧬 Step 5: Systemless Magisk Installation

### 5.1 Fix Termux `/tmp` Permission Issue
Termux cannot create files directly in `/tmp`. Patch the script to use `$TMPDIR`:

```bash
mkdir -p $PREFIX/tmp
export TMPDIR=$PREFIX/tmp
sed -i 's|/tmp/magisk_work|${TMPDIR:-/tmp}/magisk_work|g' jio_stb_root.sh
```

### 5.2 Run Magisk Stage
```bash
./jio_stb_root.sh --ip <STB_IP> magisk
```

The script will:
1. Download Magisk (`v31.1` or configured version).
2. Dump stock `boot` (`16,777,216` bytes) → `backups/<timestamp>/boot_stock.img`.
3. Push `boot_patch.sh` kit and run headless (`BOOTMODE=true`).
4. Write patched `boot_magisk.img`, flash it, and verify SHA-256 readback.
5. Install the Magisk APK and reboot.

> [!NOTE]
> `Failed to patch` messages related to DTB/fstab during `boot_patch.sh` are expected/harmless on Amlogic because `dtbo`/`dt` are stored separately. The boot image patch and flash still succeed.

### 5.3 First Boot & Approving Shell
1. After reboot, open **Magisk app** on TV.
2. If a **"Requires additional setup"** popup appears, let it reboot once.
3. Go to **Superuser** tab → tap **`+` / menu** → enable **`Shell` (`com.android.shell`)**.
4. Verify from Termux/ADB:

```bash
adb connect <STB_IP>:5555
adb shell "su -c id"
```

Expected:
```text
uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0
```

---

## 🛡️ Step 6: Recommended Post-Root Actions

### 6.1 Jio App Maintenance (Optional)
```bash
adb shell pm clear com.jio.jiopay
adb shell pm clear com.media.jio.sso.stb
adb shell pm enable --user 0 com.jio.myjiotv
adb shell am start -n com.media.jio.sso.stb/.activity.MediaLoginActivity
```

> [!NOTE]
> `com.jio.myjio` is a mobile MyJio package; on Jio STB, `pm clear com.jio.myjio` may return `Failed` if the package is absent or protected. Check with `pm list packages | grep -i jio` (in TV shell, use `pm list packages jio` if `grep` is unavailable).

### 6.2 Systemless GApps (Android TV 11, 32-bit ARM)

> [!WARNING]
> Official `MindTheGapps/11.0.0-arm-ATV` recovery zips are **not** Magisk modules. Do **not** flash them via Magisk `Install from storage`. Use a Magisk-module repack containing `module.prop` (e.g., `Gapps-Bundle-Android-11.zip` / `MindTheGapps-11.0.0-arm-ATV-Magisk.zip`).

Verify it is a real Magisk module:
```bash
unzip -l Gapps-Bundle-Android-11.zip | grep module.prop
```

Push and install:
```bash
adb push Gapps-Bundle-Android-11.zip /sdcard/
adb shell "su -c 'magisk --install-module /sdcard/Gapps-Bundle-Android-11.zip'"
adb reboot
```

### 6.3 Play Store "Pending" / "Something went wrong" / Uncertified Fix

#### A. Get the Real 19-digit GSF ID (Not `settings get secure android_id`)
`settings get secure android_id` returns the 16-char SSAID. Play Store certification requires the 19-digit GSF ID from `gservices.db`.

On TV shell (`tv:/ $`):
```sh
su -c "cp /data/data/com.google.android.gsf/databases/gservices.db /sdcard/gservices.db"
su -c "chmod 644 /sdcard/gservices.db"
```

On Termux:
```bash
pkg install sqlite -y
adb pull /sdcard/gservices.db ~/gservices.db
sqlite3 ~/gservices.db "select * from main where name = 'android_id';"
```

Example output:
```text
android_id | '3743354896025824987'
```

Register that 19-digit number at:
**https://www.google.com/android/uncertified**

#### B. Bypass Captive Portal & Metered Wi-Fi Checks
```bash
adb shell settings put global captive_portal_detection_enabled 0
adb shell settings put global captive_portal_mode 0
adb shell settings put global private_dns_mode off
adb shell settings put global auto_time 1
adb shell settings put global auto_time_zone 1
```

Mark your Wi-Fi SSID as unmetered (replace `<YOUR_SSID>`):
```bash
adb shell cmd netpolicy set metered-network "<YOUR_SSID>" false
```

#### C. Permissions, Clear Data & Reboot
```bash
adb shell pm enable --user 0 com.android.vending
adb shell appops set com.android.vending REQUEST_INSTALL_PACKAGES allow
adb shell appops set --uid com.android.vending MANAGE_EXTERNAL_STORAGE allow
adb shell pm clear com.android.vending
adb shell pm clear com.google.android.gms
adb shell pm clear com.google.android.gsf
adb shell pm clear com.android.providers.downloads
adb shell am force-stop com.android.vending
adb shell am force-stop com.google.android.gms
adb shell am force-stop com.android.providers.downloads
adb reboot
```

> [!NOTE]
> - `WRITE_EXTERNAL_STORAGE` is deprecated on Android 11 and may throw `Failed transaction (2147483646)` if invoked incorrectly; Play Store does not require it.
> - Always prefix `adb shell` when running from Termux, or drop `adb shell` when already inside `tv:/ $`.
> - If downloads still queue, wait 15–60 minutes after GSF registration or sideload APKs directly with `adb install -r <file.apk>`.
> - **`jio-fixes.zip`** from `JMSB200A` / `JMSK200A` repos is **not officially verified for JHSD200 v2 / 11.3.46** and contains patched firmware-specific files (`PackageInstaller.apk`, `services.jar`). Do not flash blindly.

### 6.4 Remote Sending Multiple Swipes Per Click
Replace weak remote batteries first, then adjust key-repeat timing:
```bash
adb shell settings put secure key_repeat_timeout 1000
adb shell settings put secure key_repeat_delay 300
```
If it persists, check duplicate hardware events:
```bash
adb shell getevent -lt
```

---

## 🔄 Recovery / Unbrick

### Remove Bad Magisk Modules (Bootloop Recovery)
If the box boots or ADB becomes available:
```bash
adb shell "su -c 'magisk --remove-modules'"
adb reboot
```

### Restore Stock `boot` / `env`
- Restore stock boot image:
  ```bash
  ./jio_stb_root.sh --ip <STB_IP> restore-boot backups/<timestamp>/boot_stock.img
  ```
- Restore stock `env` (re-lock bootloader):
  ```bash
  ./jio_stb_root.sh --ip <STB_IP> restore-env backups/<timestamp>/env_part.bin
  ```

---

## ❓ Troubleshooting

| Issue | Cause / Fix |
| :--- | :--- |
| `failed to authenticate` on ADB | Accept "Allow USB debugging" popup on TV screen; run `adb connect <IP>:5555` again. |
| `cd: .../jio-stb-root-tools: No such file` | Clone the repo first: `git clone https://github.com/Massacre80/jio-stb-root-tools.git` and `cd` into it. |
| `no su` during `full_backup.sh` | Run `./jio_stb_root.sh --ip <IP> root` first, or `sed -i 's/su -c/sh -c/g' full_backup.sh`. |
| `cannot read main disk size` / `tail_gpt: dd: -512 < 0` | `mmcblk0` size missing in sysfs on this build; rely on `env_part.bin` + `boot_stock.img` backups. |
| `mktemp: failed to create directory '/tmp/magisk_work.XXXXXX'` | Termux `/tmp` not writable; set `TMPDIR=$PREFIX/tmp` and patch `jio_stb_root.sh`. |
| Unlock aborts with `[x] aborted by user` | Prompt requires exact uppercase `YES`, not `yes`. |
| `sqlite3: inaccessible or not found` on TV | Stock TV lacks `sqlite3`. Copy `gservices.db` to `/sdcard`, pull to Termux, run `pkg install sqlite -y`, then query. |
| `WRITE_EXTERNAL_STORAGE` / `Failed transaction (2147483646)` | Use `adb shell ...` from Termux; Android 11 deprecates write storage grant for Play Store. |
| `Failed` on `pm clear com.jio.myjio` | Package may be absent or protected; verify with `pm list packages jio`. |
| Play Store stuck on "Pending" | Register 19-digit GSF ID, disable captive portal, mark Wi-Fi unmetered, clear `vending`/`gms`/`gsf`, or sideload via `adb install -r`. |
| Remote sends 2–3 swipes per click | Replace battery; set `key_repeat_timeout 1000` and `key_repeat_delay 300`. |

---

## 🙏 Credits & Disclaimer

- **[Massacre80/jio-stb-root-tools](https://github.com/Massacre80/jio-stb-root-tools)** — `tr069native` temporary root, `env` unlock, and Magisk automation.
- **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)** — Magisk root framework.
- **OpenJioSTB / Systemless GApps community** — Android TV MindTheGapps repacks.
- Educational and personal-device preservation purposes only. Not affiliated with Reliance Jio.
