#!/bin/bash
# SELinux MLS policy setup script
# Switches SELinux policy from targeted to MLS on CentOS/RHEL

set -e

echo "[*] Installing SELinux MLS policy packages..."
dnf install -y selinux-policy-mls policycoreutils-python-utils

echo "[*] Current SELinux status:"
sestatus

echo "[*] Switching policy from targeted to MLS..."
sed -i 's/^SELINUXTYPE=.*/SELINUXTYPE=mls/' /etc/selinux/config

echo "[*] Creating autorelabel flag (system will relabel all files on next boot)..."
touch /.autorelabel

echo "[+] MLS policy configured."
echo ""
echo "[!] IMPORTANT: A reboot is required to apply the new policy."
echo "    After reboot, run mls-users.sh to create MLS users."
echo ""
read -p "Reboot now? [y/N]: " answer
if [[ "$answer" =~ ^[Yy]$ ]]; then
    echo "[*] Rebooting..."
    reboot
else
    echo "[*] Please reboot manually when ready: 'sudo reboot'"
fi
