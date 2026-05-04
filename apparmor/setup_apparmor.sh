#!/bin/bash
# AppArmor setup script for Nginx
# Installs AppArmor utilities, generates and enforces a security profile for Nginx

set -e

echo "[*] Installing AppArmor utilities and Nginx..."
apt-get update -q
apt-get install -y apparmor apparmor-utils apparmor-profiles nginx

echo "[*] Enabling and starting AppArmor..."
systemctl enable apparmor
systemctl start apparmor

echo "[*] Checking AppArmor status..."
aa-status

echo "[*] Copying Nginx AppArmor profile..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILE_SRC="$SCRIPT_DIR/nginx-profile"
PROFILE_DST="/etc/apparmor.d/usr.sbin.nginx"

if [ ! -f "$PROFILE_SRC" ]; then
    echo "[-] Profile file not found: $PROFILE_SRC"
    exit 1
fi

cp "$PROFILE_SRC" "$PROFILE_DST"
echo "[+] Profile copied to $PROFILE_DST"

echo "[*] Loading profile in complain mode first..."
aa-complain /usr/sbin/nginx
systemctl restart nginx

echo "[+] Nginx running in complain mode. Monitor logs with:"
echo "    journalctl -f | grep apparmor"
echo ""
echo "[*] To switch to enforce mode run:"
echo "    aa-enforce /usr/sbin/nginx"
echo "    systemctl restart nginx"
echo ""
read -p "Switch to enforce mode now? [y/n]: " answer
if [[ "$answer" =~ ^[Yy]$ ]]; then
    aa-enforce /usr/sbin/nginx
    systemctl restart nginx
    echo "[+] Nginx is now running in enforce mode"
    aa-status | grep nginx
else
    echo "[*] Staying in complain mode. Run 'aa-enforce /usr/sbin/nginx' when ready."
fi
