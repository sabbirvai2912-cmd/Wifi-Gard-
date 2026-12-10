#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  WIFI GUARD v1.5 - RED TEAM BD
#  DEVELOPER BY ˗ˋˏ𝐒𝐀𝐁𝐁𝐈𝐑 Ø𝐗ˎˊ˗
#  v1.5: PREMIUM look - big styled RED TEAM BD banner,
#  spinner while scanning, premium menu.
#  Detection: /system/bin/getprop, /proc/net/fib_trie,
#  /proc/net/route, python socket, MANUAL SETUP (option 8).
#  See who is on your Wi-Fi. Block anyone you want.
#  No root needed for SCAN. BLOCK works through your
#  router MAC filter (the tool opens the router page
#  for you). Rooted phones also get FORCE BLOCK.
# ============================================================

RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
GOLD='\033[1;33m'
NC='\033[0m'

BASE="$HOME/wifi-guard"
DATA="$BASE/devices.txt"
BLOCKED="$BASE/blocked.txt"
KNOWN="$BASE/known.txt"
mkdir -p "$BASE"
touch "$BLOCKED" "$KNOWN" "$DATA"

banner() {
  clear
  echo -e "${RED}════════════════════════════════════════════════${NC}"
  echo ""
  echo -e "         ${GOLD}𝐑 𝐄 𝐃   𝐓 𝐄 𝐀 𝐌   𝐁 𝐃${NC}"
  echo ""
  echo -e "            ${YELLOW}★ SECURITY OPERATION ★${NC}"
  echo ""
  echo -e "${RED}════════════════════════════════════════════════${NC}"
  echo -e "        ${CYAN}W I F I   G U A R D   v1.5${NC}"
  echo -e "     ${YELLOW}DEVELOPER BY ˗ˋˏ𝐒𝐀𝐁𝐁𝐈𝐑 Ø𝐗ˎˊ˗${NC}"
  echo -e "${RED}════════════════════════════════════════════════${NC}"
  echo ""
}

pause() {
  echo ""
  read -p "Press ENTER to continue..."
}

need_nmap() {
  if ! command -v nmap >/dev/null 2>&1; then
    echo -e "${YELLOW}[*] Updating packages, then installing nmap...${NC}"
    pkg update -y >/dev/null 2>&1
    pkg install nmap -y >/dev/null 2>&1
  fi
  if ! command -v ip >/dev/null 2>&1; then
    pkg install iproute2 -y >/dev/null 2>&1
  fi
}

# Android system property reader. /system/bin/getprop
# exists on EVERY Android phone, no root, no package.
sysprop() {
  if [ -x /system/bin/getprop ]; then
    /system/bin/getprop "$1" 2>/dev/null
  elif command -v getprop >/dev/null 2>&1; then
    getprop "$1" 2>/dev/null
  fi
}

wifi_iface() {
  local iface
  iface=$(sysprop wifi.interface)
  [ -n "$iface" ] && { echo "$iface"; return; }
  [ -n "$(sysprop dhcp.wlan0.ipaddress)" ] && { echo "wlan0"; return; }
  [ -n "$(sysprop dhcp.wlan1.ipaddress)" ] && { echo "wlan1"; return; }
  echo "wlan0"
}

manual_gw() {
  [ -s "$BASE/manual.txt" ] && cat "$BASE/manual.txt"
}

# Phone's own IP from /proc/net/fib_trie (kernel table,
# readable without root on most phones).
fib_ip() {
  [ -r /proc/net/fib_trie ] || return
  awk '{prev=$2} /host LOCAL/ {print prev}' /proc/net/fib_trie 2>/dev/null | grep -E '^(192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[01])\.)' | head -1
}

