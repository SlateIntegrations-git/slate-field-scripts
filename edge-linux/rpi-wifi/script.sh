cat <<'EOF' > install-wifi-tools.sh
#!/usr/bin/env bash
set -e

echo "[+] Updating system..."
sudo apt update

echo "[+] Installing useful Wi-Fi/security packages..."
sudo apt install -y \
  git curl wget tar unzip build-essential pkg-config \
  python3 python3-pip python3-setuptools \
  libpcap-dev aircrack-ng hcxtools hcxkeys \
  hashcat macchanger bully reaver pixiewps \
  iw wireless-tools rfkill usbutils net-tools pciutils \
  tcpdump tshark

echo "[+] Installing Wifite..."
if apt-cache show wifite >/dev/null 2>&1; then
  sudo apt install -y wifite
else
  cd /opt
  sudo rm -rf wifite2
  sudo git clone https://github.com/kimocoder/wifite2.git
  cd wifite2
  sudo python3 setup.py install
fi

echo "[+] Installing AngryOxide v0.9.2 ARM64..."
cd /tmp
rm -f angryoxide.tar.gz
rm -rf angryoxide-install
mkdir -p angryoxide-install
cd angryoxide-install

wget -O angryoxide.tar.gz \
  https://github.com/Ragnt/AngryOxide/releases/download/v0.9.2/angryoxide-linux-aarch64-gnu.tar.gz

tar -xzf angryoxide.tar.gz

if [ -f install.sh ]; then
  chmod +x install.sh
  sudo ./install.sh
elif [ -f angryoxide ]; then
  chmod +x angryoxide
  sudo mv angryoxide /usr/local/bin/angryoxide
else
  BIN="$(find . -type f -perm -111 | head -n 1)"
  if [ -z "$BIN" ]; then
    echo "[!] Could not find AngryOxide binary after extraction."
    exit 1
  fi
  sudo cp "$BIN" /usr/local/bin/angryoxide
  sudo chmod +x /usr/local/bin/angryoxide
fi

echo "[+] Verifying installs..."
echo
uname -m
echo

echo "[+] Wifite:"
wifite --help | head -n 5 || true

echo
echo "[+] AngryOxide:"
angryoxide --version || angryoxide -V || true

echo
echo "[+] Wi-Fi adapter check:"
lsusb
iw dev || true

echo
echo "[+] Done."
echo "Use only on networks you own or have explicit permission to test."
EOF

chmod +x install-wifi-tools.sh
./install-wifi-tools.sh
