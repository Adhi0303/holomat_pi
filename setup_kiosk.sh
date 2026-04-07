#!/bin/bash
# HoloMat Kiosk Setup Script
# Installs minimal graphics, Chromium, and configures the Pi as an autonomous kiosk.

echo "================================================="
echo " HoloMat Kiosk Configuration Tool"
echo "================================================="

# Step 1: Install minimal graphics + Chromium
echo ""
echo "[1/4] Installing graphical environment and Chromium..."
sudo apt-get update -q
sudo apt-get install -y --no-install-recommends \
    xserver-xorg \
    x11-xserver-utils \
    xinit \
    openbox \
    chromium-browser \
    unclutter
echo "Done."

# Step 2: Configure Openbox to launch Chromium in kiosk mode
echo ""
echo "[2/4] Configuring kiosk display settings..."
mkdir -p /home/pi/.config/openbox
cat > /home/pi/.config/openbox/autostart << 'KIOSK'
# Disable screen blanking and power saving
xset s off
xset s noblank
xset -dpms

# Hide the mouse cursor after 0.5 seconds of inactivity
unclutter -idle 0.5 -root &

# Launch Chromium in fullscreen kiosk mode pointing at HoloMat UI
chromium-browser \
  --noerrdialogs \
  --disable-infobars \
  --disable-translate \
  --no-first-run \
  --kiosk \
  http://localhost:5173 &
KIOSK

# Auto-start X when pi user logs into terminal
if ! grep -q "startx" /home/pi/.bash_profile 2>/dev/null; then
    echo '[[ -z $DISPLAY && $XDG_VTNR -eq 1 ]] && startx -- -nocursor' >> /home/pi/.bash_profile
fi

# Set Pi to auto-login to CLI on boot (this triggers .bash_profile -> startx -> kiosk)
sudo raspi-config nonint do_boot_behaviour B2
echo "Done."

# Step 3: Create a systemd service so backend+frontend start on boot in background
echo ""
echo "[3/4] Installing HoloMat as a background system service..."
sudo tee /etc/systemd/system/holomat.service > /dev/null << 'SERVICE'
[Unit]
Description=HoloMat Brain (FastAPI Backend + React Frontend)
After=network.target

[Service]
Type=simple
User=pi
WorkingDirectory=/home/pi/holomat_pi
ExecStart=/bin/bash /home/pi/holomat_pi/start.sh
Restart=on-failure
RestartSec=5
Environment="PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SERVICE

sudo systemctl daemon-reload
sudo systemctl enable holomat.service
echo "Done."

# Step 4: Finish
echo ""
echo "[4/4] Finalizing setup..."
echo ""
echo "================================================="
echo " SUCCESS! HoloMat Kiosk is fully configured."
echo ""
echo " On every boot, the Pi will:"
echo "   1. Auto-start the backend + frontend silently"
echo "   2. Open Chromium in fullscreen on the projector"
echo "   3. Display the HoloMat UI automatically"
echo "================================================="
echo ""
echo "Rebooting in 10 seconds to apply changes..."
echo "Press Ctrl+C now if you want to reboot manually later."
sleep 10
sudo reboot