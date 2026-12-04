#!/bin/bash
# Downgrades flatpak and bwrap to avoid problems for now and adds autocomplete
RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'
sudo pacman -Rdd --noconfirm bubblewrap 2>/dev/null
sudo pacman -Rdd --noconfirm flatpak 2>/dev/null
grep -q '^IgnorePkg.*bubblewrap' /etc/pacman.conf || sudo sed -i 's/^#IgnorePkg   =$/IgnorePkg   = bubblewrap flatpak/' /etc/pacman.conf
sudo rm -rf /usr/share/bash-completion/completions/bwrap /usr/bin/bwrap /usr/share/zsh/site-functions/_bwrap 2>/dev/null

##################################################################################################

cd ~/
sudo rm -rf /usr/local/bubblepatch
rm -rf bubblepatch 2>/dev/null
git clone https://github.com/shadowed1/bubblepatch.git
cd bubblepatch
sudo mkdir -p /usr/local/bubblepatch

meson setup \
  -Dprefix=/usr/local/bubblepatch \
  -Drequire_userns=false \
  -Dselinux=disabled \
  -Dtests=false \
  -Dbash_completion=disabled \
  -Dzsh_completion=disabled \
  -Dman=disabled \
  build

ninja -C build
sudo ninja -C build install
cd ~/
sudo rm -rf bubblepatch

##################################################################################################
sudo rm -rf /usr/local/bubblewrap-0.11.1
sudo mkdir -p  /usr/local/bubblewrap-0.11.1
sudo mkdir -p /usr/local/bwrap-0.11
sudo chown -R 1000:1000 /usr/local/bubblewrap-0.11.1
sudo wget -c -P /usr/local https://github.com/containers/bubblewrap/releases/download/v0.11.1/bubblewrap-0.11.1.tar.xz
sudo tar -xf /usr/local/bubblewrap-0.11.1.tar.xz -C /usr/local
cd /usr/local/bubblewrap-0.11.1
meson setup build -Dprefix=/usr/local/bwrap-0.11

meson setup build \
  -Dprefix=/usr/local/bwrap-0.11 \
  -Drequire_userns=false \
  -Dselinux=disabled \
  -Dtests=false \
  -Dbash_completion=disabled \
  -Dzsh_completion=disabled \
  -Dman=disabled
  
ninja -C build
sudo ninja -C build install
cd
sudo rm -rf /usr/local/bubblewrap-* 2>/dev/null

##################################################################################################

mkdir -p ~/pkgbuilds/bubblewrap-local && cd ~/pkgbuilds/bubblewrap-local
cat > PKGBUILD <<'EOF'
pkgname=bubblewrap
pkgver=0.11.1
pkgrel=1
pkgdesc="Unprivileged sandboxing tool (local build, no suid)"
arch=('x86_64' 'aarch64')
url="https://github.com/containers/bubblewrap"
license=('LGPL')
depends=('glibc' 'libcap')
makedepends=('meson' 'ninja')
provides=('bubblewrap' 'bubblewrap-suid')
conflicts=('bubblewrap-suid')
source=("https://github.com/containers/bubblewrap/releases/download/v${pkgver}/bubblewrap-${pkgver}.tar.xz")
sha256sums=('SKIP')

build() {
  cd "bubblewrap-${pkgver}"
  meson setup build \
    -Dprefix=/usr \
    -Drequire_userns=false \
    -Dselinux=disabled \
    -Dtests=false \
    -Dbash_completion=disabled \
    -Dzsh_completion=disabled \
    -Dman=disabled
  ninja -C build
}

package() {
  cd "bubblewrap-${pkgver}"
  DESTDIR="$pkgdir" ninja -C build install
}
EOF

makepkg -si --noconfirm 2>/dev/null

##################################################################################################

sudo mkdir -p /usr/local/flatpak-1.16.3
sudo rm -rf /usr/local/flatpak-* 2>/dev/null
sudo wget -c -P /usr/local https://github.com/flatpak/flatpak/releases/download/1.16.3/flatpak-1.16.3.tar.xz
sudo tar -xf /usr/local/flatpak-1.16.3.tar.xz -C /usr/local
sudo chown -R 1000:1000 /usr/local/flatpak-1.16.3
cd /usr/local/flatpak-1.16.3
      
