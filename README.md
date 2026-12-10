# WIFI GUARD v1.5 — RED TEAM BD

**DEVELOPER BY ˗ˋˏ𝐒𝐀𝐁𝐁𝐈𝐑 Ø𝐗ˎˊ˗**

See who is using your Wi-Fi. Block anyone you want. Termux tool, no root needed.

## Features

- **[1] SCAN WIFI** — Find every device on your Wi-Fi (IP, MAC, brand)
- **[2] SHOW DEVICES** — List scanned devices
- **[3] BLOCK DEVICE** — Block a device (router MAC filter + optional root force-block)
- **[4] UNBLOCK DEVICE** — Remove a device from the block list
- **[5] WATCH MODE** — Alert when a new device joins your Wi-Fi
- **[6] MY WIFI INFO** — SSID, IP, MAC, Router
- **[7] CHECK SETUP** — Diagnose what is missing on the phone
- **[8] MANUAL SETUP** — Type the router IP yourself (always works)

## Install & Run (Termux — one command)

```bash
pkg update -y && pkg install -y nmap iproute2 && curl -sL https://raw.githubusercontent.com/sabbirooox/wifi-guard/main/wifi-guard.sh -o wifi-guard.sh && chmod +x wifi-guard.sh && bash wifi-guard.sh
```

## How BLOCK works

Without root, a phone cannot kick a device off Wi-Fi directly. BLOCK works
through the router MAC filter: the tool gives you the device MAC and opens
the router page — add the MAC to Wireless MAC Filtering and that device
loses Wi-Fi at once. Rooted phones also get a FORCE BLOCK (arpspoof) option.

## If auto-detect fails

Some phones hide the Wi-Fi IP from Termux. Use option **[8] MANUAL SETUP**
and type your router IP (find it in Settings → Wi-Fi → tap your network →
Gateway, usually `192.168.1.1` or `192.168.0.1`). Then press **1** to scan.

## Requirements

- Termux (Android)
- `nmap` and `iproute2` (installed automatically by the run command)

## Credit

**RED TEAM BD — SECURITY OPERATION**
**DEVELOPER BY ˗ˋˏ𝐒𝐀𝐁𝐁𝐈𝐑 Ø𝐗ˎˊ˗**
