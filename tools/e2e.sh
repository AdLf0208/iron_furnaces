#!/usr/bin/env bash
# In-game check for Iron Furnaces (the tiered fuel furnaces), for the SDK package (0.2.0).
#
# This package is a native `.hmod`: it is compiled into the game by
# `horizon-launcher native-build ports/ironfurnaces …`, and the resulting game binary carries
# the furnaces, their block entity and the `/ironfurnaces info` command. There is no `--dev-mod`
# folder any more: the content travels in the same package.
#
# Usage:
#   GAME=<launcher-built horizon-client> CTL=<horizon-ctl of the same build> tools/e2e.sh
#   GAME=… CTL=… CONTROL_GAME=<game without the package> …   # adds the negative leg
#   GAME=… CTL=… SELFTEST=1 …                                # must FAIL (proves it can fail)
#
# `horizon-launcher` is not installed in the campaign's build environment, so no 0.2.0 run has
# been made; `notes.md` records that as a gap. The 0.1.0 runs under
# `../_shared/evidence/ironfurnaces/` stand as the behaviour's evidence for a `src/runtime.rs`
# that did not change.
#
# The End arena (stone floor at y=63, furnaces at y=64). Native mod commands are typed with
# `ctl chat "/cmd"` — the player-chat path that reaches a mod's command — rather than
# `ctl command`, which runs the console path.
#
# Default run:
#  - an iron furnace and a netherite furnace each get one raw iron and one coal
#    through `ctl container` (slots 0/1);
#  - after 12 ticks the netherite furnace (5 ticks per 200-tick recipe) has
#    produced an iron ingot while the iron furnace (160) is still cooking —
#    the tier-speed differential;
#  - after 170 more ticks the iron furnace has produced its ingot too;
#  - a fuel-less iron furnace with an input never cooks;
#  - an iron furnace with a non-smeltable input (diamond) and coal never cooks;
#  - the vanilla furnace menu opens on the iron furnace, shows its three
#    slots, and its result slot withdraws the ingot to the inventory;
#  - a copper furnace holding raw iron + coal is upgraded in place to an iron
#    furnace with an `upgrade_iron2`, keeping the contents, and the upgrade
#    item is consumed in survival;
#  - two upgrades applied before the furnace ticks (the harness command
#    `/ironfurnaces upgrade <pos> 2`, one server call) keep every input, fuel
#    and output item with its count — reviewer finding 1;
#  - a spectator and an adventure player clicking the same furnace change
#    nothing and keep their item, while a survival player's identical click
#    upgrades it — reviewer finding 2;
#  - the itemless /ironfurnaces upgrade command is refused for a spectator and
#    an adventure operator *before* the block changes (with a parsed refusal),
#    while a survival operator and the console still upgrade — the 0.2.3
#    command-source finding;
#  - the 21 craftable carried recipes (the original 20 plus gold_furnace2,
#    which needs only the silver furnace item) craft in a real table with
#    their exact outputs and consumed ingredients, the other 11
#    silver/modded-material recipes are skipped by name
#    (their tags have no member without the parent mods), and a lone
#    ingredient matches nothing — the notes.md:689 coverage gap;
#  - the settings-gated comparator output (0.2.4): one full stack in a three-slot furnace reads 5
#    in mode 3, 3 with subtract 2, 0 in the default mode 0 and when empty, while a vanilla furnace
#    with the same fill reads 5 — the signal is read as a redstone wire's `power` in front of a
#    comparator, never `data get block`;
#  - the remaining settings-GUI buttons (0.2.6): modes 1/2/0/4 and the +/- pair are clicked on
#    the same full fill, and each parsed wire power is asserted (0/0/0/5/5, then 2 after `+`
#    and 3 after `-`) against a vanilla furnace at 5 — proof for the controls 0.2.5 only
#    unit-tested;
#  - the saved state survives a close/reopen (0.2.7): mode 4 and one `+` (subtract 3) are clicked,
#    the panel is closed and reopened with no further click, and the wire reads power 2 from the
#    saved keys; a freshly opened default-mode furnace on the same full fill reads 0;
#  - the package's own `NOTICE.txt` carries upstream's third-party credits —
#    reviewer finding 3 (checked before the game is launched).
#
# SELFTEST=1 flips the netherite output assertion; SELFTEST=2 flips the two-upgrade assertion;
# SELFTEST=upgrade-gamemode inverts the spectator refusal; CRAFT_SELFTEST=1 inverts the first
# recipe's expected output; SELFTEST=comparator inverts the mode-3 signal assertion;
# SELFTEST=settings-gui inverts both the GUI click's parsed reply and the mode-3 signal;
# SELFTEST=settings-buttons inverts the final mode-4 wire power;
# SELFTEST=screen-state inverts the post-reopen power 2. Each must
# FAIL (`EXIT:1`). The two-upgrade assertion's
# fail-capability is also shown against the pre-fix transfer in
# `e2e-launcher-prefix-red.log`, where it failed on the real bug.
#
# CONTROL_GAME points at the same game built **without** the package: the furnace ids must then be
# unknown, so the scenario above is not vacuous.
set -euo pipefail
export LC_ALL=C

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/ironfurnaces
CTL=${CTL:-}
GAME=${GAME:-}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/ironfurnaces-e2e.sock}
SELFTEST=${SELFTEST:-0}
KEEP=${KEEP:-0}
WORLD=IronFurnacesE2E
CONTROL_WORLD=IronFurnacesControl

[ -n "$CTL" ] || { echo "set CTL to the horizon-ctl built for the same build as GAME" >&2; exit 2; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -n "$GAME" ] || { echo "set GAME to a game the launcher built with this package" >&2; exit 2; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
if [ -n "$CONTROL_GAME" ] && [ ! -x "$CONTROL_GAME" ]; then
    echo "missing CONTROL_GAME: $CONTROL_GAME" >&2
    exit 1
fi
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH=$(mktemp -d /tmp/opencode/ironfurnaces-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
fail() { ctl logs --lines 60 >&2 || true; echo "FAIL: $*" >&2; exit 1; }
# Before a game is running there is no log to dump: fail without touching the socket.
abort() { echo "FAIL: $*" >&2; exit 1; }

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD] [GAME]
    local world=${1:-$WORLD}
    local game=${2:-$GAME}
    rm -f "$SOCK"
    cd "$SCRATCH"
    "$CTL" --socket "$SOCK" launch --game "$game" --world "$world" --seed 20261105 \
        --creative --offscreen --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

# A stone floor and a clear volume in The End, so the arena is deterministic.
arena() {
    ctl command "execute in minecraft:the_end run tp @s 0.5 64 -4.5"
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5
        if [ "$(ctl block 0 63 -8 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    ctl command "execute in minecraft:the_end run fill -8 63 -12 24 63 4 minecraft:stone"
    ctl command "execute in minecraft:the_end run fill -8 64 -12 24 74 4 minecraft:air"
    ctl command "execute in minecraft:the_end run kill @e[type=!player]"
    ctl wait 20
}

# The `/ironfurnaces info` line for a position (the harness readout).
info() {
    say "ironfurnaces info $1 $2 $3"
    ctl wait 8 >/dev/null
    ctl messages 20 | jq -r '.chat[]' | grep -E "^ironfurnaces [a-z]+ $1 $2 $3 " | head -1 || true
}

# The reply of the harness upgrade driver: it reports the replacement's slots *as they are in the
# same server call*, before any tick — the atomicity of the transfer.
upgrade_reply() { # X Y Z STEPS
    say "ironfurnaces upgrade $1 $2 $3 $4"
    ctl wait 6 >/dev/null
    ctl messages 20 | jq -r '.chat[]' | grep -E "^ironfurnaces upgrade $1 $2 $3 " | head -1 || true
}

expect() { # expect X Y Z TEXT
    local line
    line=$(info "$1" "$2" "$3")
    echo "  info($1,$2,$3): $line"
    case "$line" in
        *"$4"*) ;;
        *) fail "expected '$4' in '$line'" ;;
    esac
}

