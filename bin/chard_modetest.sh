#!/bin/bash
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

MAX_FPS=$(sudo modetest -c | awk '
    /connected/ { connected=($3=="connected") }
    /^[[:space:]]*#/ && connected {
        if ($3+0 > max) max=$3+0
    }
    END { printf "%d", max + 0.5 }
    ')

    echo "${BLUE}Detected maximum refresh rate: ${BOLD}${MAX_FPS}Hz${RESET}"

    sudo tee "/bin/chard_Xwayland" >/dev/null <<EOF
#!/bin/sh
exec /usr/bin/Xwayland -fakescreenfps ${MAX_FPS} "\$@"
EOF

    sudo chmod +x "/bin/chard_Xwayland"
