cd
sudo pacman -S --needed --noconfirm vulkan-headers vulkan-icd-loader 2>/dev/null
sudo emerge dev-util/vulkan-headers media-libs/vulkan-loader 2>/dev/null
sudo rm -rf ~/vulkan-wsi-layer 2>/dev/null
git clone https://github.com/ginkage/vulkan-wsi-layer.git ~/vulkan-wsi-layer
sleep 1
git -C ~/vulkan-wsi-layer checkout --detach 38302ee4ff0d69f06e6e606a49cfbaa4aa46ec9c
sleep 1
git clone https://chromium.googlesource.com/chromiumos/platform/minigbm ~/vulkan-wsi-layer/minigbm
sleep 1
git -C ~/vulkan-wsi-layer/minigbm checkout --detach 0c4f081b12d6e92d66dabc0b0f8da11206778848
sleep 1
curl -fsSL "https://raw.githubusercontent.com/shadowed1/Chard/main/bin/wsialloc_gbm.c" -o "$HOME/wsialloc_gbm.c"
cd ~/vulkan-wsi-layer

sed -i 's/-Werror//g' CMakeLists.txt minigbm/common.mk &&
mkdir -p out/minigbm out/wsi &&
CPPFLAGS='-DDRV_MEDIATEK -DDRV_PANFROST -DMTK_MT8186' DRV_MEDIATEK=1 make -C minigbm OUT="$PWD/out/minigbm/" PKG_CONFIG=pkg-config -j2 &&
cc -std=c11 -O2 -fPIC -fvisibility=hidden -Wall -Wextra -Wshadow -Wconversion -Wstrict-prototypes $(pkg-config --cflags libdrm) -Iminigbm -Iutil/wsialloc -shared -Wl,-z,defs -Wl,-soname,libwsialloc_gbm.so ~/wsialloc_gbm.c -o out/wsi/libwsialloc_gbm.so -ldl -pthread &&
cmake -S . -B out/wsi -DCMAKE_BUILD_TYPE=Release -DBUILD_WSI_WAYLAND=ON -DBUILD_WSI_HEADLESS=OFF -DBUILD_WSI_X11=OFF -DENABLE_WAYLAND_FIFO_PRESENTATION_THREAD=OFF -DEXTERNAL_WSIALLOC_LIBRARY="$PWD/out/wsi/libwsialloc_gbm.so" &&
cmake --build out/wsi --parallel 2 &&
sudo install -Dm755 out/minigbm/libminigbm.so.1.0.0 /opt/libmali/libminigbm-wsi.so.1.0.0 &&
sudo install -Dm755 out/wsi/libwsialloc_gbm.so /usr/lib/libwsialloc_gbm.so &&
sudo cmake --install out/wsi --prefix /usr &&
env -u VK_ICD_FILENAMES VK_DRIVER_FILES=/usr/share/vulkan/icd.d/mali_icd.json vkcube --wsi wayland
cd
sudo rm wsialloc_gbm.c 2>/dev/null
sudo rm -rf vulkan-wsi-layer 2>/dev/null