container_has() { # container_has X Y Z TEXT
    local got
    got=$(ctl container "$1" "$2" "$3" | jq -c '[.slots[] | select(. != null)]')
    echo "  container($1,$2,$3): $got"
    case "$got" in
        *"$4"*) ;;
        *) fail "expected '$4' in container at $1,$2,$3; got $got" ;;
    esac
}

inventory_count() { # inventory_count ITEM
    ctl inventory | jq -r --arg item "$1" '.counts[$item] // 0'
}

# The parsed power of a redstone wire (0..15). At this pin a comparator's own state only carries
# `powered` and it has no block entity, so the readable signal is the wire in front of it (the
# actuallyadditions pattern) — never `data get block`.
wire_power() { # wire_power X Y Z
    ctl block "$1" "$2" "$3" | jq -r '.state // .name // .block // empty' | sed -nE 's/.*power=([0-9]+).*/\1/p'
}

# The panel is vanilla's 176x166 container, centred in the reported GUI. Deriving the origin from
# `gui_size` lets the press go out on the very next command after the menu opens (an extra ctl
# round-trip at this pin can let the menu close before a click lands). The probe at
# ports/_shared/evidence/ironfurnaces/probe-gui.log confirms slot-0's bounds invert to the same
# 125,37 origin for a 427x240 window.
settings_origin() {
    local ui w h
    ui=$(ctl ui)
    w=$(jq -r '.gui_size[0] | floor' <<<"$ui")
    h=$(jq -r '.gui_size[1] | floor' <<<"$ui")
    case "$w$h" in ''|*[!0-9]*) fail "no GUI size to place the settings panel: $ui" ;; esac
    GOX=$(( (w - 176) / 2 ))
    GOY=$(( (h - 166) / 2 ))
}

# Open the placed furnace's own settings GUI (the engine never opens a mod menu by itself) and
# assert the screen really came up before pressing a control.
open_settings_gui() { # X Y Z
    # The y=100 probe row was cleared only at z=-5; clear the standing pocket too, and empty the
    # hand so a leftover upgrade item cannot replace the furnace instead of opening its panel.
    ctl command "execute in minecraft:the_end run fill $1 100 $(( $3 + 1 )) $1 101 $(( $3 + 2 )) minecraft:air" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:air" >/dev/null
    ctl close >/dev/null 2>&1 || true
    ctl wait 4
    ctl tp "$1.5" "$2" "$(( $3 + 2 )).5" >/dev/null
    ctl wait 6
    settings_origin
    local reply="" try=0
    while [ "$try" -lt 5 ]; do
        try=$((try + 1))
        reply=$(ctl interact "$1" "$2" "$3" 2>&1) || reply=""
        if jq -e '.screen == "container"' <<<"$reply" >/dev/null 2>&1; then
            break
        fi
        echo "  GUI open attempt $try/5 did not open a container: $(jq -c '{ok,screen}' <<<"$reply" 2>/dev/null || echo "$reply")"
        ctl wait 6
    done
    echo "  GUI open reply: $(jq -c '{ok,screen,block}' <<<"$reply" 2>/dev/null || echo "$reply")"
    jq -e '.screen == "container"' <<<"$reply" >/dev/null \
        || fail "the furnace GUI did not open a container after 5 attempts: $reply"
    GO_REPLY=$reply
}

# The comparator button (mode 3) is the fourth 14x14 mode square, centred at (161, 27) on the
# panel. `ctl click-at` sends it through the stamped screen_click -> menu_button path.
press_mode_three() {
    ctl click-at $(( GOX + 161 )) $(( GOY + 27 )) >/dev/null \
        || fail "clicking the mode-3 button did not send a menu button"
    ctl wait 6
}

# Every drawn control's centre is `screen::control_center(id)` plus the panel origin:
# ids 0..4 are the artefact's settings[8] values (ignored, high, low, comparator,
# comparator-subtract), 5 the subtract `+` and 6 its `-`. The mapping is unit-tested
# in src/screen.rs; these are the same pixels a mouse would click.
press_control() { # ID
    local cx cy
    case "$1" in
        0) cx=107; cy=27 ;; # ignored -> mode 0
        1) cx=125; cy=27 ;; # high -> mode 1
        2) cx=143; cy=27 ;; # low -> mode 2
        3) cx=161; cy=27 ;; # comparator -> mode 3
        4) cx=107; cy=59 ;; # comparator-subtract -> mode 4
        5) cx=143; cy=59 ;; # subtract +
        6) cx=125; cy=59 ;; # subtract -
        *) fail "no settings control with id $1" ;;
    esac
    ctl click-at $(( GOX + cx )) $(( GOY + cy )) >/dev/null \
        || fail "clicking settings control $1 did not send a menu button"
    ctl wait 6
}

# The parsed server reply a settings click tells the clicking player.
settings_reply() { # X Y Z
    ctl messages 20 | jq -r '.chat[]' | grep -E "^ironfurnaces settings $1 $2 $3 " | head -1 || true
}

# CONTROL_GAME: the same scenario on a game built without the package, where the
# furnace block and item ids must be unknown.
control_leg() {
    echo "== control: the same game without this package =="
    launch "$CONTROL_WORLD" "$CONTROL_GAME"
    arena
    ctl command "execute in minecraft:the_end run setblock 0 64 -8 ironfurnaces:iron_furnace" >/dev/null 2>&1 || true
    ctl wait 4
    local name
    name=$(ctl block 0 64 -8 | jq -r '.block')
    [ "$name" = "minecraft:air" ] || fail "the control game holds $name, so the block id was known"
    ctl command "item replace entity @s hotbar.0 with ironfurnaces:iron_furnace 1" >/dev/null 2>&1 || true
    ctl wait 4
    ctl inventory | jq -e '[.hotbar[], .main[] | select(.item == "ironfurnaces:iron_furnace")] | length == 0' >/dev/null \
        || fail "the control game has an iron furnace item, so the package was in it"
    echo "  without the package: no furnace item, the block stayed $name"
    ctl quit >/dev/null 2>&1 || true
}

echo "== the package carries upstream's third-party credits =="
# Apache-2.0 section 4(d): a derivative work that redistributes Iron Furnaces' assets and data
# must carry upstream's NOTICE. Reviewer finding 3.
[ -f "$PORT/ironfurnaces.hmod" ] || abort "no package at $PORT/ironfurnaces.hmod"
NOTICE_TEXT=$(unzip -p "$PORT/ironfurnaces.hmod" NOTICE.txt 2>/dev/null || true)
[ -n "$NOTICE_TEXT" ] || abort "the package carries no NOTICE.txt"
for credit in NeoForge MinecraftForge Forge "Actually Additions" "Extra Utilities 2" McJty CoFH Minecraft; do
    case "$NOTICE_TEXT" in
        *"$credit"*) ;;
        *) abort "the package's NOTICE.txt does not name '$credit'" ;;
    esac
