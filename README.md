# Jio STB (JHSD200) — Bootloader Unlock & Magisk Root Guide

![Device](https://img.shields.io/badge/Device-Jio%20STB%20JHSD200%20(franklin)-blue)
![SoC](https://img.shields.io/badge/SoC-Amlogic%20S905X2%20(g12a)-orange)
![Android](https://img.shields.io/badge/Android-11%20(Stock%20JioOS)-green)
![Root](https://img.shields.io/badge/Root-Magisk-00AF9C)

A step-by-step guide and toolkit for unlocking the bootloader and rooting the **Jio Set-Top Box (`JHSD200`)** using **Magisk**, while keeping a full verifiable stock backup.

---

> [!CAUTION]
> **Read Before Proceeding**
> - **Brick Risk:** Unlocking the bootloader or flashing mismatched `boot`/`recovery`/`vbmeta` images can permanently brick your device. On many `JHSD200` units, hardware recovery and USB BootROM access are restricted—assume a bad flash may be unrecoverable without a prior backup and working recovery path.
> - **Model Lock:** Only follow this guide if your exact hardware matches the table below. Do **not** flash images built for `JMSC200A`, `JMSB200A`, or `JMSD200A` onto a `JHSD200`.
> - **Warranty & Terms:** Modifying a leased/ISP-provided set-top box may void support or violate service terms. Proceed at your own risk.

---

## 📦 Tested Hardware

| Specification | Value |
| :--- | :--- |
| **Model** | Jio UHD Hybrid STB (`JHSD200`) |
| **Codename** | `franklin` |
| **SoC** | Amlogic S905X2 (`amlogic,g12a`) |
| **RAM / Storage** | 2 GB DDR4 / 8 GB eMMC |
| **Wi-Fi / BT** | Realtek `RTL8822CS` (`024C:C822`) |
| **Stock Firmware** | Android 11 (Kernel `4.9.269`) |

---

## 📋 Prerequisites

- **Network ADB Enabled** on your Jio STB (port `5555` open on local Wi-Fi/Ethernet).
- **PC (Windows/Linux)** or **Android Phone with Termux** (`android-tools` / `adb` & `fastboot` installed).
- **USB Mouse & Keyboard** (recommended for navigating Magisk/TWRP and first-boot prompts).
- **USB Pendrive (4 GB+)** formatted as FAT32/exFAT (recommended for TWRP backups).
- Latest **[Magisk APK](https://github.com/topjohnwu/Magisk/releases)**.
- Stock `boot.img` matching your exact firmware build (or dump it after obtaining temporary root/recovery access).

---

## 🛠️ Step 1: Connect & Verify Hardware

Connect to your STB over ADB and confirm the model, codename, SoC, and current bootloader lock status:

```sh
adb connect <STB_IP>:5555
adb devices
```

Run the verification check:

```sh
adb shell '
echo "Model:   $(getprop ro.product.model)"
echo "Device:  $(getprop ro.product.device)"
echo "Android: $(getprop ro.build.version.release)"
echo "Kernel:  $(uname -r)"
echo "VBoot:   $(getprop ro.boot.verifiedbootstate)"
echo "Locked:  $(getprop ro.boot.flash.locked)"
cat /proc/device-tree/compatible 2>/dev/null | tr "\000" "\n"
'
```

Confirm:
- `Device` is **`franklin`**
- `compatible` includes **`amlogic,g12a`**
- If `Locked` is `0` (or `VBoot` is `orange`), your bootloader is already unlocked and you can jump straight to **Step 3 / Step 4**.

---

## 💾 Step 2: Back Up Stock Partitions (Mandatory)

> [!IMPORTANT]
> Never flash a patched `boot.img`, TWRP, or custom ROM without backing up your stock partitions and verifying their checksums first.

If you have shell/root or TWRP access, back up `boot`, `recovery`, `dtbo`, `vbmeta`, and `super`:

```sh
# Dump critical partitions (51 MB total)
adb shell 'su -c "mkdir -p /data/local/tmp/stock_bak && \
  for p in boot recovery dtbo vbmeta; do \
    dd if=/dev/block/by-name/$p of=/data/local/tmp/stock_bak/${p}.img bs=1M; \
  done && chmod 644 /data/local/tmp/stock_bak/*"'

mkdir -p ./jhsd200_stock_bak
adb pull /data/local/tmp/stock_bak/. ./jhsd200_stock_bak/
adb shell 'su -c "rm -rf /data/local/tmp/stock_bak"'
```

Stream and compress the full `super` partition (`~1.71 GB`) directly to your PC/phone without using STB storage, then verify SHA-256:

```sh
adb exec-out 'su -c "dd if=/dev/block/by-name/super bs=4M 2>/dev/null"' \
  | gzip -1 > ./jhsd200_stock_bak/super.img.gz

# Verify integrity (both hashes must match)
gzip -dc ./jhsd200_stock_bak/super.img.gz | sha256sum
adb shell 'su -c "sha256sum /dev/block/by-name/super"'
```

Store `jhsd200_stock_bak/` safely on Google Drive or a PC.

---

## 🔓 Step 3: Unlock the Bootloader

> [!WARNING]
> Unlocking the bootloader typically triggers a factory reset and wipes `/data`. Back up any important apps or settings before continuing.

1. Reboot the STB into bootloader/fastboot mode:
   ```sh
   adb reboot bootloader
   ```
2. Verify fastboot detection (over USB A-to-A cable on a PC):
   ```sh
   fastboot devices
   ```
3. Unlock the bootloader:
   ```sh
   fastboot flashing unlock
   ```
   *(If your U-Boot build uses legacy commands, try `fastboot oem unlock` instead.)*
4. Confirm on screen (if prompted) and reboot:
   ```sh
   fastboot reboot
   ```

> [!NOTE]
> Some Jio STB firmware builds restrict standard `fastboot` commands. If your unit requires a firmware-specific U-Boot / Stage-2 unlock script, place your script in `scripts/` and link the exact instructions here.

---

## 🧬 Step 4: Root with Magisk

### 1. Install the Magisk App
Download the latest official Magisk APK and install it on your STB (or patch `boot.img` on any Android phone using the same Magisk version):

```sh
adb install -r Magisk-vXX.X.apk
```

### 2. Patch Stock `boot.img`
1. Push your stock `boot.img` to `/sdcard/Download/`:
   ```sh
   adb push ./jhsd200_stock_bak/boot.img /sdcard/Download/boot.img
   ```
2. Open the **Magisk** app (use a USB mouse if D-pad navigation is limited).
3. Tap **Install → Select and Patch a File**, then select `/sdcard/Download/boot.img`.
4. Tap **Let's Go** and wait for `All done!`.
5. Pull the patched image back to your PC/phone:
   ```sh
   adb pull /sdcard/Download/magisk_patched-*.img ./magisk_patched.img
   ```

### 3. Flash the Patched `boot.img`

**Option A — Via Fastboot (Recommended):**
```sh
adb reboot bootloader
fastboot flash boot magisk_patched.img
fastboot reboot
```

**Option B — Via TWRP Recovery:**
1. Copy `magisk_patched.img` to a USB pendrive and plug it into the STB.
2. Boot into TWRP (`adb reboot recovery`).
3. Go to **Install → Install Image → Select Storage (USB OTG)**, pick `magisk_patched.img`, select the **Boot** partition, and swipe to flash.
4. Reboot to System.

### 4. Verify Root Access
Once the box boots back into Android:

```sh
adb connect <STB_IP>:5555
adb shell "su -c id"
```

Accept the superuser prompt on the TV screen. Output should show:
```text
uid=0(root) gid=0(root) context=u:r:magisk:s0
```

---

## 🛡️ Step 5: Recommended Post-Root Steps

Block silent Jio OTA updates so a firmware push doesn't overwrite root or lock out ADB:

```sh
adb shell settings put global adb_allowed_connection_time 0
adb shell settings put global ota_disable_automatic_update 1
adb shell pm disable-user --user 0 com.jio.httpupdate
adb shell pm disable-user --user 0 com.jio.usbupdate
```

> [!TIP]
> On `JHSD200` / `JHSC200` boxes, **avoid disabling `com.jio.tr069client`** if your ADB-on-boot setup relies on it.

### Optional Next Steps
- **GApps Bundle:** Download from the **[Releases](https://github.com/<YOUR_USERNAME>/<YOUR_REPO>/releases)** page.
- **Custom Launcher:** Install an alternative launcher (e.g., Projectivy / CleanYourTV) *before* disabling the stock Jio launcher.

---

## 🔄 Restore Stock Firmware / Unroot

To remove Magisk and revert to stock `boot`:

```sh
# Via Fastboot
adb reboot bootloader
fastboot flash boot ./jhsd200_stock_bak/boot.img
fastboot flash dtbo ./jhsd200_stock_bak/dtbo.img
fastboot flash vbmeta ./jhsd200_stock_bak/vbmeta.img
fastboot reboot
```

If you also modified `super` and want a full restore to stock JioOS, decompress `super.img.gz` (`gunzip -k super.img.gz`) and flash `super.img` via TWRP or fastboot, then perform **Wipe → Format Data**.

---

## ❓ Troubleshooting

- **`adb connect` says `Connection refused`:** Your router likely assigned the STB a new IP address after reboot. Check the current IP in **TV Settings → Network** or scan your subnet for port `5555`.
- **Bootloop after flashing `magisk_patched.img`:** Reboot into fastboot or TWRP and re-flash your original backed-up `boot.img`. Make sure `boot.img` came from the *exact* same firmware version installed on the box.
- **Magisk UI hard to navigate with Jio remote:** Plug in a standard USB mouse to complete patching and grant initial root permissions.

---

## 🙏 Credits & Disclaimer

- **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)** — Magisk root framework.
- **Jio STB Modding Community** — Reverse engineering, ADB unlock tooling, and hardware documentation.
- This repository is for educational and personal-device preservation purposes only and is not affiliated with Reliance Jio.
