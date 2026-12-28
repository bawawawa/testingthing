#!/usr/bin/env bash
#
# Builds OrangeFox (fox_12.1) for raspite.
#
#   ./build.sh [work_dir]          default work_dir: ~/fox_raspite
#
# Optional environment:
#   FOX_SIZE=lean|drastic          use drastic only if the image is too big
#   OF_MAINTAINER=name             shown on the About page
#   TREE_REF=<commit|branch>       raspite TWRP tree revision
#
set -eo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="${1:-$HOME/fox_raspite}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
FOX="$WORK/fox_12.1"

TREE_URL="https://github.com/R0rt1z2/twrp_device_amazon_mt8169-common"
# The commit this port was written against. Set TREE_REF=twrp-12.1 for the latest.
TREE_REF="${TREE_REF:-f944347d6ccf7bd3e72bcf8f9d396b87fa330d7a}"
SYNC_URL="https://gitlab.com/OrangeFox/sync.git"

for c in git repo python3 rsync curl patch; do
    command -v "$c" >/dev/null || { echo "Missing tool: $c"; exit 1; }
done

if [ ! -f "$FOX/.raspite_sync_ok" ]; then
    echo "== Syncing OrangeFox sources (this is the long part)"
    # The sync script patches the sources, so it can't be re-run over a partial copy.
    rm -rf "$FOX" "$WORK/sync"
    git clone --depth=1 "$SYNC_URL" "$WORK/sync"
    (cd "$WORK/sync" && bash ./orangefox_sync.sh --branch 12.1 --path "$FOX")
    for f in build/envsetup.sh bootable/recovery/orangefox.mk vendor/recovery/OrangeFox_A12.sh; do
        [ -e "$FOX/$f" ] || { echo "Sync is incomplete: $f is missing"; exit 1; }
    done
    touch "$FOX/.raspite_sync_ok"
fi

echo "== Adding the raspite device tree"
TREE="$FOX/device/amazon/mt8169-common"
rm -rf "$TREE"
git clone -q "$TREE_URL" "$TREE"
git -C "$TREE" checkout -q "$TREE_REF"
cp "$HERE/vendorsetup.sh" "$TREE/raspite/vendorsetup.sh"

echo "== Building"
export FOX_BUILD_DEVICE=raspite
export FOX_SIZE="${FOX_SIZE:-lean}"
cd "$FOX"
set +e          # AOSP's shell functions don't survive "set -e"
# shellcheck disable=SC1091
source build/envsetup.sh
[ "$FOX_VANILLA_BUILD" = "1" ] || { echo "raspite/vendorsetup.sh was not loaded"; exit 1; }
lunch twrp_raspite-eng || exit 1
mka adbd recoveryimage || exit 1
set -e

echo "== Checking the image"
OUT_IMG="$FOX/out/target/product/raspite/recovery.img"
python3 -I "$HERE/check_image.py" "$OUT_IMG" "$TREE/raspite/prebuilts/Image.gz"

mkdir -p "$WORK/output"
rm -f "$WORK/output"/*
cp "$OUT_IMG" "$WORK/output/OrangeFox-raspite-recovery.img"
cp "$FOX/out/target/product/raspite"/OrangeFox*.zip "$WORK/output/" 2>/dev/null || true
(cd "$WORK/output" && sha256sum -- * > SHA256SUMS.txt)
echo "== Done: $WORK/output"
ls -l "$WORK/output"