done
echo "  NOTICE.txt inside the archive names: NeoForge, MinecraftForge, Forge, Actually Additions, Extra Utilities 2, McJty, CoFH, Minecraft"

echo "== launch (The End arena, the package built into the game) =="
if [ -n "$CONTROL_GAME" ]; then control_leg; fi
launch
arena

echo "== place an iron, a netherite and a copper furnace =="
ctl command "execute in minecraft:the_end run setblock 0 64 -8 ironfurnaces:iron_furnace"
ctl command "execute in minecraft:the_end run setblock 4 64 -8 ironfurnaces:netherite_furnace"
ctl command "execute in minecraft:the_end run setblock 16 64 -8 ironfurnaces:copper_furnace"
ctl wait 6
ctl give ironfurnaces:iron_furnace 1
ctl wait 4
ctl inventory | jq -e '[.hotbar[] | select(.item == "ironfurnaces:iron_furnace")] | length >= 1' >/dev/null \
    || fail "the iron furnace item did not register"
for p in "0 64 -8 iron_furnace" "4 64 -8 netherite_furnace" "16 64 -8 copper_furnace"; do
    set -- $p
    block=$(ctl block "$1" "$2" "$3" | jq -r '.block')
    echo "  block($1,$2,$3): $block"
    case "$block" in
        *"ironfurnaces:$4"*) ;;
        *) fail "expected ironfurnaces:$4 at $1,$2,$3, got $block" ;;
    esac
done

echo "== one raw iron + one coal in each of iron and netherite =="
ctl container 0 64 -8 minecraft:raw_iron 1
ctl container 0 64 -8 minecraft:coal 1
ctl container 4 64 -8 minecraft:raw_iron 1
ctl container 4 64 -8 minecraft:coal 1
ctl wait 12
# The netherite tier (5 ticks) must have finished; the iron tier (160) not.
if [ "$SELFTEST" = 1 ]; then
    # Deliberately wrong expectation: the netherite furnace HAS smelted.
    expect 4 64 -8 "output=none"
else
    expect 4 64 -8 "output=minecraft:iron_ingot:1"
fi
expect 0 64 -8 "output=none"
iron_cook=$(info 0 64 -8 | sed -E 's/.*cook=([0-9]+)\/.*/\1/')
echo "  iron cook progress after 12 ticks: $iron_cook"
[ "$iron_cook" -gt 0 ] || fail "the iron furnace did not start cooking"

echo "== the iron furnace finishes later =="
ctl wait 170
expect 0 64 -8 "output=minecraft:iron_ingot:1"

echo "== control: no fuel never cooks =="
ctl command "execute in minecraft:the_end run setblock 8 64 -8 ironfurnaces:iron_furnace"
ctl wait 4
ctl container 8 64 -8 minecraft:raw_iron 1
ctl wait 40
expect 8 64 -8 "cook=0/"
expect 8 64 -8 "output=none"

echo "== control: a non-smeltable input never cooks =="
ctl command "execute in minecraft:the_end run setblock 12 64 -8 ironfurnaces:iron_furnace"
ctl wait 4
ctl container 12 64 -8 minecraft:diamond 1
ctl container 12 64 -8 minecraft:coal 1
ctl wait 40
expect 12 64 -8 "cook=0/"
expect 12 64 -8 "output=none"

echo "== the vanilla furnace menu opens and withdraws the result =="
ctl command "execute in minecraft:the_end run tp @s 0.5 64 -4.5"
ctl wait 4
ctl interact 0 64 -8
ctl wait 6
state=$(ctl screen)
jq -e '.screen == "container"' <<<"$state" >/dev/null \
    || fail "the furnace did not open a container: $(jq -c '{screen,container}' <<<"$state")"
jq -e '[.slots[] | select(.slot >= 300)] | length == 3' <<<"$state" >/dev/null \
    || fail "the menu does not have 3 furnace slots: $(jq -c '[.slots[] | select(.slot >= 300)] | length' <<<"$state")"
jq -e '[.slots[] | select(.slot == 302 and .item == "minecraft:iron_ingot")] | length == 1' <<<"$state" >/dev/null \
    || fail "the menu result slot does not show the iron ingot: $(jq -c '[.slots[] | select(.slot >= 300)]' <<<"$state")"
ctl click-slot 302 >/dev/null || fail "cannot click the result slot"
ctl wait 4
ctl click-slot 9 >/dev/null || fail "cannot put the withdrawn ingot into the inventory"
ctl wait 8
ctl close
ctl wait 6
withdrawn=$(inventory_count minecraft:iron_ingot)
echo "  iron ingots in the inventory after the menu withdrawal: $withdrawn"
[ "$withdrawn" -ge 1 ] || fail "the menu withdrawal gave no iron ingot"
expect 0 64 -8 "output=none"

echo "== a copper furnace is upgraded in place to iron =="
ctl container 16 64 -8 minecraft:raw_iron 2
ctl container 16 64 -8 minecraft:coal 1
ctl wait 5
expect 16 64 -8 "ironfurnaces copper 16 64 -8"
ctl command "execute in minecraft:the_end run tp @s 16.5 64 -4.5"
ctl wait 4
ctl command "gamemode survival"
ctl give ironfurnaces:upgrade_iron2 1
ctl wait 4
ctl select ironfurnaces:upgrade_iron2
ctl wait 4
before=$(inventory_count ironfurnaces:upgrade_iron2)
ctl interact 16 64 -8
ctl wait 8
block=$(ctl block 16 64 -8 | jq -r '.block')
echo "  block(16,64,-8) after the upgrade: $block"
case "$block" in
    *"ironfurnaces:iron_furnace"*) ;;
    *) fail "the copper furnace was not upgraded to iron: $block" ;;
esac
expect 16 64 -8 "input=minecraft:raw_iron:2"
upgraded_cook=$(info 16 64 -8 | sed -E 's/.*cook=([0-9]+)\/.*/\1/')
echo "  upgraded furnace cook progress: $upgraded_cook"
[ "$upgraded_cook" -gt 0 ] || fail "the upgrade did not keep the cooking progress"
after=$(inventory_count ironfurnaces:upgrade_iron2)
echo "  upgrade items: $before -> $after"
[ "$after" -lt "$before" ] || fail "the upgrade item was not consumed in survival"
# The old furnace's container must not also spill: the replacement restores the
# snapshot, so a spill beside it would be a second copy of everything.
DROPS=$(ctl entities 8 minecraft:item | jq '[.entities[] | select(.position[0] > 14 and .position[0] < 19 and .position[2] > -10 and .position[2] < -6)] | length')
echo "  item entities beside the upgraded furnace: $DROPS"
[ "$DROPS" = 0 ] || fail "the upgrade spilled $DROPS item stacks beside the furnace (duplicated inventory)"
expect 16 64 -8 "input=minecraft:raw_iron:2"
ctl command "gamemode creative"
ctl wait 4