# Gateway from /proc/net/route (hex, little-endian).
route_gw() {
  [ -r /proc/net/route ] || return
  awk '$2=="00000000" && $3!="00000000" {print $3; exit}' /proc/net/route 2>/dev/null | while read -r hex; do
    h1=$((16#${hex:6:2})); h2=$((16#${hex:4:2})); h3=$((16#${hex:2:2})); h4=$((16#${hex:0:2}))
    echo "$h1.$h2.$h3.$h4"
  done
}

# Phone's own IP via python socket (no root, no package
# beyond python). Returns the IP used to reach internet.
py_ip() {
  local py
  py=$(command -v python3 2>/dev/null || command -v python 2>/dev/null)
  [ -z "$py" ] && return
  "$py" -c "import socket; s=socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.connect(('8.8.8.8', 80)); print(s.getsockname()[0])" 2>/dev/null
}

gateway_ip() {
  local gw iface
  gw=$(manual_gw)
  [ -n "$gw" ] && { echo "$gw"; return; }
  iface=$(wifi_iface)
  gw=$(sysprop "dhcp.$iface.gateway")
  [ -z "$gw" ] && gw=$(sysprop dhcp.wlan0.gateway)
  [ -z "$gw" ] && gw=$(sysprop dhcp.wlan1.gateway)
  [ -z "$gw" ] && gw=$(route_gw)
  if [ -z "$gw" ] && command -v termux-wifi-connectioninfo >/dev/null 2>&1; then
    gw=$(termux-wifi-connectioninfo 2>/dev/null | grep -o '"gateway": "[^"]*"' | cut -d'"' -f4)
  fi
  [ -z "$gw" ] && gw=$(ip route 2>/dev/null | awk '/default/ {print $3; exit}')
  echo "$gw"
}

# Find the phone's Wi-Fi IP. Tries every way Android
# allows without root, so one of them works on any phone.
wifi_ip() {
  local ip iface
  iface=$(wifi_iface)
  ip=$(sysprop "dhcp.$iface.ipaddress")
  [ -z "$ip" ] && ip=$(sysprop dhcp.wlan0.ipaddress)
  [ -z "$ip" ] && ip=$(sysprop dhcp.wlan1.ipaddress)
  [ -z "$ip" ] && ip=$(fib_ip)
  [ -z "$ip" ] && ip=$(py_ip)
  if [ -z "$ip" ] && command -v termux-wifi-connectioninfo >/dev/null 2>&1; then
    ip=$(termux-wifi-connectioninfo 2>/dev/null | grep -o '"ip": "[^"]*"' | cut -d'"' -f4)
  fi
  if [ -z "$ip" ]; then
    ip=$(ip -o -f inet addr show 2>/dev/null | awk '/wlan/ {print $4; exit}' | cut -d/ -f1)
  fi
  echo "$ip"
}

subnet() {
  local ip
  ip=$(wifi_ip)
  [ -z "$ip" ] && ip=$(gateway_ip)
  if [ -z "$ip" ]; then
    echo ""
    return
  fi
  echo "$ip" | awk -F. '{print $1"."$2"."$3".0/24"}'
}

vendor_of() {
  local mac="$1"
  local oui
  oui=$(echo "$mac" | tr 'a-f' 'A-F' | tr -d ':' | cut -c1-6)
  case "$oui" in
    3C5A37|9C5A37|001632|0023D6|D0C5D3|F0E1D2) echo "Samsung" ;;
    8C7B9D|F0DC65|BC6C21|A45E60|AC87A3) echo "Apple" ;;
    64CC2E|F4B8A2|0C1C19|B0E1A9|7C1C4E) echo "Xiaomi / Redmi" ;;
    5CCF7F|E8CD2D|FCB6D8|D46E5C) echo "Huawei" ;;
    9C2E9B|4C1FCC|A0D3C1) echo "OPPO" ;;
    5CF7C7|7C76F5|D4D2D6) echo "Vivo" ;;
    9C5CE6|BC7E8B|B88A60) echo "Realme" ;;
    8CB4A6|E86E7E|F4B7B3) echo "OnePlus" ;;
    001A8F|E865D4|14A9E3) echo "TP-Link" ;;
    40167E|6CB2AE|B4A5EF) echo "Tenda" ;;
    00259C|001E58|F0B4D2) echo "D-Link" ;;
    001B63|001E2A) echo "Cisco" ;;
    782B46|D8A25E) echo "Intel / Laptop" ;;
    *) echo "Unknown" ;;
  esac
}