sed -i '69d' /usr/local/flatpak-1.16.3/common/flatpak-exports.c

sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_flatpak_patch.py" -o "/usr/local/flatpak-1.16.3/chard_flatpak_patch.py" 2>/dev/null
sudo chmod +x /usr/local/flatpak-1.16.3/chard_flatpak_patch.py 2>/dev/null
python3 /usr/local/flatpak-1.16.3/chard_flatpak_patch.py /usr/local/flatpak-1.16.3/ 2>/dev/null


meson setup builddir \
  --prefix=/usr/local/flatpak-1.16.3 \
  --libdir=/usr/lib \
  -Dsystem_bubblewrap=/usr/local/bubblepatch/bin/bwrap \
  -Dsystem_dbus_proxy=/usr/bin/xdg-dbus-proxy \
  -Dsystem_helper=disabled \
  -Dsandboxed_triggers=false \
  -Dselinux_module=disabled \
  -Dmalcontent=disabled \
  -Dgir=disabled \
  -Dgtkdoc=disabled \
  -Ddocbook_docs=disabled \
  -Dman=disabled \
  -Dtests=false \
  -Dinstalled_tests=false \
  -Dauto_sideloading=false \
  -Dgdm_env_file=false \
  -Dsystemd=disabled \
  -Ddconf=disabled \
  -Dxauth=disabled \
  -Dwayland_security_context=disabled \
  -Dinternal_checks=false
  
ninja -C builddir -j$(nproc)
sudo ninja -C builddir install
cd
#sudo rm -rf /usr/local/flatpak-* 2>/dev/null

##################################################################################################


#sudo rm -rf /usr/local/flatpak-* 2>/dev/null
sudo mkdir -p /usr/local/flatpak-1.16.3
sudo chown -R 1000:1000 /usr/local/flatpak-1.16.3
sudo wget -c -P /usr/local https://github.com/flatpak/flatpak/releases/download/1.16.3/flatpak-1.16.3.tar.xz
sudo tar -xf /usr/local/flatpak-1.16.3.tar.xz -C /usr/local
cd /usr/local/flatpak-1.16.3

sed -i '69d' /usr/local/flatpak-1.16.3/common/flatpak-exports.c

sudo curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/chard_flatpak_patch.py" -o "/usr/local/flatpak-1.16.3/chard_flatpak_patch.py" 2>/dev/null
sudo chmod +x /usr/local/flatpak-1.16.3/chard_flatpak_patch.py 2>/dev/null
python3 /usr/local/flatpak-1.16.3/chard_flatpak_patch.py /usr/local/flatpak-1.16.3/ 2>/dev/null
    
meson setup builddir \
  --prefix=/usr/ \
  --libdir=/usr/lib \
  -Dsystem_bubblewrap=/usr/local/bubblepatch/bin/bwrap \
  -Dsystem_dbus_proxy=/usr/bin/xdg-dbus-proxy \
  -Dsystem_helper=disabled \
  -Dsandboxed_triggers=false \
  -Dselinux_module=disabled \
  -Dmalcontent=disabled \
  -Dgir=disabled \
  -Dgtkdoc=disabled \
  -Ddocbook_docs=disabled \
  -Dman=disabled \
  -Dtests=false \
  -Dinstalled_tests=false \
  -Dauto_sideloading=false \
  -Dgdm_env_file=false \
  -Dsystemd=disabled \
  -Ddconf=disabled \
  -Dxauth=disabled \
  -Dwayland_security_context=disabled \
  -Dinternal_checks=false
  
ninja -C builddir -j$(nproc)
sudo ninja -C builddir install
cd
#sudo rm -rf /usr/local/flatpak-* 2>/dev/null

##################################################################################################

/usr/local/flatpak-1.16.3/bin/flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
/usr/bin/flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo chown -R 1000:1000 ~/.local/share/flatpak 2>/dev/null
sudo chown -R 1000:1000 /usr/local/flatpak-1.16.3/var/lib/flatpak/exports/share 2>/dev/null

####################################################################

