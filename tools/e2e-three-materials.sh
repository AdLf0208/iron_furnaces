#!/usr/bin/env bash
# Three-package leg: allthemodium parent-material recipes + silver regression.
#
# The game is built with BOTH native packages (ironfurnaces + Modern
# Industrialization, folder-of-them native-build) and launched with the
# allthemodium port's content package added read-only via --dev-mod
# (ports/allthemodium/allthemodium.hmod, never edited). This leg crafts
# allthemodium_furnace + upgrade_allthemodium (tools/craft_parent_check.py,
# EXPECT_SILVER_PRESENT=1) and then regression-crafts the five silver
# recipes (tools/craft_silver_check.py) in the same launch.
#
# THREE_NO_PARENT=1 skips the --dev-mod (the red form: the allthemodium
# gives must be refused). SELFTEST=parent-materials inverts the parent
# leg's first expected output via PARENT_SELFTEST=1 (must FAIL).
#
# Usage: GAME=... CTL=... tools/e2e-three-materials.sh
set -uo pipefail
export LC_ALL=C
CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
GAME=${GAME:?set GAME to the both-packages horizon-client}
CTL=${CTL:?set CTL to the matching horizon-ctl}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/ironfurnaces-three.sock}
ALLTHEMODIUM_HMOD=${ALLTHEMODIUM_HMOD:-$CLONE/ports/allthemodium/allthemodium.hmod}
SELFTEST=${SELFTEST:-0}
SCRATCH=$(mktemp -d /tmp/opencode/ironfurnaces-three-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data XDG_CONFIG_HOME=$SCRATCH/config HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"
ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" 2>/dev/null || true
    echo "EXIT:$status"
}
trap cleanup EXIT
[ -f "$ALLTHEMODIUM_HMOD" ] || fail "allthemodium package missing: $ALLTHEMODIUM_HMOD"

echo "== launch (both-packages game + allthemodium content, read-only) =="
cd "$SCRATCH"
if [ "${THREE_NO_PARENT:-0}" = "1" ]; then
    echo "  THREE_NO_PARENT=1: launching without the allthemodium content package (red form)"
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world ThreeMaterialsE2E --seed 20261105 \
        --creative --offscreen --wait --resources "$RES" >/dev/null \
        || fail "the both-packages game did not launch"
else
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world ThreeMaterialsE2E --seed 20261105 \
        --creative --offscreen --wait --resources "$RES" --dev-mod "$ALLTHEMODIUM_HMOD" >/dev/null \
        || fail "the three-package game did not launch"
fi
ctl wait-ready 120
ctl wait 40

echo "== arena (stone floor in The End) =="
ctl command "execute in minecraft:the_end run tp @s 0.5 64 -4.5" >/dev/null
ctl command "execute in minecraft:the_end run fill -8 63 -12 24 63 4 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -8 64 -12 24 74 4 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl wait 20

echo "== allthemodium + MI silver + ironfurnaces outputs register =="
for item in allthemodium:allthemodium_ingot allthemodium:allthemodium_block modern_industrialization:silver_ingot ironfurnaces:allthemodium_furnace ironfurnaces:upgrade_allthemodium ironfurnaces:silver_furnace; do
    ctl give "$item" 1 >/dev/null
    ctl wait 4
    n=$(ctl inventory | jq -r --arg i "$item" '.counts[$i] // 0')
    echo "  give $item -> count $n"
    [ "$n" -ge 1 ] || fail "item did not register: $item"
done
ctl command "clear @s" >/dev/null; ctl wait 4

echo "== craft the allthemodium recipes in a real table =="
ctl command "execute in minecraft:the_end run setblock 24 64 0 minecraft:crafting_table" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 23.5 64 2.5" >/dev/null
ctl wait 6
if [ "$SELFTEST" = parent-materials ] || [ "${PARENT_SELFTEST:-0}" = 1 ]; then
    export PARENT_SELFTEST=1
fi
export EXPECT_SILVER_PRESENT=1
python3 "$PORT/tools/craft_parent_check.py" "$SOCK" "$CTL" 24 64 0 \
    || fail "an allthemodium parent-material recipe did not craft with its declared output and consumed inputs"

echo "== silver regression: the five silver recipes in the same game =="
python3 "$PORT/tools/craft_silver_check.py" "$SOCK" "$CTL" 24 64 0 \
    || fail "a silver recipe did not craft in the three-package game"
echo "PASS: allthemodium_furnace and upgrade_allthemodium crafted in a real table in the three-package game (exact outputs, ingredients consumed to zero; lone allthemodium ingot no upgrade/furnace output, lone stick empty), and the five silver recipes re-crafted as regression"