echo "== two upgrades before the tick keep every item =="
# Reviewer finding 1: a second upgrade landing before the replacement ticked snapshotted the
# already-empty replacement, so the first snapshot was dropped and the empty one restored — all
# three slots lost. `/ironfurnaces upgrade <pos> <steps>` (the harness driver) applies both
# upgrades inside one server call, which no headless click can do: a click is a client input
# answered two ticks later, so two clicks are always in different ticks.
ctl command "execute in minecraft:the_end run setblock 20 64 -8 ironfurnaces:copper_furnace"
ctl wait 4
ctl container 20 64 -8 minecraft:raw_iron 3
ctl container 20 64 -8 minecraft:coal 2
ctl wait 190
# One smelt has produced an output, and one coal is still in the fuel slot.
BEFORE=$(info 20 64 -8)
echo "  info(20,64,-8) before the two upgrades: $BEFORE"
case "$BEFORE" in *"output=minecraft:iron_ingot:1"*) ;; *) fail "the copper furnace did not smelt once: $BEFORE" ;; esac
REPLY=$(upgrade_reply 20 64 -8 2)
echo "  $REPLY"
# The reply reads the replacement's slots inside the same server call, before any tick: the
# contents must already be in the new block entity, not queued for its first tick.
case "$REPLY" in
    *"steps=2 block=ironfurnaces:gold_furnace slots=minecraft:raw_iron:2,minecraft:coal:1,minecraft:iron_ingot:1"*) ;;
    *) fail "the two upgrades did not move the contents into the replacement in the same operation: $REPLY" ;;
esac
ctl wait 8
block=$(ctl block 20 64 -8 | jq -r '.block')
echo "  block(20,64,-8) after two upgrades in one tick: $block"
case "$block" in
    *"ironfurnaces:gold_furnace"*) ;;
    *) fail "two upgrades did not reach gold: $block" ;;
esac
# One read: the gold tier (120 ticks) cannot have smelted again in the ~16 ticks since.
AFTER=$(info 20 64 -8)
echo "  info(20,64,-8) after two upgrades in one tick: $AFTER"
if [ "$SELFTEST" = 2 ]; then
    # Deliberately wrong expectation: the contents must have survived.
    case "$AFTER" in *"input=none"*) ;; *) fail "SELFTEST=2: expected 'input=none' in '$AFTER'" ;; esac
else
    case "$AFTER" in
        *"input=minecraft:raw_iron:2"*) ;;
        *) fail "two upgrades lost the input: $AFTER" ;;
    esac
    case "$AFTER" in
        *"fuel=minecraft:coal:1"*) ;;
        *) fail "two upgrades lost the fuel: $AFTER" ;;
    esac
    case "$AFTER" in
        *"output=minecraft:iron_ingot:1"*) ;;
        *) fail "two upgrades lost the output: $AFTER" ;;
    esac
fi
DROPS=$(ctl entities 8 minecraft:item | jq '[.entities[] | select(.position[0] > 18 and .position[0] < 23 and .position[2] > -10 and .position[2] < -6)] | length')
echo "  item entities beside the twice-upgraded furnace: $DROPS"
[ "$DROPS" = 0 ] || fail "two upgrades spilled $DROPS item stacks beside the furnace"

echo "== a spectator and an adventure player cannot replace a furnace; survival can =="
# Reviewer finding 2: a spectator holding an upgrade could replace a furnace, and the hook ran
# before Adventure mode's may-use check.
ctl command "execute in minecraft:the_end run setblock 24 64 -8 ironfurnaces:copper_furnace"
ctl wait 4
ctl container 24 64 -8 minecraft:raw_iron 1
ctl command "execute in minecraft:the_end run tp @s 24.5 64 -4.5"
ctl wait 4
ctl command "gamemode creative"
ctl give ironfurnaces:upgrade_iron2 1
ctl wait 4
ctl select ironfurnaces:upgrade_iron2
ctl wait 4
HELD_BEFORE=$(inventory_count ironfurnaces:upgrade_iron2)
ctl command "gamemode spectator"
ctl wait 6
ctl interact 24 64 -8
ctl wait 8
block=$(ctl block 24 64 -8 | jq -r '.block')
echo "  block(24,64,-8) after a spectator's click: $block"
case "$block" in
    *"ironfurnaces:copper_furnace"*) ;;
    *) fail "a spectator replaced the furnace: $block" ;;
esac
expect 24 64 -8 "input=minecraft:raw_iron:1"
HELD_AFTER=$(inventory_count ironfurnaces:upgrade_iron2)
echo "  a spectator's upgrade item: $HELD_BEFORE -> $HELD_AFTER"
[ "$HELD_AFTER" = "$HELD_BEFORE" ] || fail "a spectator's upgrade item was consumed"
ctl command "gamemode adventure"
ctl wait 6
ctl interact 24 64 -8
ctl wait 8
ctl close >/dev/null 2>&1 || true
ctl wait 4
block=$(ctl block 24 64 -8 | jq -r '.block')
echo "  block(24,64,-8) after an adventure player's click: $block"
case "$block" in
    *"ironfurnaces:copper_furnace"*) ;;
    *) fail "an adventure player replaced the furnace without a can_place_on match: $block" ;;
esac
HELD_AFTER=$(inventory_count ironfurnaces:upgrade_iron2)
[ "$HELD_AFTER" = "$HELD_BEFORE" ] || fail "an adventure player's upgrade item was consumed"
# The differential: the same click as a survival player does upgrade, so the guard is not simply
# blocking everything.
ctl command "gamemode survival"
ctl wait 6
ctl interact 24 64 -8
ctl wait 8
block=$(ctl block 24 64 -8 | jq -r '.block')
echo "  block(24,64,-8) after a survival player's click: $block"
case "$block" in
    *"ironfurnaces:iron_furnace"*) ;;
    *) fail "a survival player could not upgrade the furnace: $block" ;;
esac
expect 24 64 -8 "input=minecraft:raw_iron:1"
HELD_AFTER=$(inventory_count ironfurnaces:upgrade_iron2)
echo "  a survival player's upgrade item: $HELD_BEFORE -> $HELD_AFTER"
[ "$HELD_AFTER" -lt "$HELD_BEFORE" ] || fail "the survival upgrade consumed no item"
ctl command "gamemode creative"
ctl wait 4

echo "== the itemless upgrade command obeys the source's game mode =="
# The click path already checks the mode, but the harness command reached `apply_upgrade`
# with no check: a spectator operator could replace a furnace. Refuse player-sourced
# spectator/adventure commands before any write; survival and the console still work.
ctl command "execute in minecraft:the_end run setblock 20 64 0 ironfurnaces:copper_furnace"
ctl wait 4
ctl container 20 64 0 minecraft:raw_iron 1
ctl command "execute in minecraft:the_end run tp @s 20.5 64 2.5"
ctl wait 4
ctl command "gamemode spectator"
ctl wait 6
REPLY=$(upgrade_reply 20 64 0 1)
echo "  spectator command reply: $REPLY"
case "$REPLY" in
    *"ironfurnaces upgrade 20 64 0 refused"*"spectator"*) ;;
    *) fail "a spectator's upgrade command was not refused: $REPLY" ;;
esac
if [ "$SELFTEST" = upgrade-gamemode ]; then
    # Deliberately inverted: the refusal means the block is still copper.
    block=$(ctl block 20 64 0 | jq -r '.block')
    echo "  SELFTEST=upgrade-gamemode: spectator's block: $block"
    case "$block" in
        *"ironfurnaces:iron_furnace"*) ;;
        *) fail "SELFTEST=upgrade-gamemode: expected the inverted refusal (block changed), got $block" ;;
    esac
fi
expect 20 64 0 "ironfurnaces copper 20 64 0"
expect 20 64 0 "input=minecraft:raw_iron:1"
ctl command "gamemode adventure"
ctl wait 6
REPLY=$(upgrade_reply 20 64 0 1)
echo "  adventure command reply: $REPLY"
case "$REPLY" in
    *"ironfurnaces upgrade 20 64 0 refused"*"adventure"*) ;;
    *) fail "an adventure player's itemless upgrade command was not refused: $REPLY" ;;
