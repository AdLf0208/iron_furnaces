#!/usr/bin/env bash
# Combined-load leg: the allthemodium parent-material recipes in a real table.
#
# The ironfurnaces-only game (tools/e2e.sh) skips eleven carried recipes whose
# material tags have no member. One surface exists on disk: the allthemodium
# port's content package provides c:ingots/allthemodium and
# c:storage_blocks/allthemodium, which ironfurnaces' own optional tag files
# include. This leg launches the 0.2.9 launcher-built game with that package
# added read-only via --dev-mod and crafts allthemodium_furnace and
# upgrade_allthemodium with exact outputs/consumed inputs. No silver,
# vibranium or unobtainium member exists in any port, so those nine recipes
# stay skipped/blocked; the silver give refusal is asserted in the leg.
#
# Usage: GAME=... CTL=... tools/e2e-parent-materials.sh
#        PARENT_SELFTEST=1 ... must FAIL (proves it can fail)
set -uo pipefail
export LC_ALL=C
CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
GAME=${GAME:?set GAME to the launcher-built horizon-client}
CTL=${CTL:?set CTL to the matching horizon-ctl}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/ironfurnaces-parent.sock}
PARENT_HMOD=${PARENT_HMOD:-$CLONE/ports/allthemodium/allthemodium.hmod}
SELFTEST=${SELFTEST:-0}
SCRATCH=$(mktemp -d /tmp/opencode/ironfurnaces-parent-home.XXXXXX)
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
[ -f "$PARENT_HMOD" ] || fail "parent package missing: $PARENT_HMOD"

echo "== launch (0.2.9 game + allthemodium parent content, read-only) =="
cd "$SCRATCH"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world ParentMaterialsE2E --seed 20261105 \
    --creative --offscreen --wait --resources "$RES" --dev-mod "$PARENT_HMOD" >/dev/null \
    || fail "the combined game did not launch"
ctl wait-ready 120
ctl wait 40

echo "== arena (stone floor in The End) =="
ctl command "execute in minecraft:the_end run tp @s 0.5 64 -4.5" >/dev/null
ctl command "execute in minecraft:the_end run fill -8 63 -12 24 63 4 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -8 64 -12 24 74 4 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
ctl wait 20

echo "== parent items + ironfurnaces outputs register =="
for item in allthemodium:allthemodium_ingot allthemodium:allthemodium_block ironfurnaces:upgrade_allthemodium ironfurnaces:allthemodium_furnace; do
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
python3 "$PORT/tools/craft_parent_check.py" "$SOCK" "$CTL" 24 64 0 \
    || fail "a parent-material recipe did not craft with its declared output and consumed inputs"
echo "PASS: allthemodium_furnace and upgrade_allthemodium crafted in a real table with the parent package loaded (exact outputs, ingredients consumed to zero), one allthemodium ingot gave no upgrade/furnace output and one stick matched nothing, silver ingot refused"
