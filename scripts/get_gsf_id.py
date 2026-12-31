#!/usr/bin/env python3
"""Extract the numeric Google Services Framework (GSF) ID from a rooted Jio STB."""

import os
import re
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

    target_ip = re.sub(r":5555$", "", sys.argv[1])
    target = f"{target_ip}:5555"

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
            if not os.path.isfile(local_db) or os.path.getsize(local_db) == 0:
                print("[x] Pulled gservices.db is missing or empty.")
                sys.exit(1)
        except subprocess.CalledProcessError:
            print("[x] Could not read gservices.db. Ensure Magisk root (su) is granted and Play Store was opened once on TV.")
            sys.exit(1)
        finally:
            subprocess.run(["adb", "-s", target, "shell", "rm -f /sdcard/gservices.db"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        try:
            with sqlite3.connect(local_db) as conn:
                row = conn.execute("SELECT value FROM main WHERE name='android_id'").fetchone()
        except sqlite3.Error as err:
            print(f"[x] Could not read the pulled gservices.db: {err}")
            sys.exit(1)

        if row and row[0] and re.fullmatch(r"[0-9]{15,20}", str(row[0])):
            print(f"\n[+] GSF ID: {row[0]}")
            print("[+] Register at: https://www.google.com/android/uncertified")
            print("[!] Use the SAME Gmail account signed in on your TV Play Store.")
            print("[!] Do NOT clear com.google.android.gsf after registering.\n")
        elif row and row[0]:
            print("[x] The GSF ID is not numeric or is outside the valid 15-20 digit range.")
            sys.exit(1)
        else:
            print("[!] GSF ID not generated yet. Open Play Store on TV, wait 1-2 minutes, and retry.")
            sys.exit(1)


if __name__ == "__main__":
    main()