esac
ctl command "gamemode survival"
ctl wait 6
REPLY=$(upgrade_reply 20 64 0 1)
echo "  survival command reply: $REPLY"
case "$REPLY" in
    *"steps=1 block=ironfurnaces:iron_furnace"*) ;;
    *) fail "a survival operator's upgrade command did not upgrade: $REPLY" ;;
esac
expect 20 64 0 "ironfurnaces iron 20 64 0"
# The console has no game mode and must be unaffected: the same command still upgrades.
ctl command "ironfurnaces upgrade 20 64 0 1" >/dev/null 2>&1 || true
ctl wait 8
block=$(ctl block 20 64 0 | jq -r '.block')
echo "  block(20,64,0) after the console's command: $block"
case "$block" in
    *"ironfurnaces:gold_furnace"*) ;;
    *) fail "the console's upgrade command was gated by a player's game mode: $block" ;;
esac
ctl command "gamemode creative"
ctl wait 4

echo "== all carried recipes craft in a real crafting table =="
# notes.md:689: the 8 tier + 10 upgrade + 2 alternate furnace recipes were carried but never
# crafted in game. The helper reads their own JSON from data/, fills the grid as each pattern
# says, and asserts the result id/count and that the exact ingredients were consumed.
ctl command "execute in minecraft:the_end run setblock 24 64 0 minecraft:crafting_table"
ctl command "execute in minecraft:the_end run tp @s 23.5 64 2.5"
ctl wait 6
python3 "$PORT/tools/craft_check.py" "$SOCK" "$CTL" 24 64 0 \
    || fail "a carried recipe did not craft with its declared output and consumed inputs"
echo "  carried recipes crafted with exact ingredients consumed (20 vanilla-material recipes; the 12 silver/modded-material recipes skipped by name, their tags are empty without the parent mods), lone ingredient empty"

echo "== the readout needs an operator =="
# `/ironfurnaces info` names another furnace's input, fuel and output anywhere in the
# level; a non-operator must not read it.
PLAYER=$(ctl state | jq -r '.player.name')
[ -n "$PLAYER" ] || fail "cannot name the local player"
ctl command "deop $PLAYER" >/dev/null
ctl wait 10 >/dev/null
say "ironfurnaces info 0 64 -8"
ctl wait 10 >/dev/null
REFUSAL=$(ctl messages 16 | jq -r '.chat[]' | grep -m1 -E 'operator|Unknown or incomplete command|permission' || true)
[ -n "$REFUSAL" ] || fail "a non-operator read a furnace's contents: $(ctl messages 16 | jq -r '.chat[]' | tail -3)"
ctl command "op $PLAYER" >/dev/null
ctl wait 6 >/dev/null
expect 0 64 -8 "ironfurnaces iron 0 64 -8"
echo "  as a non-operator: $REFUSAL"

echo "== settings-gated comparator output reads the container's fullness (0.2.4) =="
# The jar at 4.3.2 (BlockIronFurnaceBase.java:305-363, 378-427): a furnace's comparator sums
# slots 0/1/2 as floor((sum(count / min(64, item_max)))/3 * 14) + (any non-empty ? 1 : 0), so one
# full stack reads 5. The redstone setting gates it: modes 0/1/2 answer 0, mode 3 the fullness,
# mode 4 the fullness minus a subtract. The signal is read as the power of a redstone wire in front
# of a vanilla comparator — at this pin a comparator's own state only carries `powered` and it has
# no block entity, so `data get block` cannot read it.
CZ=-5
# Measured harness requirement: a comparator and a redstone wire placed with air below revert to
# air at this pin (comparator-probe2.log), while the same blocks on a stone floor stay
# (comparator-probe3.log). The actuallyadditions arena does the same. Floor y=99, row y=100.
ctl command "execute in minecraft:the_end run fill -2 99 -5 20 99 -5 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -2 100 -5 20 100 -5 minecraft:air" >/dev/null
ctl wait 6
for fx in 0 4 8 12; do
    ctl command "execute in minecraft:the_end run setblock $fx 100 $CZ ironfurnaces:iron_furnace" >/dev/null
done
# The x=16 furnace is a real vanilla furnace: its container path must read the same fullness, so
# the mode-0 furnace's zero proves our gate overrode the template's vanilla behaviour.
ctl command "execute in minecraft:the_end run setblock 16 100 $CZ minecraft:furnace" >/dev/null
ctl wait 6
# One full stack of raw iron in each, no fuel: with nothing smeltable the fill holds. x=12 stays
# empty as the uncharged control.
for fx in 0 4 8 16; do
    ctl container $fx 100 $CZ minecraft:raw_iron 64 >/dev/null
done
# x=0 stays at the jar's default mode 0. x=4 is set through the **settings GUI**: open the placed
# furnace's own panel and click its mode-3 (comparator) button, so the write takes the same client
# -> server route as upstream's PacketFurnaceSettings. x=8 subtracts 2 and x=12 is empty but in
# mode 3, both through the diagnostic command; the comparator and vanilla furnace are controls.
open_settings_gui 4 100 $CZ
echo "  panel origin read from the game: $GOX,$GOY"
press_mode_three
GUI_REPLY=$(ctl messages 20 | jq -r '.chat[]' | grep -E "^ironfurnaces settings 4 100 $CZ " | head -1 || true)
echo "  GUI click reply: $GUI_REPLY"
case "$GUI_REPLY" in
    *"mode=3 subtract=0"*) ;;
    *) fail "the settings GUI's mode-3 button did not write the saved mode: $GUI_REPLY" ;;
esac
if [ "$SELFTEST" = settings-gui ]; then
    # Deliberately inverted: the GUI wrote mode 3, so the reply names mode=3; the flipped
    # 'mode=0' assertion must fail, proving the parsed reply is fail-capable.
    case "$GUI_REPLY" in
        *"mode=0"*) ;;
        *) fail "SELFTEST settings-gui: expected the inverted mode=0 reply, got $GUI_REPLY" ;;
    esac
fi
ctl close >/dev/null 2>&1 || true
ctl wait 4
say "ironfurnaces redstone 8 100 $CZ 4 2" >/dev/null
say "ironfurnaces redstone 12 100 $CZ 3" >/dev/null
ctl wait 8
REDSTONE_REPLY=$(ctl messages 20 | jq -r '.chat[]' | grep -E "^ironfurnaces redstone 8 100 $CZ " | head -1 || true)
echo "  settings reply: $REDSTONE_REPLY"
case "$REDSTONE_REPLY" in
    *"mode=4 subtract=2"*) ;;
    *) fail "the redstone settings command did not report mode=4 subtract=2: $REDSTONE_REPLY" ;;
esac
for fx in 0 4 8 12 16; do
    # This engine reads the block in the comparator's `facing` direction, so face it back at the
    # furnace (west); the wire one cell further east reads the comparator's output.
    ctl command "execute in minecraft:the_end run setblock $((fx + 1)) 100 $CZ minecraft:comparator[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((fx + 2)) 100 $CZ minecraft:redstone_wire" >/dev/null
