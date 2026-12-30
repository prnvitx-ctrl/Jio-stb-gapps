#!/usr/bin/env python3
"""Extract the 19-digit Google Services Framework (GSF) ID from a rooted Jio STB."""

import os
import sqlite3
import subprocess
import sys
import tempfile


def run(cmd):
    return subprocess.run(cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 scripts/get_gsf_id.py <STB_IP>")
        sys.exit(1)

    target = f"{sys.argv[1]}:5555"

    try:
        run(["adb", "connect", target])
    except (FileNotFoundError, subprocess.CalledProcessError) as err:
        print(f"[x] ADB connection failed: {err}")
        sys.exit(1)

    with tempfile.TemporaryDirectory() as tmp:
        local_db = os.path.join(tmp, "gservices.db")
        try:
            run([
                "adb", "-s", target, "shell",
                "su -c 'cp /data/data/com.google.android.gsf/databases/gservices.db /sdcard/gservices.db && chmod 644 /sdcard/gservices.db'"
            ])
            run(["adb", "-s", target, "pull", "/sdcard/gservices.db", local_db])
        except subprocess.CalledProcessError:
            print("[x] Could not read gservices.db. Ensure Magisk root (su) is granted and Play Store was opened once on TV.")
            sys.exit(1)
        finally:
            subprocess.run(["adb", "-s", target, "shell", "rm -f /sdcard/gservices.db"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        conn = sqlite3.connect(local_db)
        row = conn.execute("SELECT value FROM main WHERE name='android_id'").fetchone()
        conn.close()

        if row and row[0]:
            print(f"\n[+] 19-Digit GSF ID: {row[0]}")
            print("[+] Register at: https://www.google.com/android/uncertified")
            print("[!] Use the SAME Gmail account signed in on your TV Play Store.")
            print("[!] Do NOT clear com.google.android.gsf after registering.\n")
        else:
            print("[!] GSF ID not generated yet. Open Play Store on TV, wait 1-2 minutes, and retry.")


if __name__ == "__main__":
    main()
