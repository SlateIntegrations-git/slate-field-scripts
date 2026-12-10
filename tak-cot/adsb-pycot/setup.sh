#!/bin/bash

# --- CONFIGURATION ---
APP_NAME="adsb-cot"
INSTALL_DIR="/opt/adsb-cot"
SCRIPT_SOURCE="adsb_cot.py"
SERVICE_FILE="/etc/systemd/system/${APP_NAME}.service"

# Colors for output
GREEN='\033[0;32m'

echo -e "${GREEN}--- Starting ADS-B Installer ---"

# 1. CHECK ROOT
if [ "$EUID" -ne 0 ]; then 
  echo "Please run as root (sudo ./setup.sh)"
  exit
fi

# 2. INSTALL SYSTEM DEPENDENCIES
echo -e "${GREEN}[+] Installing System Packages...${NC}"
# Detect OS (Debian/Ubuntu vs RHEL/Rocky)
if [ -f /etc/debian_version ]; then
    apt-get update && apt-get install -y python3-venv python3-pip
elif [ -f /etc/redhat-release ]; then
    dnf install -y python3 pip
fi

# 3. CREATE DIRECTORY STRUCTURE
echo -e "${GREEN}[+] Creating Directory: ${INSTALL_DIR}${NC}"
mkdir -p "${INSTALL_DIR}/certs"

# 4. SETUP PYTHON VIRTUAL ENVIRONMENT
if [ ! -d "${INSTALL_DIR}/venv" ]; then
    echo -e "${GREEN}[+] Creating Python Virtual Environment...${NC}"
    python3 -m venv "${INSTALL_DIR}/venv"
fi

# 5. INSTALL PYTHON REQUIREMENTS
echo -e "${GREEN}[+] Installing Python Dependencies...${NC}"
"${INSTALL_DIR}/venv/bin/pip" install --upgrade pip
if [ -f "requirements.txt" ]; then
    "${INSTALL_DIR}/venv/bin/pip" install -r requirements.txt
else
    "${INSTALL_DIR}/venv/bin/pip" install requests
fi


# 7. GENERATE SYSTEMD SERVICE
echo -e "${GREEN}[+] Creating Systemd Service...${NC}"
cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=ADS-B to TAK Bridge
After=network.target

[Service]
User=root
Group=root
WorkingDirectory=${INSTALL_DIR}
# Point to the VENV python, not the system python
ExecStart=${INSTALL_DIR}/venv/bin/python ${INSTALL_DIR}/main.py
Environment=PYTHONUNBUFFERED=1
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# 8. ENABLE AND START
echo -e "${GREEN}[+] Enabling and Service...${NC}"
systemctl daemon-reload
systemctl enable "$APP_NAME"

echo -e "${GREEN}--- Installation Complete! ---${NC}"
echo "To start ADSB Server: sudo systemctl start $APP_NAME"
echo "Check status with: systemctl status $APP_NAME"
echo "View logs with: journalctl -u $APP_NAME -f"
