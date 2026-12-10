#!/usr/bin/env bash
# Gate probe (diagnostic, not an evidence leg): does `ctl screen` at this pin
# expose the open menu's data slots? Prints the RAW reply, unfiltered, so the
# presence or absence of a `data` array is decided by the artefact, not a jq
# projection that could hide it. 0.2.7 "settings saved-state readout" depends on
# this; if it is absent the slice is blocked(no-ctl-data-slot-readout).
set -uo pipefail
CTL=${CTL:?}
GAME=${GAME:?}
RES=${RES:?}
SOCK=${SOCK:-/home/adlf/.cache/horizon-e2e/scratch/ironfurnaces-probe-screen.sock}
SCRATCH=$(mktemp -d /home/adlf/.cache/horizon-e2e/scratch/ironfurnaces-probe-screen.XXXXXX)
export HORIZON_HOME=$SCRATCH/game HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data XDG_CONFIG_HOME=$SCRATCH/config HORIZON_NO_AUDIO=1
mkdir -p "$XDG_CONFIG_HOME"
ctl() { "$CTL" --socket "$SOCK" "$@"; }
cleanup() { local s=$?; ctl quit >/dev/null 2>&1 || true; rm -rf "$SCRATCH"; echo "EXIT:$s"; }
trap cleanup EXIT
rm -f "$SOCK"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world IronFurnacesProbeScreen --seed 1 \
    --creative --offscreen --wait --resources "$RES" >/dev/null
ctl wait-ready 120 >/dev/null
ctl wait 40 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 0.5 100 -3.5"
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run fill -2 99 -6 8 99 -2 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -2 100 -6 8 102 -2 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 0 100 -5 ironfurnaces:iron_furnace"
ctl command "item replace entity @s hotbar.0 with minecraft:air"
ctl tp 0.5 100 -2.5 >/dev/null
ctl wait 6 >/dev/null
echo "block:        $(ctl block 0 100 -5 | jq -c '{block,state}')"
reply=$(ctl interact 0 100 -5 2>&1)
echo "interact:     $(jq -c '{ok,screen}' <<<"$reply" 2>/dev/null || echo "$reply")"
ctl wait 8 >/dev/null
echo "screen raw:   $(ctl screen)"
echo "screen.data:  $(ctl screen | jq -c 'if has("data") then .data else "ABSENT" end')"
echo "screen.keys:  $(ctl screen | jq -c 'keys')"
echo "menu raw:     $(ctl menu 2>/dev/null)"
echo "menu.data:    $(ctl menu 2>/dev/null | jq -c 'if has("data") then .data else "ABSENT" end')"
echo "ui raw:       $(ctl ui | jq -c '{screen,gui_size,widgets:[.widgets[]?|{id,kind}][0:8]}')"