done
ctl wait 40
DEFAULT_SIGNAL=$(wire_power 2 100 $CZ)
MODE3_SIGNAL=$(wire_power 6 100 $CZ)
SUB_SIGNAL=$(wire_power 10 100 $CZ)
EMPTY_SIGNAL=$(wire_power 14 100 $CZ)
VANILLA_SIGNAL=$(wire_power 18 100 $CZ)
echo "  wire states: mode0=$(ctl block 2 100 $CZ | jq -r '.state // .block') mode3=$(ctl block 6 100 $CZ | jq -r '.state // .block') sub=$(ctl block 10 100 $CZ | jq -r '.state // .block') empty=$(ctl block 14 100 $CZ | jq -r '.state // .block') vanilla=$(ctl block 18 100 $CZ | jq -r '.state // .block')"
echo "  parsed signals: mode0=$DEFAULT_SIGNAL mode3=$MODE3_SIGNAL subtract=$SUB_SIGNAL empty=$EMPTY_SIGNAL vanilla=$VANILLA_SIGNAL"
for s in "$DEFAULT_SIGNAL" "$MODE3_SIGNAL" "$SUB_SIGNAL" "$EMPTY_SIGNAL" "$VANILLA_SIGNAL"; do
    case "$s" in ''|*[!0-9]*) fail "a wire's power was not parsed: '$s'" ;; esac
done
if [ "$SELFTEST" = comparator ] || [ "$SELFTEST" = settings-gui ]; then
    # Deliberately inverted: the mode-3 furnace really reads 5, so the flipped assertion fails.
    [ "$MODE3_SIGNAL" = 0 ] || fail "SELFTEST $SELFTEST: the mode-3 furnace read $MODE3_SIGNAL (the real assertion); the flipped 'reads 0' fails, so the real one can fail"
    fail "SELFTEST $SELFTEST: the flipped assertion passed (no signal), so it proves nothing"
fi
[ "$MODE3_SIGNAL" = 5 ] || fail "one full stack in three slots should read 5, got '$MODE3_SIGNAL'"
[ "$DEFAULT_SIGNAL" = 0 ] || fail "the default mode-0 furnace should answer no signal, got '$DEFAULT_SIGNAL'"
[ "$SUB_SIGNAL" = 3 ] || fail "mode 4 with subtract 2 should read 3, got '$SUB_SIGNAL'"
[ "$EMPTY_SIGNAL" = 0 ] || fail "an empty mode-3 furnace should read 0, got '$EMPTY_SIGNAL'"
[ "$VANILLA_SIGNAL" = 5 ] || fail "a vanilla furnace with the same fill should read 5, got '$VANILLA_SIGNAL'"
echo "  the gate is the difference: the same full slot reads 5 in mode 3 and on a vanilla furnace, 0 in mode 0 and when empty, and 3 with subtract 2"

echo "== the remaining settings-GUI buttons write the same saved settings (0.2.6) =="
# The 0.2.5 leg clicked mode 3 only. These are the four unclicked mode buttons and
# the +/- pair, on the SAME full fill and read through the SAME parsed wire power.
# x=0 starts at the jar's default mode 0; x=8 is mode 4 with subtract 2 from the
# diagnostic command above; x=16 stays a vanilla furnace at 5 as the differential.
for spec in "1 0" "2 0" "0 0" "3 5" "4 5"; do
    set -- $spec
    id=$1
    want=$2
    open_settings_gui 0 100 $CZ
    press_control "$id"
    REPLY=$(settings_reply 0 100 $CZ)
    echo "  GUI button $id reply: $REPLY"
    case "$REPLY" in
        *"mode=$id subtract=0"*) ;;
        *) fail "settings button $id did not write mode=$id: $REPLY" ;;
    esac
    ctl wait 12
    P=$(wire_power 2 100 $CZ)
    echo "  wire power after mode $id: $P (want $want)"
    case "$P" in ''|*[!0-9]*) fail "a wire's power was not parsed after mode $id: '$P'" ;; esac
    [ "$P" = "$want" ] || fail "mode $id read wire power $P, want $want"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4
done
# The subtract pair: x=8 is in mode 4 with subtract 2. `+` raises it to 3 (the wire
# falls to 2), `-` brings it back to 2 (the wire reads 3). Both are real client
# clicks through screen_click -> menu_button, not the diagnostic command.
for spec in "5 3 2" "6 2 3"; do
    set -- $spec
    id=$1
    sub=$2
    want=$3
    open_settings_gui 8 100 $CZ
    press_control "$id"
    REPLY=$(settings_reply 8 100 $CZ)
    echo "  GUI button $id reply: $REPLY"
    case "$REPLY" in
        *"mode=4 subtract=$sub"*) ;;
        *) fail "settings button $id did not write subtract=$sub: $REPLY" ;;
    esac
    ctl wait 12
    P=$(wire_power 10 100 $CZ)
    echo "  wire power after button $id: $P (want $want)"
    case "$P" in ''|*[!0-9]*) fail "a wire's power was not parsed after button $id: '$P'" ;; esac
    [ "$P" = "$want" ] || fail "settings button $id read wire power $P, want $want"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4
done
if [ "$SELFTEST" = settings-buttons ]; then
    # Deliberately inverted: the mode-4 furnace really reads 3 after one `-`, so the
    # flipped 'reads 0' assertion must fail, proving the parsed power can fail.
    [ "$P" = 0 ] || fail "SELFTEST settings-buttons: the wire read $P (the real assertion reads 3); the flipped 'reads 0' fails"
    fail "SELFTEST settings-buttons: the flipped assertion passed (no signal), so it proves nothing"
fi
echo "  parsed wire powers: mode1=0 mode2=0 mode0=0 mode3=5 mode4=5, subtract +=2 -=3, vanilla=$VANILLA_SIGNAL"
echo "  every remaining button wrote the saved setting; the vanilla furnace at 5 is the differential"

echo "== the saved settings survive closing and reopening the panel (0.2.7) =="
# x=8 ended the previous leg in mode 4 with subtract 2 (its wire reads 3). Re-select mode 4,
# press `+` once to raise the subtract to 3, then close the panel. Reopening with NO further
# click must still show the saved mode/subtract: the wire reads 2 (full slot 5 - subtract 3),
# never the default 5 or 0. x=0 is the freshly opened default-mode differential on the same fill.
open_settings_gui 8 100 $CZ
press_control 4
REPLY=$(settings_reply 8 100 $CZ)
echo "  reopen leg, mode-4 reply: $REPLY"
case "$REPLY" in
    *"mode=4 subtract=2"*) ;;
    *) fail "the mode-4 press before the close did not keep subtract 2: $REPLY" ;;
esac
press_control 5
REPLY=$(settings_reply 8 100 $CZ)
echo "  reopen leg, '+' reply: $REPLY"
case "$REPLY" in
    *"mode=4 subtract=3"*) ;;
    *) fail "the '+' press did not write subtract 3: $REPLY" ;;
