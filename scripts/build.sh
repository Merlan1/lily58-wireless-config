#!/usr/bin/env bash
# Läuft im Docker-Container (zmkfirmware/zmk-build-arm). Wird von build.ps1 aufgerufen.
# Argumente: Ziele (left, right, reset). Umgebungsvariablen: ZMK_PRISTINE=1, ZMK_UPDATE=1
set -euo pipefail
cd /workspace

PRISTINE=()
[ "${ZMK_PRISTINE:-0}" = "1" ] && PRISTINE=(-p always)

if [ ! -d .west ]; then
    echo ">> west init"
    west init -l config
fi

if [ ! -d zmk ] || [ "${ZMK_UPDATE:-0}" = "1" ]; then
    echo ">> west update (beim ersten Mal dauert das einige Minuten)"
    west update --fetch-opt=--filter=tree:0
fi

west zephyr-export > /dev/null

build() {
    local name=$1 shield=$2
    shift 2
    echo ">> Baue $name ($shield)"
    west build "${PRISTINE[@]}" -s zmk/app -d "build/$name" -b nice_nano_v2 "$@" -- \
        -DSHIELD="$shield" -DZMK_CONFIG=/workspace/config
    cp "build/$name/zephyr/zmk.uf2" "firmware/$name.uf2"
    echo ">> firmware/$name.uf2"
}

# Muss zu build.yaml passen
for target in "$@"; do
    case "$target" in
        left)  build lily58_left  "lily58_left nice_view_adapter nice_epaper" -S studio-rpc-usb-uart ;;
        right) build lily58_right "lily58_right nice_view_adapter nice_epaper" ;;
        reset) build settings_reset "settings_reset" ;;
        *) echo "Unbekanntes Ziel: $target" >&2; exit 1 ;;
    esac
done
