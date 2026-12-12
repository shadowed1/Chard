#!/bin/bash
sudo wget -O /bin/chard_bridge_daemon https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.sh
sudo wget -O /etc/systemd/system/chard_bridge_daemon.service https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.service
sudo chmod +x /bin/chard_bridge_daemon
sudo chmod +x /etc/systemd/system/chard_bridge_daemon.service
sudo systemctl daemon-reload
sudo systemctl enable --now chard_bridge_daemon.service
sudo chmod +x /bin/chard_bridge_daemon
chard_bridge_daemon startup
chard_bridge_daemon &  
