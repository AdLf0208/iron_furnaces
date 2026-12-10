#!/usr/bin/env bash
# Focused probe for the settings GUI (diagnostic, not an evidence leg).
set -uo pipefail
CTL=${CTL:?}
GAME=${GAME:?}
RES=${RES:?}
SOCK=${SOCK:-/home/adlf/.cache/horizon-e2e/scratch/ironfurnaces-probe.sock}
SCRATCH=$(mktemp -d /home/adlf/.cache/horizon-e2e/scratch/ironfurnaces-probe.XXXXXX)
export HORIZON_HOME=$SCRATCH/game HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data XDG_CONFIG_HOME=$SCRATCH/config HORIZON_NO_AUDIO=1
mkdir -p "$XDG_CONFIG_HOME"
ctl() { "$CTL" --socket "$SOCK" "$@"; }
cleanup() { local s=$?; ctl quit >/dev/null 2>&1 || true; rm -rf "$SCRATCH"; echo "EXIT:$s"; }
trap cleanup EXIT
rm -f "$SOCK"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world IronFurnacesProbe --seed 1 \
    --creative --offscreen --wait --resources "$RES" >/dev/null
ctl wait-ready 120 >/dev/null
ctl wait 40 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 0.5 100 -3.5"
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run fill -2 99 -6 8 99 -2 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -2 100 -6 8 102 -2 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 0 100 -5 ironfurnaces:iron_furnace"
ctl command "item replace entity @s hotbar.0 with minecraft:air"
ctl wait 10 >/dev/null
echo "block:           $(ctl block 0 100 -5 | jq -c '{block,state}')"
echo "before interact: $(ctl screen | jq -c '{screen,container,menu}')"
echo "interact reply:  $(ctl interact 0 100 -5 2>&1 | jq -c . 2>/dev/null || true)"
ctl wait 12 >/dev/null
echo "after interact:  $(ctl screen | jq -c '{screen,container,menu}')"
echo "ui:              $(ctl ui | jq -c '{screen,gui_size,widgets:[.widgets[]|{id,kind,bounds}][0:6]}')"
echo "menu:            $(ctl menu 2>/dev/null | jq -c '{menu,kind,slots:[.slots[]?|select(.slot>=300)]}' || true)"
echo "events:          $(ctl events | jq -c '[.[] | select(.kind? == "screen")] | .[-4:]' || true)"
echo "held:            $(ctl state | jq -c '.held')"