my_mac() {
  local mac
  mac=$(ip link show wlan0 2>/dev/null | awk '/link\/ether/ {print $2; exit}')
  [ -z "$mac" ] && mac=$(ip link show wlan1 2>/dev/null | awk '/link\/ether/ {print $2; exit}')
  [ -z "$mac" ] && mac=$(ip -o link show 2>/dev/null | awk '/wlan/ {print $2; exit}')
  echo "$mac"
}

scan_network() {
  need_nmap
  local sub gw myip
  sub=$(subnet)
  gw=$(gateway_ip)
  myip=$(wifi_ip)
  if [ -z "$sub" ]; then
    echo -e "${RED}[!] Could not find your Wi-Fi network automatically.${NC}"
    echo -e "${YELLOW}Use option 8 MANUAL SETUP and type your router IP.${NC}"
    echo -e "${YELLOW}(Find it: Settings > Wi-Fi > tap your network > Gateway)${NC}"
    return 1
  fi
  echo -e "${CYAN}[*] Scanning $sub ... please wait${NC}"
  nmap -sn "$sub" -oG "$BASE/nmap.grep" >/dev/null 2>&1 &
  local nmap_pid=$!
  local spin='-\|/'
  local i=0
  printf "${CYAN}    "
  while kill -0 $nmap_pid 2>/dev/null; do
    printf "\b${spin:i++%4:1}"
    sleep 0.2
  done
  wait $nmap_pid
  printf "\b ${NC}\n"
  sleep 1
  : > "$DATA"
  # Live IPs straight from nmap's own report, so the scan
  # works even if ip neigh / arp are blocked on the phone.
  grep "Status: Up" "$BASE/nmap.grep" 2>/dev/null | awk '{print $2}' | sort -u | while read -r lip; do
    [ -z "$lip" ] && continue
    mac=""
    if command -v ip >/dev/null 2>&1; then
      mac=$(ip neigh show 2>/dev/null | awk -v ip="$lip" '$1==ip {for(i=1;i<=NF;i++) if($i=="lladdr") print $(i+1)}')
    fi
    if [ -z "$mac" ] && [ -r /proc/net/arp ]; then
      mac=$(awk -v ip="$lip" '$1==ip {print $4}' /proc/net/arp 2>/dev/null)
      [ "$mac" = "00:00:00:00:00:00" ] && mac=""
    fi
    [ -z "$mac" ] && mac="??:??:??:??:??:??"
    ven=$(vendor_of "$mac")
    tag=""
    [ "$lip" = "$gw" ] && tag=" [ROUTER]"
    [ "$lip" = "$myip" ] && tag=" [THIS PHONE]"
    grep -qx "$mac" "$BLOCKED" && tag="$tag [BLOCKED]"
    echo "$lip|$mac|$ven$tag" >> "$DATA"
  done
  # Fallback: full ip neigh dump if nmap found nothing.
  if [ ! -s "$DATA" ] && command -v ip >/dev/null 2>&1; then
    ip neigh show 2>/dev/null | grep -v FAILED | while read -r line; do
      ip=$(echo "$line" | awk '{print $1}')
      mac=$(echo "$line" | awk '{for(i=1;i<=NF;i++) if($i=="lladdr") print $(i+1)}')
      [ -z "$mac" ] && continue
      [ "$mac" = "(incomplete)" ] && continue
      ven=$(vendor_of "$mac")
      tag=""
      [ "$ip" = "$gw" ] && tag=" [ROUTER]"
      [ "$ip" = "$myip" ] && tag=" [THIS PHONE]"
      grep -qx "$mac" "$BLOCKED" && tag="$tag [BLOCKED]"
      echo "$ip|$mac|$ven$tag" >> "$DATA"
    done
  fi
  sort -u "$DATA" -o "$DATA"
  echo -e "${GREEN}[+] Scan done. $(wc -l < "$DATA") device(s) found.${NC}"
}