sudo mkdir -p /usr/share/bash-completion/completions

cat > /tmp/chard_flatpak_completion <<'EOF'
[ -z "${BASH_VERSION:-}" ] && return 0

__chard_flatpak_bin() {
    if [[ -n "${CHARD_FLATPAK_BIN:-}" && -x "${CHARD_FLATPAK_BIN}" ]]; then
        return 0
    fi
    for _cand in /usr/local/flatpak-1.16.3/bin/flatpak /usr/local/flatpak/bin/flatpak /usr/local/bin/flatpak /usr/bin/flatpak; do
        if [[ -x "$_cand" ]]; then
            CHARD_FLATPAK_BIN="$_cand"
            return 0
        fi
    done
    return 1
}

__chard_flatpak() {
    local IFS=$'\n'
    local cur bin item opt res
    COMPREPLY=()
    __chard_flatpak_bin || return 0
    bin="$CHARD_FLATPAK_BIN"
    declare -F _init_completion >/dev/null 2>&1 && _init_completion -n ':' >/dev/null 2>&1
    cur="${COMP_WORDS[COMP_CWORD]}"
    res=($("$bin" complete "$COMP_LINE" "$COMP_POINT" "$cur" 2>/dev/null))
    for item in "${res[@]}"; do
        case "$item" in
            __FLATPAK_FILE) opt=(-f) ;;
            __FLATPAK_BUNDLE_FILE) opt=(-f -X '!*.flatpak') ;;
            __FLATPAK_BUNDLE_OR_REF_FILE) opt=(-f -X '!*.flatpak@(|ref)') ;;
            __FLATPAK_DIR) opt=(-d) ;;
            *) opt=() ;;
        esac
        if ((${#opt[@]})); then
            COMPREPLY+=($(compgen "${opt[@]}" -- "${cur}"))
        else
            COMPREPLY+=("$item")
        fi
    done
}

complete -o nospace -F __chard_flatpak flatpak
complete -o nospace -F __chard_flatpak chard_flatpak
complete -o nospace -F __chard_flatpak flatpak_ns
complete -o nospace -F __chard_flatpak chard_flatpak_ns
EOF

sudo cp -a /tmp/chard_flatpak_completion /usr/share/bash-completion/completions/chard_flatpak
sudo cp -a /tmp/chard_flatpak_completion /usr/share/bash-completion/completions/flatpak
sudo chmod 644 /usr/share/bash-completion/completions/chard_flatpak /usr/share/bash-completion/completions/flatpak
sudo rm -f /tmp/chard_flatpak_completion

MARK="CHARD_FLATPAK_COMPLETION"
RC="/home/chronos/.bashrc"
HOOK='[ -r /usr/share/bash-completion/completions/chard_flatpak ] && source /usr/share/bash-completion/completions/chard_flatpak'

grep -q "$MARK" "$RC" 2>/dev/null && sed -i "/# <<< $MARK >>>/,/# <<< END $MARK >>>/d" "$RC"

if grep -q "^alias flatpak='/bin/chard_flatpak'$" "$RC" 2>/dev/null; then
    awk -v mark="$MARK" -v hook="$HOOK" '
        { print }
        /^alias flatpak=\x27\/bin\/chard_flatpak\x27$/ {
            print ""
            print "# <<< " mark " >>>"
            print hook
            print "# <<< END " mark " >>>"
        }' "$RC" > "$RC.tmp" && mv "$RC.tmp" "$RC"
else
    {
        echo ""
        echo "# <<< $MARK >>>"
        echo "$HOOK"
        echo "# <<< END $MARK >>>"
    } >> "$RC"
fi

sudo sed -i 's|^xhost +SI:localuser:\$CHARD_USER.*$|xhost +SI:localuser:$CHARD_USER >/dev/null 2>\&1|' /bin/chard_flatpak 2>/dev/null
grep -q '^  complete$' /bin/chard_flatpak || sudo sed -i 's|^NO_USER_CMDS=($|NO_USER_CMDS=(\n  complete|' /bin/chard_flatpak

/usr/local/flatpak-1.16.3/bin/flatpak complete "flatpak list --app " 19 "" >/dev/null 2>&1
