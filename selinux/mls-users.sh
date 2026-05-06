#!/bin/bash
# SELinux MLS user creation script
# Creates two users with different MLS sensitivity levels (s0 and s1)
# Run this after rebooting with MLS policy active

set -e

USER_LOW="user_low"
USER_HIGH="user_high"
PASS="password123"

echo "[*] Current SELinux policy:"
sestatus | grep "Loaded policy"

echo ""
echo "[*] Creating Linux users..."
useradd -m "$USER_LOW"  2>/dev/null || echo "[!] User $USER_LOW already exists"
useradd -m "$USER_HIGH" 2>/dev/null || echo "[!] User $USER_HIGH already exists"

echo "$PASS" | passwd --stdin "$USER_LOW"[cite: 3]
echo "$PASS" | passwd --stdin "$USER_HIGH"[cite: 3]

echo ""
echo "[*] Mapping users to SELinux staff_u role..."
semanage login -a -s staff_u "$USER_LOW"
semanage login -a -s staff_u "$USER_HIGH"

echo "[*] Assigning MLS sensitivity levels..."
# user_low gets s0 (lowest level)
semanage login -m -r s0 "$USER_LOW"
# user_high gets s0-s1 (can read up to s1)
semanage login -m -r s0-s1 "$USER_HIGH"

echo ""
echo "[+] Users configured:"
semanage login -l | grep -E "$USER_LOW|$USER_HIGH"

echo ""
echo "[*] Creating test files to verify MLS isolation..."

# Create file owned by user_high at level s1
su - "$USER_HIGH" -c "
    echo 'This is a HIGH sensitivity file (s1)' > ~/high_secret.txt
    chcon -l s1 ~/high_secret.txt
    echo '[+] Created high_secret.txt at level s1'
"

# Create file owned by user_low at level s0
su - "$USER_LOW" -c "
    echo 'This is a LOW sensitivity file (s0)' > ~/low_file.txt
    echo '[+] Created low_file.txt at level s0'
"

echo ""
echo "[*] Testing access control..."
echo "--- user_low trying to read high_secret.txt (should be DENIED in enforce mode) ---"
su - "$USER_LOW" -c "cat /home/$USER_HIGH/high_secret.txt" 2>&1 || echo "[+] Access correctly denied by SELinux MLS"

echo ""
echo "[+] Setup complete. Check SELinux audit log with:"
echo "    ausearch -m avc -ts recent"
echo "    journalctl -t setroubleshoot"