list_devices() {
  if [ ! -s "$DATA" ]; then
    echo -e "${YELLOW}[!] No scan yet. Run SCAN first.${NC}"
    return 1
  fi
  echo -e "${CYAN}------------------------------------------------${NC}"
  printf "${GOLD}%-4s %-16s %-18s %-14s %s${NC}\n" "NO" "IP" "MAC" "BRAND" "NOTE"
  echo -e "${CYAN}------------------------------------------------${NC}"
  local n=0
  while IFS='|' read -r ip mac ven; do
    n=$((n+1))
    printf "%-4s %-16s %-18s %-14s %s\n" "$n" "$ip" "$mac" "$ven" ""
  done < "$DATA"
  echo -e "${CYAN}------------------------------------------------${NC}"
  echo -e "${GREEN}Total: $n device(s) on your Wi-Fi${NC}"
}

block_device() {
  list_devices || return
  echo ""
  read -p "Enter device NUMBER to block: " num
  local line mac ip
  line=$(sed -n "${num}p" "$DATA")
  [ -z "$line" ] && { echo -e "${RED}[!] Wrong number.${NC}"; return; }
  ip=$(echo "$line" | cut -d'|' -f1)
  mac=$(echo "$line" | cut -d'|' -f2)
  if grep -qx "$mac" "$BLOCKED"; then
    echo -e "${YELLOW}[!] This device is already in your block list.${NC}"
  else
    echo "$mac" >> "$BLOCKED"
    echo -e "${GREEN}[+] $mac added to block list.${NC}"
  fi
  local gw
  gw=$(gateway_ip)
  echo ""
  echo -e "${CYAN}=== HOW TO BLOCK IT (1 minute) ===${NC}"
  echo -e "1. Router page will open now: ${GOLD}http://$gw${NC}"
  echo -e "2. Login (usually admin / admin)"
  echo -e "3. Go to Wireless > Wireless MAC Filtering"
  echo -e "4. Enable filtering, add this MAC and SAVE:"
  echo -e "   ${RED}$mac${NC}"
  echo -e "5. That device will lose Wi-Fi at once."
  echo ""
  read -p "Open router page now? (y/n): " open
  if [ "$open" = "y" ] || [ "$open" = "Y" ]; then
    if command -v termux-open-url >/dev/null 2>&1; then
      termux-open-url "http://$gw"
    else
      echo -e "${YELLOW}Open this in Chrome: http://$gw${NC}"
    fi
  fi
  if command -v arpspoof >/dev/null 2>&1 && [ "$(id -u)" = "0" ]; then
    echo ""
    read -p "ROOT detected. FORCE BLOCK now with arpspoof? (y/n): " force
    if [ "$force" = "y" ] || [ "$force" = "Y" ]; then
      echo -e "${RED}[*] Force-blocking $ip ... (Ctrl+C to stop)${NC}"
      arpspoof -i wlan0 -t "$ip" "$gw"
    fi
  else
    echo -e "${YELLOW}Note: instant kick without router needs root + arpspoof.${NC}"
    echo -e "${YELLOW}Router MAC filter above works on any phone.${NC}"
  fi
}

unblock_device() {
  if [ ! -s "$BLOCKED" ]; then
    echo -e "${YELLOW}[!] Block list is empty.${NC}"
    return
  fi
  echo -e "${CYAN}Blocked MACs:${NC}"
  nl -w2 -s'. ' "$BLOCKED"
  echo ""
  read -p "Enter MAC to unblock (or number): " inp
  if echo "$inp" | grep -qE '^[0-9]+$'; then
    sed -i "${inp}d" "$BLOCKED"
  else
    grep -v -x "$inp" "$BLOCKED" > "$BLOCKED.tmp" && mv "$BLOCKED.tmp" "$BLOCKED"
  fi
  echo -e "${GREEN}[+] Removed from block list. Also remove it from the router MAC filter.${NC}"
}