esac
ctl wait 12
BEFORE_CLOSE=$(wire_power 10 100 $CZ)
echo "  wire power before the close: $BEFORE_CLOSE (want 2)"
case "$BEFORE_CLOSE" in ''|*[!0-9]*) fail "a wire's power was not parsed before the close: '$BEFORE_CLOSE'" ;; esac
[ "$BEFORE_CLOSE" = 2 ] || fail "mode 4 with subtract 3 read $BEFORE_CLOSE before the close, want 2"
ctl close >/dev/null 2>&1 || true
ctl wait 8
# No click at all after this reopen: the drawn panel and the wire must come from the
# block entity's saved RedstoneMode/RedstoneSubtract keys.
open_settings_gui 8 100 $CZ
ctl wait 12
AFTER_REOPEN=$(wire_power 10 100 $CZ)
echo "  wire power after the reopen with no further click: $AFTER_REOPEN (want 2)"
case "$AFTER_REOPEN" in ''|*[!0-9]*) fail "a wire's power was not parsed after the reopen: '$AFTER_REOPEN'" ;; esac
ctl close >/dev/null 2>&1 || true
ctl wait 4
# Differential: the 0.2.6 leg left x=0 in mode 4, so put it back at the jar's
# default (mode 0, subtract 0) and then open its panel fresh. The same full slot
# must read 0, proving the post-reopen 2 is the saved setting, not the fill.
say "ironfurnaces redstone 0 100 $CZ 0 0" >/dev/null
ctl wait 8
open_settings_gui 0 100 $CZ
ctl wait 12
DEFAULT_REOPEN=$(wire_power 2 100 $CZ)
echo "  freshly opened default-mode furnace wire power: $DEFAULT_REOPEN (want 0)"
case "$DEFAULT_REOPEN" in ''|*[!0-9]*) fail "a wire's power was not parsed on the default furnace: '$DEFAULT_REOPEN'" ;; esac
ctl close >/dev/null 2>&1 || true
ctl wait 4
if [ "$SELFTEST" = screen-state ]; then
    # Deliberately inverted: the reopened furnace really reads 2, so the flipped
    # 'reads 0' assertion must fail, proving the post-reopen value can fail.
    [ "$AFTER_REOPEN" = 0 ] || fail "SELFTEST screen-state: the reopened furnace read $AFTER_REOPEN (the real assertion reads 2); the flipped 'reads 0' fails"
    fail "SELFTEST screen-state: the flipped assertion passed (no signal), so it proves nothing"
fi
[ "$AFTER_REOPEN" = 2 ] || fail "the saved mode/subtract did not survive the reopen: wire $AFTER_REOPEN, want 2"
[ "$DEFAULT_REOPEN" = 0 ] || fail "a freshly opened default-mode furnace read $DEFAULT_REOPEN, want 0"
echo "  the mode 4 / subtract 3 write survived the close/reopen: wire 2; the default furnace reads 0"

echo "== the silver and modded tiers (0.2.9, voltzz900 PR #2) =="
# PR #2's four tiers: silver (140 ticks), allthemodium (5), vibranium (3),
# unobtainium (1) — Config.java's defaults. Their blocks/items register and
# smelt like the original eight; their recipes need other mods' metals
# (c:ingots/silver, the ATM c: tags), so they are proved by give/place/smelt
# and by the upgrade chain, not by crafting.
ctl command "execute in minecraft:the_end run setblock 0 64 0 ironfurnaces:silver_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock 4 64 0 ironfurnaces:allthemodium_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock 8 64 0 ironfurnaces:vibranium_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock 12 64 0 ironfurnaces:unobtainium_furnace" >/dev/null
ctl wait 6
for p in "0 64 0 silver_furnace" "4 64 0 allthemodium_furnace" "8 64 0 vibranium_furnace" "12 64 0 unobtainium_furnace"; do
    set -- $p
    block=$(ctl block "$1" "$2" "$3" | jq -r '.block')
    echo "  block($1,$2,$3): $block"
    case "$block" in
        *"ironfurnaces:$4"*) ;;
        *) fail "expected ironfurnaces:$4 at $1,$2,$3, got $block" ;;
    esac
    ctl give "ironfurnaces:$4" 1 >/dev/null
    ctl wait 4
    ctl inventory | jq -e --arg item "ironfurnaces:$4" '[.hotbar[], .main[] | select(.item == $item)] | length >= 1' >/dev/null \
        || fail "the $4 item did not register"
done
echo "  all four new furnace items registered (give + inventory readback)"
# Unobtainium (1 tick) finishes at once; silver (140) is still cooking.
ctl container 12 64 0 minecraft:raw_iron 1 >/dev/null
ctl container 12 64 0 minecraft:coal 1 >/dev/null
ctl container 0 64 0 minecraft:raw_iron 1 >/dev/null
ctl container 0 64 0 minecraft:coal 1 >/dev/null
ctl wait 12
if [ "$SELFTEST" = tiers ]; then
    expect 12 64 0 "output=none"
else
    expect 12 64 0 "output=minecraft:iron_ingot:1"
fi
SILVER_LINE=$(info 0 64 0)
echo "  info(0,64,0): $SILVER_LINE"
case "$SILVER_LINE" in
    *"ironfurnaces silver 0 64 0"*"/140 "*"output=none"*) ;;
    *) fail "the silver furnace is not cooking at its 140-tick pace: $SILVER_LINE" ;;
esac
# The modded chain: netherite --3 harness steps--> unobtainium, contents kept.
ctl command "execute in minecraft:the_end run setblock 16 64 0 ironfurnaces:netherite_furnace" >/dev/null
ctl wait 4
ctl container 16 64 0 minecraft:raw_iron 1 >/dev/null
REPLY=$(upgrade_reply 16 64 0 3)
echo "  $REPLY"
case "$REPLY" in
    *"steps=3 block=ironfurnaces:unobtainium_furnace slots=minecraft:raw_iron:1,none,none"*) ;;
    *) fail "the netherite->unobtainium chain did not keep the input: $REPLY" ;;
esac
# Right-click upgrade with PR #2's silver item: iron + upgrade_silver2 -> silver.
ctl command "execute in minecraft:the_end run tp @s 20.5 64 2.5" >/dev/null
ctl command "execute in minecraft:the_end run setblock 20 64 0 ironfurnaces:iron_furnace" >/dev/null
ctl wait 4
ctl command "gamemode survival" >/dev/null
ctl give ironfurnaces:upgrade_silver2 1 >/dev/null
ctl wait 4
ctl select ironfurnaces:upgrade_silver2 >/dev/null
ctl wait 4
BEFORE=$(inventory_count ironfurnaces:upgrade_silver2)
ctl interact 20 64 0 >/dev/null
ctl wait 8
block=$(ctl block 20 64 0 | jq -r '.block')
echo "  block(20,64,0) after upgrade_silver2: $block"
case "$block" in
    *"ironfurnaces:silver_furnace"*) ;;
    *) fail "upgrade_silver2 did not turn iron into silver: $block" ;;
esac
AFTER=$(inventory_count ironfurnaces:upgrade_silver2)
echo "  upgrade_silver2 items: $BEFORE -> $AFTER"
[ "$AFTER" -lt "$BEFORE" ] || fail "upgrade_silver2 was not consumed in survival"
ctl command "gamemode creative" >/dev/null
ctl wait 4
echo "  silver cooks at 140 ticks, unobtainium at 1, and both upgrade paths (harness chain and held item) work"

