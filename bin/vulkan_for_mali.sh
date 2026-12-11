#!/bin/bash
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

REQUIRED_DIR="/home/chronos/user/MyFiles/Downloads"

if [[ -d "$REQUIRED_DIR" ]]; then
    ARCH="$(uname -m)"
    if [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
        sudo pacman -S --needed --noconfirm git 2>/dev/null
        sudo pacman -S --needed --noconfirm base-devel 2>/dev/null
        sudo pacman -S --needed --noconfirm cmake 2>/dev/null
        sudo pacman -S --needed --noconfirm ninja 2>/dev/null
        sudo pacman -S --needed --noconfirm meson 2>/dev/null
        sudo pacman -S --needed --noconfirm python 2>/dev/null
        sudo pacman -S --needed --noconfirm patchelf 2>/dev/null
        sudo pacman -S --needed --noconfirm pkgconf 2>/dev/null
        sudo pacman -S --needed --noconfirm curl 2>/dev/null
        sudo pacman -S --needed --noconfirm wayland 2>/dev/null
        sudo pacman -S --needed --noconfirm wayland-protocols 2>/dev/null
        sudo pacman -S --needed --noconfirm libdrm 2>/dev/null
        sudo pacman -S --needed --noconfirm libxcb 2>/dev/null
        sudo pacman -S --needed --noconfirm libx11 2>/dev/null
        sudo pacman -S --needed --noconfirm libxrandr 2>/dev/null
        sudo pacman -S --needed --noconfirm xcb-util 2>/dev/null
        sudo pacman -S --needed --noconfirm xcb-util-keysyms 2>/dev/null
        sudo pacman -S --needed --noconfirm vulkan-icd-loader 2>/dev/null
        sudo pacman -S --needed --noconfirm vulkan-tools 2>/dev/null
        sudo pacman -S --needed --noconfirm shaderc 2>/dev/null
        sudo pacman -S --needed --noconfirm spirv-tools 2>/dev/null
        sudo pacman -S --needed --noconfirm glslang 2>/dev/null
        sudo pacman -S --needed --noconfirm mesa 2>/dev/null
        sudo pacman -S --needed --noconfirm mesa-utils 2>/dev/null
        sudo pacman -S --needed --noconfirm xorg-xwayland 2>/dev/null
        sudo pacman -S --needed --noconfirm xorg-xdpyinfo 2>/dev/null
        sudo pacman -S --needed --noconfirm xorg-xwininfo 2>/dev/null
        sudo pacman -S --needed --noconfirm xorg-xwd 2>/dev/null
        sudo pacman -S --needed --noconfirm xxhash 2>/dev/null
        yay -S --needed --noconfirm assimp 2>/dev/null
        cd
        rm -rf mali-native 2>/dev/null
        git clone --branch main https://github.com/krousseau19/mali-native.git ~/mali-native &&
        cd ~/mali-native
        tools/install.sh vk
        sh vkmark/build-vkmark.sh
        tools/run-tests.sh
        tools/install.sh all
        tools/check-installed.sh
        cd
        rm -rf mali-native 2>/dev/null
        /bin/chard_sommelier_patch
    else
        echo
        echo "${BLUE}Not an ARM64 Chromebook ($ARCH), skipping ChromeOS ARM64 vulkan setup. ${RESET}"
    fi
fi
