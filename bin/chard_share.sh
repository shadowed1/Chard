#!/bin/bash
chard_bridge_daemon stop 2>/dev/null
sudo pkill -x chard_bridge_daemon 2>/dev/null
sudo systemctl stop chard_bridge_daemon.service chard-bridge-daemon.service 2>/dev/null
sudo wget -O /bin/chard_bridge_daemon https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.sh
sudo wget -O /etc/systemd/system/chard_bridge_daemon.service https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_bridge_daemon.service
sudo chmod +x /bin/chard_bridge_daemon
sudo systemctl daemon-reload
sudo systemctl --no-pager --no-ask-password enable --now chard_bridge_daemon.service >/dev/null 2>&1
chard_bridge_daemon startup