watch_mode() {
  need_nmap
  echo -e "${CYAN}[*] WATCH MODE started. New device = alert. Ctrl+C to stop.${NC}"
  scan_network >/dev/null 2>&1
  cut -d'|' -f2 "$DATA" | sort -u > "$KNOWN"
  while true; do
    sleep 30
    scan_network >/dev/null 2>&1
    while IFS='|' read -r ip mac ven; do
      if ! grep -qx "$mac" "$KNOWN"; then
        echo -e "${RED}[!] NEW DEVICE: $ip  $mac  ($ven)${NC}"
        echo "$mac" >> "$KNOWN"
        command -v termux-vibrate >/dev/null 2>&1 && termux-vibrate -d 500
      fi
    done < "$DATA"
    echo -e "${GREEN}[$(date +%H:%M:%S)] All clear, $(wc -l < "$DATA") device(s) online.${NC}"
  done
}

my_wifi_info() {
  local gw ip mac ssid
  gw=$(gateway_ip)
  ip=$(wifi_ip)
  mac=$(my_mac)
  ssid="Unknown"
  if command -v termux-wifi-connectioninfo >/dev/null 2>&1; then
    ssid=$(termux-wifi-connectioninfo 2>/dev/null | grep -o '"ssid": "[^"]*"' | cut -d'"' -f4)
    [ -z "$ssid" ] && ssid="Unknown"
  fi
  echo -e "${CYAN}Wi-Fi SSID : ${GOLD}$ssid${NC}"
  echo -e "${CYAN}Interface  : ${GOLD}$(wifi_iface)${NC}"
  echo -e "${CYAN}My IP      : ${GOLD}$ip${NC}"
  echo -e "${CYAN}My MAC     : ${GOLD}$mac${NC}"
  echo -e "${CYAN}Router IP  : ${GOLD}$gw${NC}"
  echo -e "${CYAN}Subnet     : ${GOLD}$(subnet)${NC}"
  echo -e "${CYAN}Blocked    : ${GOLD}$(wc -l < "$BLOCKED") device(s)${NC}"
}

check_setup() {
  echo -e "${CYAN}--- SETUP CHECK ---${NC}"
  if command -v nmap >/dev/null 2>&1; then
    echo -e "${GREEN}[OK] nmap installed${NC}"
  else
    echo -e "${RED}[NO] nmap missing - run: pkg install nmap -y${NC}"
  fi
  if command -v ip >/dev/null 2>&1; then
    echo -e "${GREEN}[OK] ip command found${NC}"
  else
    echo -e "${RED}[NO] ip missing - run: pkg install iproute2 -y${NC}"
  fi
  if command -v termux-wifi-connectioninfo >/dev/null 2>&1; then
    echo -e "${GREEN}[OK] Termux:API found${NC}"
  else
    echo -e "${YELLOW}[--] Termux:API app not installed (optional)${NC}"
  fi
  if [ -x /system/bin/getprop ]; then
    echo -e "${GREEN}[OK] Android getprop found${NC}"
  else
    echo -e "${RED}[NO] Android getprop not found${NC}"
  fi
  [ -r /proc/net/fib_trie ] && echo -e "${GREEN}[OK] /proc/net/fib_trie readable${NC}" || echo -e "${RED}[NO] /proc/net/fib_trie not readable${NC}"
  [ -r /proc/net/route ] && echo -e "${GREEN}[OK] /proc/net/route readable${NC}" || echo -e "${RED}[NO] /proc/net/route not readable${NC}"
  [ -r /proc/net/arp ] && echo -e "${GREEN}[OK] /proc/net/arp readable${NC}" || echo -e "${RED}[NO] /proc/net/arp not readable${NC}"
  command -v python3 >/dev/null 2>&1 && echo -e "${GREEN}[OK] python3 found${NC}" || echo -e "${YELLOW}[--] python3 not installed (optional)${NC}"
  echo -e "${CYAN}Wi-Fi interface : $(wifi_iface)${NC}"
  echo -e "${CYAN}Wi-Fi IP        : $(wifi_ip)${NC}"
  echo -e "${CYAN}Wi-Fi IP (fib)  : $(fib_ip)${NC}"
  echo -e "${CYAN}Gateway          : $(gateway_ip)${NC}"
  echo -e "${CYAN}Gateway (route)  : $(route_gw)${NC}"
  if [ -s "$BASE/manual.txt" ]; then
    echo -e "${CYAN}Manual gateway   : $(cat "$BASE/manual.txt")${NC}"
  else
    echo -e "${CYAN}Manual gateway   : (not set)${NC}"
  fi
  echo -e "${YELLOW}If Wi-Fi IP is empty above, use option 8 MANUAL SETUP.${NC}"
}