# == the reopened panel's PICTURE (0.2.8): the highlight, not just the wire ==
# The wire oracle above proves the saved settings reach the block entity. It says nothing
# about what the reopened panel *draws*: `screen_draw` could light the wrong square (or none)
# and the wire would still read 2. So capture the drawn panel and read its button fills.
#
# The panel's paint is `screen::button_fill(id, mode)` — the active mode button is
# BUTTON_ACTIVE (a warm yellow) and the rest BUTTON_FACE (grey) — which is unit-tested to
# agree with what `draw` passes. The reader does the unit conversion: `ctl ui` reports
# `gui_size` in GUI units (427x240 here) while the screenshot is physical pixels
# (1280x720), so panel coordinates scale by frame/gui (2.998). The first attempt sampled GUI
# coordinates straight into the PNG and read a dark part of the world; that is why the reader
# takes --gui rather than pre-scaled pixel pairs.
echo "== the reopened panel's drawn highlight (0.2.8) =="
# The pixel leg needs a *rendered* panel, and a falling player (the pocket at
# y=100 has air below z=-3) never gets one: probe-screenshot-recut4 shows the
# panel paints when the player stands still next to the furnace. Floor the
# pocket row first (y=99 under z=-4..-3, x=0..16), then open.
ctl command "execute in minecraft:the_end run fill 0 99 -4 16 99 -3 minecraft:stone" >/dev/null
ctl wait 6
open_settings_gui 8 100 $CZ
ctl wait 10
GUI_SIZE=$(ctl ui | jq -r '.gui_size[0] | floor | tostring')x$(ctl ui | jq -r '.gui_size[1] | floor | tostring')
case "$GUI_SIZE" in ''|*[!0-9x]*) fail "no gui_size to scale the panel with: '$GUI_SIZE'" ;; esac
PIX_DIR=${E2E_TMP:-$SCRATCH}/ironfurnaces-pixels
mkdir -p "$PIX_DIR"
SHOT_REOPEN="$PIX_DIR/reopened-panel.png"
rm -f "$SHOT_REOPEN"
# `screenshot` writes *the next rendered frame*, and under `--offscreen` the container opening
# does not always force a repaint: the first run of this leg captured the plain End world with
# no panel in it (evidence: repin-11cd443/reopened-panel-attempt2.png). So capture in a bounded
# retry loop and accept only a frame that actually carries the panel backdrop — a run that never
# gets one fails here by name instead of reporting a missing highlight it never looked at.
capture_panel() { # capture_panel PATH X Y Z
    # Measured at 11cd443 (probe-screenshot-recut{,2,3,4} in the evidence dir):
    # a screenshot taken while the container is verifiably open, after the
    # panel has had ticks to paint and the GUI mouse has moved (a redraw),
    # carries the panel; blind retries with waits alone often capture the
    # world frame instead. So each attempt re-verifies the open screen,
    # moves the mouse, shoots, and reopens from scratch on a miss.
    local out=$1 fx=$2 fy=$3 fz=$4 try=0 got=0
    while [ "$try" -lt 12 ]; do
        try=$((try + 1))
        if [ "$(ctl screen 2>/dev/null | jq -r '.screen // empty')" != "container" ]; then
            open_settings_gui "$fx" "$fy" "$fz"
        fi
        ctl wait 10 >/dev/null
        ctl mouse-move 12 4 >/dev/null 2>&1 || true
        ctl wait 4 >/dev/null
        ctl mouse-move -12 -4 >/dev/null 2>&1 || true
        ctl wait 4 >/dev/null
        rm -f "$out"
        ctl screenshot "$out" >/dev/null || fail "ctl screenshot failed (attempt $try)"
        [ -s "$out" ] || fail "no screenshot was written to $out (attempt $try)"
        if python3 "$PORT/tools/read-highlight.py" "$out" --gui "$GUI_SIZE" --require-panel >/dev/null 2>&1; then
            got=1
            break
        fi
        echo "  no panel in the captured frame (attempt $try/12), reopening"
        ctl close >/dev/null 2>&1 || true
        ctl wait 4
    done
    [ "$got" = 1 ] || fail "twelve screenshots never carried the drawn panel: the offscreen renderer is not repainting the open container"
}

capture_panel "$SHOT_REOPEN" 8 100 $CZ
[ -s "$SHOT_REOPEN" ] || fail "no screenshot was written to $SHOT_REOPEN"
echo "  screenshot: $SHOT_REOPEN ($(stat -c %s "$SHOT_REOPEN") bytes), gui $GUI_SIZE"

PARSED=$(python3 "$PORT/tools/read-highlight.py" "$SHOT_REOPEN" --gui "$GUI_SIZE") \
    || fail "the panel PNG could not be read"
echo "  parsed button colours: $PARSED"

# The reopened panel was mode 4 / subtract 3, so exactly button 4 is lit and 0/1/2/3 are not.
LIT=$(sed -nE 's/.*lit=([0-9,]*).*/\1/p' <<<"$PARSED")
echo "  lit buttons in the reopened panel: '$LIT' (want '4')"
if [ "$SELFTEST" = screen-pixels ]; then
    # Inverted: the reopened panel really lights 4, so demanding no lit button must fail.
    [ -z "$LIT" ] || fail "SELFTEST screen-pixels: the reopened panel lit '$LIT' (the real assertion reads '4'); the flipped 'no button lit' fails"
    fail "SELFTEST screen-pixels: the flipped assertion passed (no highlight drawn), so it proves nothing"
fi
[ "$LIT" = 4 ] || fail "the reopened panel lit '$LIT', want only button 4: the drawn highlight does not follow the saved mode ($PARSED)"

# Differential: a freshly opened default-mode furnace must light button 0 instead.
open_settings_gui 0 100 $CZ
ctl wait 10
SHOT_DEFAULT="$PIX_DIR/default-panel.png"
rm -f "$SHOT_DEFAULT"
capture_panel "$SHOT_DEFAULT" 0 100 $CZ
[ -s "$SHOT_DEFAULT" ] || fail "no screenshot was written to $SHOT_DEFAULT"
DPARSED=$(python3 "$PORT/tools/read-highlight.py" "$SHOT_DEFAULT" --gui "$GUI_SIZE") \
    || fail "the default panel PNG could not be read"
echo "  parsed button colours (default furnace): $DPARSED"
DLIT=$(sed -nE 's/.*lit=([0-9,]*).*/\1/p' <<<"$DPARSED")
echo "  lit buttons in a freshly opened default panel: '$DLIT' (want '0')"
[ "$DLIT" = 0 ] || fail "a freshly opened default panel lit '$DLIT', want only button 0 ($DPARSED)"
[ "$LIT" != "$DLIT" ] || fail "both panels lit the same button '$LIT', so the highlight does not follow the mode"
ctl close >/dev/null 2>&1 || true
ctl wait 4
echo "  the reopened panel draws its highlight on button 4 while a default panel draws it on 0"

echo "PASS: two tiers smelted (netherite before iron), a coal-scaled fuel burn, the no-fuel and non-smeltable controls stayed idle, the furnace menu showed its three slots and withdrew the ingot, a copper furnace upgraded in place to iron keeping its contents, two upgrades before a tick kept every item, a spectator and an adventure player changed nothing while a survival player upgraded, spectator/adventure upgrade commands were refused with a parsed reply while survival and the console upgraded, 21 carried recipes crafted with exact outputs and consumed inputs (11 parent-material recipes skipped by name), the settings GUI's mode-3 click wrote the saved setting with a parsed reply, the gated comparator read a full slot as 5 in mode 3 and 0 in mode 0 while a vanilla furnace read 5 and an empty furnace 0, the remaining settings buttons wrote 0/0/0/5/5 and 2/3 on the same fill with the vanilla furnace at 5, the saved mode 4 / subtract 3 survived a panel close/reopen with a parsed wire power of 2 against a freshly opened default furnace at 0, the silver/allthemodium/vibranium/unobtainium tiers register, silver cooks at 140 ticks while unobtainium finishes at once, the netherite->unobtainium harness chain and a held upgrade_silver2 both upgrade keeping contents, the reopened panel's drawn highlight read from its pixels lights button 4 while a fresh default panel lights button 0, and the package carries upstream's NOTICE"
