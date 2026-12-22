#!/usr/bin/env bash
# Both-packages leg: the silver parent-material recipes in a real table.
#
# The ironfurnaces-only game (tools/e2e.sh) skips eleven carried recipes whose
# material tags have no member. This leg runs in a game built with BOTH native
# packages (ironfurnaces + Modern Industrialization 0.2.29 at pin 7ec3f5b,
# built read-only from its port tree beside this one): MI provides
# c:ingots/silver -> modern_industrialization:silver_ingot, and this leg crafts
# the five silver recipes with exact outputs/consumed inputs, a
# lone-gold-ingot differential, and a lone-stick control.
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
SOCK=${SOCK:-/tmp/opencode/ironfurnaces-silver.sock}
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

echo "== launch (both-packages game: ironfurnaces + Modern Industrialization) =="
cd "$SCRATCH"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world SilverMaterialsE2E --seed 20261105 \
    --creative --offscreen --wait --resources "$RES" >/dev/null \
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
for item in modern_industrialization:silver_ingot ironfurnaces:silver_furnace ironfurnaces:upgrade_silver2 ironfurnaces:upgrade_silver ironfurnaces:upgrade_gold2 ironfurnaces:copper_furnace; do
    ctl give "$item" 1 >/dev/null
    ctl wait 4
    n=$(ctl inventory | jq -r --arg i "$item" '.counts[$i] // 0')
    echo "  give $item -> count $n"
    [ "$n" -ge 1 ] || fail "item did not register: $item"
done
ctl command "clear @s" >/dev/null; ctl wait 4

echo "== craft the silver recipes in a real table =="
ctl command "execute in minecraft:the_end run setblock 24 64 0 minecraft:crafting_table" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 23.5 64 2.5" >/dev/null
ctl wait 6
if [ "$SELFTEST" = parent-materials ] || [ "${PARENT_SELFTEST:-0}" = 1 ]; then
    export PARENT_SELFTEST=1
fi
python3 "$PORT/tools/craft_silver_check.py" "$SOCK" "$CTL" 24 64 0 \
    || fail "a parent-material recipe did not craft with its declared output and consumed inputs"
echo "PASS: silver_furnace, upgrade_silver2, silver_furnace2, upgrade_silver and upgrade_gold2 crafted in a real table in the both-packages game (exact outputs, ingredients consumed to zero), one gold ingot gave no silver output and one stick matched nothing, MI silver ingot giveable"