manual_setup() {
  echo -e "${CYAN}=== MANUAL SETUP ===${NC}"
  echo -e "Find your router IP on the phone itself:"
  echo -e "Settings > Wi-Fi > tap your network > Gateway"
  echo -e "Example: 192.168.1.1  (or 192.168.0.1)"
  echo ""
  if [ -s "$BASE/manual.txt" ]; then
    echo -e "${YELLOW}Current manual gateway: $(cat "$BASE/manual.txt")${NC}"
  fi
  read -p "Type router/gateway IP (empty = clear): " mgw
  if [ -z "$mgw" ]; then
    rm -f "$BASE/manual.txt"
    echo -e "${GREEN}[+] Manual setting cleared. Auto-detect is back on.${NC}"
    return
  fi
  if ! echo "$mgw" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo -e "${RED}[!] That does not look like an IP. Try again.${NC}"
    return
  fi
  echo "$mgw" > "$BASE/manual.txt"
  echo -e "${GREEN}[+] Saved. SCAN will now use the $mgw network.${NC}"
}

while true; do
  banner
  echo -e "  ${GREEN}[ 1 ]${NC} ➤ SCAN WIFI      ${CYAN}Find all devices on your Wi-Fi${NC}"
  echo -e "  ${GREEN}[ 2 ]${NC} ➤ SHOW DEVICES   ${CYAN}List scanned devices${NC}"
  echo -e "  ${GREEN}[ 3 ]${NC} ➤ BLOCK DEVICE   ${CYAN}Block a device from your Wi-Fi${NC}"
  echo -e "  ${GREEN}[ 4 ]${NC} ➤ UNBLOCK DEVICE ${CYAN}Remove a device from block list${NC}"
  echo -e "  ${GREEN}[ 5 ]${NC} ➤ WATCH MODE     ${CYAN}Alert when a new device joins${NC}"
  echo -e "  ${GREEN}[ 6 ]${NC} ➤ MY WIFI INFO   ${CYAN}SSID, IP, MAC, Router${NC}"
  echo -e "  ${GREEN}[ 7 ]${NC} ➤ CHECK SETUP    ${CYAN}Diagnose why Wi-Fi is not found${NC}"
  echo -e "  ${GREEN}[ 8 ]${NC} ➤ MANUAL SETUP   ${CYAN}Type router IP yourself (always works)${NC}"
  echo -e "  ${RED}[ 0 ]${NC} ➤ EXIT"
  echo ""
  echo -e "${RED}────────────────────────────────────────${NC}"
  echo ""
  read -p "Select an option: " opt
  case "$opt" in
    1) banner; scan_network; pause ;;
    2) banner; list_devices; pause ;;
    3) banner; block_device; pause ;;
    4) banner; unblock_device; pause ;;
    5) banner; watch_mode; pause ;;
    6) banner; my_wifi_info; pause ;;
    7) banner; check_setup; pause ;;
    8) banner; manual_setup; pause ;;
    0) echo -e "${GREEN}Goodbye. RED TEAM BANGLADESH SECURITY OPERATION.${NC}"; exit 0 ;;
    *) echo -e "${RED}[!] Wrong option.${NC}"; sleep 1 ;;
  esac
done
