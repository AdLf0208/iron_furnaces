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
#  - XP (0.2.14): a diamond-ore smelt stores exactly 1.00 xp (diamond ore is 1.0 in vanilla), and
#    a shift-click take from the result slot raises the player's xp points by exactly 1 while the
#    furnace reads xp=0.00 after; a second furnace's stored xp is dropped when the block is
#    broken (the player's points rise by 1);
#  - augments (0.2.15): a speed augment goes into the GREEN slot through the real
#    menu (click-slot), the red slot refuses it and then takes a red-family
#    blasting augment, and an iron furnace with the speed augment cooks a raw
#    iron in 80 ticks (half the plain furnace's 160) and smelts while the plain
#    one is still cooking;
#  - auto IO (0.2.16): a hopper above the furnace pushes raw iron into the input
#    and coal into the fuel, a hopper below pulls the finished ingot into a chest,
#    and with six of the seven slots (0-5) filled the bottom hopper takes the output
#    ingot while the red/green/blue augments stay; the same tower between plain chests is the
#    control that the rig moves items at all;
#  - the red augment's recipe family (0.2.17): with blasting in the red slot a
#    stone never cooks (coal stays) while a plain furnace smelts the same stone,
#    and with smoking in the red slot beef cooks while raw iron does not - the
#    family is chosen by the augment, not by the input alone;
#  - the green fuel augment (0.2.18): with fuel in the green slot an iron furnace
#    reads cook total 200 (plain 160) and its coal burn total 3200 (plain 1280),
#    and the speed augment's own burn total is 320 (the jar halves the burn too);
#  - the generator augment (0.2.19): a generator augment in the blue slot and coal
#    in the generator's own fuel slot (6) raise the furnace's `energy=` between two
#    reads while a plain furnace on the same reads stays 0 - the FE buffer the
#    block declares, fed by the jar's generator branch;
#  - the generator's red augment (0.2.21): with the smoking augment in the red slot
#    beef enters the generator's fuel slot and burns by its nutrition (the burn total
#    reads nutrition*800), raising `energy=`; the same beef is refused by a generator
#    furnace without a red augment, whose buffer stays put;
#  - the generator's blasting red branch (0.2.22): with the blasting augment in the
#    red slot an iron ingot enters the generator's fuel slot and burns the carried
#    `ironfurnaces:generator_blasting` recipe (the burn total reads 20000/20 = 1000),
#    raising `energy=`; the same ingot is refused by a generator furnace without a
#    red augment, whose buffer stays 0;
#  - the factory-mode comparator (0.2.23): a factory-augmented netherite furnace with
#    a full stack in one factory input reads the twelve-slot factory fullness (wire
#    power 2) while the same stack in a furnace-mode furnace reads the three-slot
#    furnace fullness (5);
#  - the auto-split toggle (0.2.24): with the factory augment in the blue slot and sixty
#    raw iron in ONE factory input, the panel's auto-split button spreads them over the six
#    active inputs (six non-empty readouts) while the same stack with it off stays in one;
#  - the factory's tier ranges (0.2.25): a gold furnace (energy tier 1, 200,000 FE) charged
#    to exactly its cap refuses raw iron in factory inputs 307/312 and cooks only 8..11
#    (`factory_progress`), while a netherite furnace on the same fill cooks all six;
#  - the two-slot factory range at energy tier 0: a copper furnace (80,000 FE) charged to
#    its cap refuses raw iron in factory inputs 307/308/311/312 and cooks only 309/310
#    (`factory_progress`), while a copper furnace without the factory augment raises
#    nothing (all six progress entries stay 0/0, no factory output, no FE pulled);
#  - the mode-3 comparator slot set at energy tier 0: a copper factory furnace with a
#    full stack in factory input 309 reads the four-slot factory fullness (wire power 4)
#    while the same stack in a furnace-mode copper furnace reads 5;
#  - the generator-mode comparator mirrors the FE buffer, not the container: an iron
#    generator furnace (80,000 FE) with a full input stack and no FE reads 0 in mode 3
#    (the container path alone reads 5), 15 once charged to its cap (the generator
#    stops there and the buffer stays at 80,000) and 0 in mode 0; a plain furnace reads 0;
#  - the generator's neighbour transfer: a generator furnace is charged to its 80,000 cap
#    first (nothing pulls), then an empty factory furnace beside it gets its factory
#    augment and pulls the FE through the energy capability: the factory's buffer rises
#    while the generator's falls, and a lone factory with the same augment stays at 0;
#  - the generator's push (0.2.26): a charged generator furnace offers its buffer to the
#    plain furnace below it (the jar's default DOWN energy-out face, energyOut() :988,
#    :1216-1244) with no factory augment anywhere: the plain furnace's `energy=` rises
#    from 0 while the generator's falls from its cap;
#  - the type block state (0.2.27): the jar derives TYPE from the RED augment every 24 ticks
#    in every branch (getStateType() :1642-1651): a placed furnace reads type=0 from
#    `ctl block`, smoking in RED reads 1, blasting in RED reads 2, and a plain furnace
#    stays 0;
#  - the package's own `NOTICE.txt` carries upstream's third-party credits —
#    reviewer finding 3 (checked before the game is launched).
#
# SELFTEST=1 flips the newest inversion, the type block state's 1
# (it deliberately PASSES when the rule is broken, so the hosted
# inverted job goes red); SELFTEST=state-type is its named form;
# SELFTEST=generator-push is the generator push's named form;
# SELFTEST=energy-transfer is the factory pull's named form;
# SELFTEST=generator-comparator is the generator comparator's named form;
# SELFTEST=factory-comparator-tier is the tier-0 factory comparator's named form;
# SELFTEST=factory-tier-0 is the copper factory's two-slot form;
# SELFTEST=factory-tier is the gold leg's named form (0.2.25);
# SELFTEST=auto-split flips the auto-split toggle (0.2.24); SELFTEST=factory-comparator flips
# the factory-mode comparator assertion (0.2.23); SELFTEST=generator-blasting flips the
# generator's blasting-recipe burn (0.2.22); SELFTEST=generator-red flips the
# smoking burn (0.2.21); SELFTEST=factory-augment flips the factory's
# six-ingot assertion (0.2.20); SELFTEST=generator-augment flips the generator's energy
# assertion (0.2.19); SELFTEST=fuel-augment flips the green fuel
# augment's cook-total assertion (0.2.18); SELFTEST=netherite flips the netherite output assertion; SELFTEST=2 flips the two-upgrade assertion;
# SELFTEST=upgrade-gamemode inverts the spectator refusal; CRAFT_SELFTEST=1 inverts the first
# recipe's expected output; SELFTEST=comparator inverts the mode-3 signal assertion;
# SELFTEST=settings-gui inverts both the GUI click's parsed reply and the mode-3 signal;
# SELFTEST=settings-buttons inverts the final mode-4 wire power;
# SELFTEST=screen-state inverts the post-reopen power 2; SELFTEST=xp inverts the take's expected
# point delta; SELFTEST=augments inverts the speed augment's finished-smelt assertion;
# SELFTEST=augment-blasting inverts the blasting family assertion;
# SELFTEST=hopper inverts the bottom hopper's pull. Each must
# FAIL (`EXIT:1`). The two-upgrade assertion's
# fail-capability is also shown against the pre-fix transfer in
# `e2e-launcher-prefix-red.log`, where it failed on the real bug.
#
# CONTROL_GAME points at the same game built **without** the package: the furnace ids must then be
# unknown, so the scenario above is not vacuous.
set -euo pipefail
export LC_ALL=C

CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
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

# The player's total experience points, as the client sees them (`Player.xp.total`).
player_xp_points() {
    ctl state | jq -r '.player.xp.total // empty'
}

# The parsed power of a redstone wire (0..15). At this pin a comparator's own state only carries
# `powered` and it has no block entity, so the readable signal is the wire in front of it (the
# actuallyadditions pattern) — never `data get block`.
wire_power() { # wire_power X Y Z
    ctl block "$1" "$2" "$3" | jq -r '.state // .name // .block // empty' | sed -nE 's/.*power=([0-9]+).*/\1/p'
}

# The panel is this port's own 176x216 container (the vanilla 166 plus the factory grid), centred
# in the reported GUI. Deriving the origin from `gui_size` lets the press go out on the very next
# command after the menu opens (an extra ctl round-trip at this pin can let the menu close before a
# click lands). The probe at ports/_shared/evidence/ironfurnaces/probe-gui.log confirmed the
# origin inversion for the 176x166 panel; the factory grid's row is below it, so only the height
# changed and the buttons keep their panel coordinates.
settings_origin() {
    local ui w h
    ui=$(ctl ui)
    w=$(jq -r '.gui_size[0] | floor' <<<"$ui")
    h=$(jq -r '.gui_size[1] | floor' <<<"$ui")
    case "$w$h" in ''|*[!0-9]*) fail "no GUI size to place the settings panel: $ui" ;; esac
    GOX=$(( (w - 176) / 2 ))
    GOY=$(( (h - 216) / 2 ))
}

# Open the placed furnace's own settings GUI (the engine never opens a mod menu by itself) and
# assert the screen really came up before pressing a control.
open_settings_gui() { # X Y Z
    # The probe row was cleared only at z=-5; clear the standing pocket too, and empty the
    # hand so a leftover upgrade item cannot replace the furnace instead of opening its panel.
    # The pocket is at the target's own height: a y=64 call must not clear the y=100 probe row
    # (the screenshot leg's furnace lives at 8,100,-5).
    ctl command "execute in minecraft:the_end run fill $1 $2 $(( $3 + 1 )) $1 $(( $2 + 1 )) $(( $3 + 2 )) minecraft:air" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:air" >/dev/null
    ctl command "item replace entity @s weapon.mainhand with minecraft:air" >/dev/null
    ctl close >/dev/null 2>&1 || true
    ctl wait 4
    ctl tp "$1.5" "$2" "$(( $3 + 2 )).5" >/dev/null
    ctl wait 6
    settings_origin
    local reply="" try=0
    while [ "$try" -lt 5 ]; do
        try=$((try + 1))
        reply=$(ctl interact "$1" "$2" "$3" 2>&1) || true
        if jq -e '.screen == "container"' <<<"$reply" >/dev/null 2>&1; then
            break
        fi
        echo "  GUI open attempt $try/5 did not open a container: $(jq -c '{ok,screen}' <<<"$reply" 2>/dev/null || echo "$reply")"
        # A screen left open by the last attempt (the win screen, a container) refuses the
        # next interact; close it before retrying, as the error itself advises.
        ctl close >/dev/null 2>&1 || true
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
# comparator-subtract), 5 the subtract `+`, 6 its `-` and 7 the auto-split toggle. The
# mapping is unit-tested in src/screen.rs; these are the same pixels a mouse would click.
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
        7) cx=161; cy=59 ;; # auto-split toggle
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
if [ "$SELFTEST" = netherite ]; then
    # Deliberately wrong expectation: the netherite furnace HAS smelted.
    expect 4 64 -8 "output=none"
else
    expect 4 64 -8 "output=minecraft:iron_ingot:1"
fi
expect 0 64 -8 "output=none"
iron_cook=$(info 0 64 -8 | sed -E 's/.*cook=([0-9]+)\/.*/\1/')
echo "  iron cook progress after 12 ticks: $iron_cook"
[ "$iron_cook" -gt 0 ] || fail "the iron furnace did not start cooking"

# A diamond-ore furnace for the XP legs: diamond ore is exactly 1.0 experience in vanilla, so
# the point delta of a take is exact. It smelts during the same 170-tick wait as the iron one.
ctl command "execute in minecraft:the_end run setblock 28 64 -8 ironfurnaces:iron_furnace"
ctl wait 4
ctl container 28 64 -8 minecraft:diamond_ore 1
ctl container 28 64 -8 minecraft:coal 1

echo "== the iron furnace finishes later =="
ctl wait 170
expect 0 64 -8 "output=minecraft:iron_ingot:1"
# A completed smelt stores its recipe's experience in hundredths: 1.0 for a diamond ore.
expect 28 64 -8 "output=minecraft:diamond:1"
expect 28 64 -8 "xp=1.00"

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
jq -e '[.slots[] | select(.slot >= 300)] | length == 19' <<<"$state" >/dev/null \
    || fail "the menu does not have 19 furnace slots (3 smelting + 3 augments + generator fuel + 6 factory inputs + 6 factory outputs): $(jq -c '[.slots[] | select(.slot >= 300)] | length' <<<"$state")"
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

echo "== XP: a take from the result slot awards the stored experience =="
# Upstream grants the recipe experience when the output is taken
# (SlotIronFurnace.unlockRecipes); the furnace at 28 stored exactly one point.
BEFORE_XP=$(player_xp_points)
echo "  xp points before the take: $BEFORE_XP"
# Stand beside the furnace: an orb's pickup area is the player's box inflated by (1, 0.5, 1),
# so an adjacent take is collected within a few ticks.
ctl command "execute in minecraft:the_end run tp @s 28.5 64 -6.5"
ctl wait 4
ctl interact 28 64 -8
ctl wait 6
state=$(ctl screen)
jq -e '.screen == "container"' <<<"$state" >/dev/null \
    || fail "the diamond furnace did not open a container: $(jq -c '{screen}' <<<"$state" 2>/dev/null || echo "$state")"
jq -e '[.slots[] | select(.slot == 302 and .item == "minecraft:diamond")] | length == 1' <<<"$state" >/dev/null \
    || fail "the menu result slot does not show the diamond: $(jq -c '[.slots[] | select(.slot >= 300)]' <<<"$state")"
ctl click-slot 302 false true >/dev/null || fail "cannot shift-click the result slot"
ctl wait 20
ctl close
ctl wait 6
POST_TAKE=$(info 28 64 -8)
echo "  info(28,64,-8) after the take: $POST_TAKE"
AFTER_XP=$(player_xp_points)
echo "  xp points after the take: $AFTER_XP"
case "$POST_TAKE" in
    *"xp=0.00"*) ;;
    *) fail "the take did not consume the stored experience: $POST_TAKE" ;;
esac
if [ "$SELFTEST" = xp ]; then
    # Deliberately wrong expectation: the take DID award its point.
    [ "$AFTER_XP" = "$BEFORE_XP" ] || fail "SELFTEST xp: the take awarded $((AFTER_XP - BEFORE_XP)) points"
else
    [ "$AFTER_XP" -eq $((BEFORE_XP + 1)) ] \
        || fail "the take awarded $((AFTER_XP - BEFORE_XP)) points, want 1"
fi

echo "== XP: breaking a furnace drops what it still stores =="
# A creative break drops no experience at the pin (`game.rs` wraps the whole
# Block.playerDestroy path in `if !creative`), so this leg is a survival break with a
# pickaxe - the furnace needs a correct tool for its drops and experience to run.
ctl command "gamemode survival"
ctl wait 2
ctl give minecraft:diamond_pickaxe 1
ctl wait 4
ctl select minecraft:diamond_pickaxe
ctl wait 4
ctl command "execute in minecraft:the_end run setblock 32 64 -8 ironfurnaces:netherite_furnace"
ctl wait 4
ctl container 32 64 -8 minecraft:diamond_ore 1
ctl container 32 64 -8 minecraft:coal 1
ctl wait 12
expect 32 64 -8 "xp=1.00"
BEFORE_BREAK=$(player_xp_points)
echo "  xp points before the break: $BEFORE_BREAK"
ctl command "execute in minecraft:the_end run tp @s 32.5 64 -6.5"
ctl wait 4
ctl break 32 64 -8
ctl wait 40
AFTER_BREAK=$(player_xp_points)
ORBS=$(ctl entities 8 minecraft:experience_orb | jq '.entities | length' 2>/dev/null || echo '?')
echo "  experience orbs still loose after the break: $ORBS; xp points $BEFORE_BREAK -> $AFTER_BREAK"
[ "$AFTER_BREAK" -eq $((BEFORE_BREAK + 1)) ] \
    || fail "the broken furnace dropped $((AFTER_BREAK - BEFORE_BREAK)) points, want 1"
ctl command "gamemode creative"
ctl wait 2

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
# Two presses land in the same open panel with no reopen between them. At pin 7ec3f5b
# on the hosted software renderer the second click-at can be delivered before the panel
# has repainted (run 49578992843: the mode-4 reply arrived, the '+' reply read back the
# unchanged subtract=2, while the identical '+' click in the 0.2.6 leg above worked).
# Press again only while the server's parsed reply still shows the unchanged value;
# the assertion (subtract=3) is unchanged.
REPLY=""
for try in 1 2 3; do
    press_control 5
    ctl wait 12 >/dev/null
    REPLY=$(settings_reply 8 100 $CZ)
    echo "  reopen leg, '+' reply (attempt $try): $REPLY"
    case "$REPLY" in
        *"mode=4 subtract=3"*) break ;;
        *"mode=4 subtract=2"*) ;;
        *) fail "the '+' press did not write subtract 3: $REPLY" ;;
    esac
done
case "$REPLY" in
    *"mode=4 subtract=3"*) ;;
    *) fail "the '+' press did not write subtract 3 after 3 attempts: $REPLY" ;;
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

echo "== the green fuel augment: a quarter slower cook, double burn (0.2.18) =="
# Upstream getCookTime() (BlockIronFurnaceTileBase.java:239-254): with ItemAugmentFuel in
# GREEN the scaled cook time is ceil(speed * 1.25), and the burn is
# (fuel * getCookTime() / 200) * 2 (:1076-1092) - one coal lasts 2.5x as long while each
# item takes 1.25x as long. Iron on raw iron (a 200-tick recipe): cook 200 (plain 160),
# coal burn 3200 (plain 1280).
AZ=-6
FX=-8
FP=-4
ctl command "execute in minecraft:the_end run setblock $FX 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $FP 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
open_settings_gui $FX 64 $AZ
ctl give ironfurnaces:augment_fuel 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_fuel" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given fuel augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the fuel augment up"
ctl wait 4
ctl click-slot 304 >/dev/null || fail "cannot click the green augment slot for fuel"
ctl wait 4
expect $FX 64 $AZ "green=ironfurnaces:augment_fuel:1"
ctl close >/dev/null 2>&1 || true
ctl wait 6
ctl container $FX 64 $AZ minecraft:raw_iron 1 >/dev/null
ctl container $FX 64 $AZ minecraft:coal 1 >/dev/null
ctl container $FP 64 $AZ minecraft:raw_iron 1 >/dev/null
ctl container $FP 64 $AZ minecraft:coal 1 >/dev/null
ctl wait 6
FUEL_LINE=$(info $FX 64 $AZ)
PLAINF_LINE=$(info $FP 64 $AZ)
echo "  fuel-augmented: $FUEL_LINE"
echo "  plain:          $PLAINF_LINE"
FUEL_TOTAL=$(sed -E 's/.*cook=[0-9]+\/([0-9]+).*/\1/' <<<"$FUEL_LINE")
PLAINF_TOTAL=$(sed -E 's/.*cook=[0-9]+\/([0-9]+).*/\1/' <<<"$PLAINF_LINE")
FUEL_BURN=$(sed -E 's/.*burn=[0-9]+\/([0-9]+).*/\1/' <<<"$FUEL_LINE")
PLAINF_BURN=$(sed -E 's/.*burn=[0-9]+\/([0-9]+).*/\1/' <<<"$PLAINF_LINE")
echo "  cook totals with/without the fuel augment: $FUEL_TOTAL / $PLAINF_TOTAL (want 200 / 160)"
echo "  burn totals with/without the fuel augment: $FUEL_BURN / $PLAINF_BURN (want 3200 / 1280)"
if [ "$SELFTEST" = fuel-augment ]; then
    # Inverted: demand the plain cook total from the fuel-augmented furnace. While the
    # fuel rule works that demand is false and this leg fails (EXIT:1, as an inverted leg
    # must). If the rule regressed to the plain 160 the demand would hold and the leg would
    # deliberately PASS (exit 0): the hosted inverted job then goes red instead of
    # accepting a broken product.
    marker='(selftest: must fail)'
    if [ "$FUEL_TOTAL" = 160 ]; then
        echo "PASS(selftest): the fuel-augmented furnace read the plain 160, so the real assertion cannot fail"
        exit 0
    fi
    fail "SELFTEST fuel-augment: the inverted demand (160) is false because the fuel rule works; the leg fails as required $marker"
fi
[ "$FUEL_TOTAL" = 200 ] || fail "the fuel-augmented iron furnace cooks in $FUEL_TOTAL ticks, want 200 (160 * 1.25 rounded up)"
[ "$PLAINF_TOTAL" = 160 ] || fail "the plain iron furnace cooks in $PLAINF_TOTAL ticks, want 160"
[ "$FUEL_BURN" = 3200 ] || fail "the fuel-augmented furnace burns $FUEL_BURN ticks per coal, want 3200 ((1600 * 200 / 200) * 2)"
[ "$PLAINF_BURN" = 1280 ] || fail "the plain iron furnace burns $PLAINF_BURN ticks per coal, want 1280"
echo "  the fuel augment raised the cook to 200 (from 160) and the coal's burn to 3200 (from 1280)"

echo "== the generator augment: fuel becomes FE (0.2.19) =="
# Upstream's generator branch (BlockIronFurnaceTileBase.java:927-1015): while
# ItemAugmentGenerator sits in BLUE, the furnace burns the fuel in GENERATOR_FUEL
# (slot 6) into its FE buffer at getGeneration() RF/tick (iron 40; :350-388), stopping at
# capacity, and the normal smelting branch does not run (the jar's else-if chain).
# The buffer is the block's declared energy capability; the readout reads its saved
# `energy` int.
GX=16
GP=24
ctl command "execute in minecraft:the_end run setblock $GX 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $GP 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
open_settings_gui $GX 64 $AZ
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator"
ctl wait 4
expect $GX 64 $AZ "blue=ironfurnaces:augment_generator:1"
# Coal into the generator's own fuel slot (container 6, menu slot 306) through the menu.
ctl give minecraft:coal 1 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot"
ctl wait 4
ctl close >/dev/null 2>&1 || true
ctl wait 20
GEN1_LINE=$(info $GX 64 $AZ)
PLAIN_GEN_LINE=$(info $GP 64 $AZ)
ENERGY1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN1_LINE")
PLAIN_ENERGY=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$PLAIN_GEN_LINE")
ctl wait 20
GEN2_LINE=$(info $GX 64 $AZ)
ENERGY2=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN2_LINE")
echo "  generator: $GEN1_LINE"
echo "  generator after 20 more ticks: energy=$ENERGY2"
echo "  plain:     $PLAIN_GEN_LINE"
echo "  energy with/without the generator augment: $ENERGY1 -> $ENERGY2 (plain $PLAIN_ENERGY, want rising and 0)"
if [ "$SELFTEST" = generator-augment ]; then
    # Inverted: demand that the generator furnace made no energy. While the generator
    # works that demand is false and this leg fails (EXIT:1, as an inverted leg must).
    # If the generator rule regressed the demand would hold and the leg would
    # deliberately PASS (exit 0): the hosted inverted job then goes red instead of
    # accepting a broken product. SELFTEST=1 routes to the generator-red leg (0.2.21).
    marker='(selftest: must fail)'
    if [ "$ENERGY2" = 0 ]; then
        echo "PASS(selftest): the generator furnace made no energy, so the real assertion cannot fail"
        exit 0
    fi
    fail "SELFTEST generator-augment: the inverted demand (no energy) is false because the generator works; the leg fails as required $marker"
fi
[ "$ENERGY1" -gt 0 ] || fail "the generator-augmented furnace made no energy: $GEN1_LINE"
[ "$ENERGY2" -gt "$ENERGY1" ] || fail "the generator's energy did not rise: $ENERGY1 -> $ENERGY2"
[ "$PLAIN_ENERGY" = 0 ] || fail "the plain furnace read energy=$PLAIN_ENERGY, so the buffer is not the augment's: $PLAIN_GEN_LINE"
echo "  the generator augment filled the FE buffer ($ENERGY1 -> $ENERGY2) while a plain furnace stayed at 0"

echo "== the generator's red augment: food nutrition under smoking (0.2.21) =="
# getGeneratorBurn (:412-436) with getSmokingBurnTime (:401-410): a smoking augment in
# RED makes the generator burn food by nutrition*800 instead of the fuel's burn time,
# and IisItemValidForSlot (:2002-2016) admits exactly what the selected branch burns.
# Furnace A gets generator (BLUE) + smoking (RED) and takes beef; furnace B gets only
# the generator and refuses the same beef - the differential. The readout's burn= in
# generator mode is the generator's own saved burn/total in ticks, so the total reads
# the nutrition rule exactly (raw beef nutrition 3 -> 2400).
RGX=4
RBX=12
RZ=-2
ctl command "execute in minecraft:the_end run setblock $RGX 64 $RZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $RBX 64 $RZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
put_in_menu() { # put_in_menu X Y Z ITEM MENU_SLOT
    open_settings_gui "$1" "$2" "$3"
    ctl give "$4" 1 >/dev/null
    ctl wait 4 >/dev/null
    local inv
    inv=$(ctl screen | jq -r --arg item "$4" '[.slots[] | select(.item == $item and .slot < 300)][0].slot // empty')
    case "$inv" in ''|null) fail "the given $4 is in no menu slot" ;; esac
    ctl click-slot "$inv" >/dev/null || fail "cannot pick $4 up"
    ctl wait 4 >/dev/null
    ctl click-slot "$5" >/dev/null || fail "cannot click menu slot $5 for $4"
    ctl wait 4 >/dev/null
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}
# A: generator in BLUE, then smoking in RED.
put_in_menu $RGX 64 $RZ ironfurnaces:augment_generator 305
put_in_menu $RGX 64 $RZ ironfurnaces:augment_smoking 303
expect $RGX 64 $RZ "blue=ironfurnaces:augment_generator:1"
expect $RGX 64 $RZ "red=ironfurnaces:augment_smoking:1"
# B: the generator only, no red augment.
put_in_menu $RBX 64 $RZ ironfurnaces:augment_generator 305
expect $RBX 64 $RZ "blue=ironfurnaces:augment_generator:1"
expect $RBX 64 $RZ "red=none"
# The same beef into each furnace's generator fuel slot (306) through the real menu. The
# inserted item is consumed by the burn within a tick, so the readout's burn total (set
# when the item is consumed) and the energy are the observable, not the slot.
beef_into() { # beef_into X Y Z
    open_settings_gui "$1" "$2" "$3"
    ctl give minecraft:beef 1 >/dev/null
    ctl wait 4 >/dev/null
    local inv
    inv=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:beef" and .slot < 300)][0].slot // empty')
    case "$inv" in ''|null) fail "the given beef is in no menu slot" ;; esac
    ctl click-slot "$inv" >/dev/null || fail "cannot pick the beef up"
    ctl wait 4 >/dev/null
    ctl click-slot 306 >/dev/null || true
    ctl wait 4 >/dev/null
    ctl close >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
}
ENERGY_A0=$(info $RGX 64 $RZ | sed -E 's/.* energy=([0-9]+).*/\1/')
beef_into $RGX 64 $RZ
ENERGY_B0=$(info $RBX 64 $RZ | sed -E 's/.* energy=([0-9]+).*/\1/')
beef_into $RBX 64 $RZ
ctl wait 20
LINE_A=$(info $RGX 64 $RZ)
LINE_B=$(info $RBX 64 $RZ)
ENERGY_A1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$LINE_A")
ENERGY_B1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$LINE_B")
TOTAL_A=$(sed -E 's/.* burn=[0-9]+\/([0-9]+) .*/\1/' <<<"$LINE_A")
TOTAL_B=$(sed -E 's/.* burn=[0-9]+\/([0-9]+) .*/\1/' <<<"$LINE_B")
echo "  generator+smoking on beef: $LINE_A"
echo "  generator only on beef:    $LINE_B"
echo "  burn total with smoking: $TOTAL_A (want 2400 = beef nutrition 3 * 800); energy $ENERGY_A0 -> $ENERGY_A1, no-red $ENERGY_B0 -> $ENERGY_B1"
if [ "$SELFTEST" = generator-red ]; then
    # Inverted: demand that the smoking branch burned no food. While it works that
    # demand is false and this leg fails (EXIT:1, as an inverted leg must). If the
    # rule regressed the demand would hold and the leg would deliberately PASS
    # (exit 0): the hosted inverted job then goes red instead of accepting a
    # broken product.
    marker='(selftest, must fail)'
    if [ "$TOTAL_A" = 0 ]; then
        echo "PASS(selftest): the smoking-augmented generator burned no food, so the real assertion cannot fail"
        exit 0
    fi
    fail "SELFTEST generator-red: the inverted demand (no food burn) is false because the smoking branch works; the leg fails as required $marker"
fi
[ "$TOTAL_A" = 2400 ] || fail "the smoking burn total is $TOTAL_A ticks, want 2400 (beef nutrition 3 * 800 / 20)"
[ "$ENERGY_A1" -gt "$ENERGY_A0" ] || fail "the smoking-augmented generator made no energy: $ENERGY_A0 -> $ENERGY_A1"
[ "$TOTAL_B" = 0 ] || fail "the generator without a red augment burned the beef: burn total $TOTAL_B"
[ "$ENERGY_B1" = 0 ] || fail "the generator without a red augment made energy from beef: $ENERGY_B0 -> $ENERGY_B1"
echo "  the smoking augment burned beef by its nutrition ($TOTAL_A total) while the same beef was refused without it"

echo "== the generator's red augment: blasting a GeneratorRecipe (0.2.22) =="
# getGeneratorBurn (:412-436) with the mod's own GeneratorRecipe (Registration.java:128-142:
# type and serializer both ironfurnaces:generator_blasting; 12 carried recipe files):
# a blasting augment in RED makes the generator burn a matched recipe's energy/20 instead of
# the fuel's burn time, and IisItemValidForSlot (:2006-2016) admits exactly what matches.
# Iron ingot is 20,000 FE -> burn 1000 ticks. Furnace A gets generator (BLUE) + blasting (RED)
# and takes an iron ingot; furnace B gets only the generator and refuses it (an iron ingot is
# no fuel) - the differential. The readout's burn= in generator mode is the generator's own
# saved burn/total in ticks, so the total reads the recipe rule exactly.
BGX=4
BBX=12
BZ=-12
ctl command "execute in minecraft:the_end run setblock $BGX 64 $BZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $BBX 64 $BZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
# A: generator in BLUE, then blasting in RED.
put_in_menu $BGX 64 $BZ ironfurnaces:augment_generator 305
put_in_menu $BGX 64 $BZ ironfurnaces:augment_blasting 303
expect $BGX 64 $BZ "blue=ironfurnaces:augment_generator:1"
expect $BGX 64 $BZ "red=ironfurnaces:augment_blasting:1"
# B: the generator only, no red augment.
put_in_menu $BBX 64 $BZ ironfurnaces:augment_generator 305
expect $BBX 64 $BZ "blue=ironfurnaces:augment_generator:1"
expect $BBX 64 $BZ "red=none"
ingot_into() { # ingot_into X Y Z
    open_settings_gui "$1" "$2" "$3"
    ctl give minecraft:iron_ingot 1 >/dev/null
    ctl wait 4 >/dev/null
    local inv
    inv=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:iron_ingot" and .slot < 300)][0].slot // empty')
    case "$inv" in ''|null) fail "the given iron ingot is in no menu slot" ;; esac
    ctl click-slot "$inv" >/dev/null || fail "cannot pick the iron ingot up"
    ctl wait 4 >/dev/null
    ctl click-slot 306 >/dev/null || true
    ctl wait 4 >/dev/null
    ctl close >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
}
ENERGY_C0=$(info $BGX 64 $BZ | sed -E 's/.* energy=([0-9]+).*/\1/')
ingot_into $BGX 64 $BZ
ENERGY_D0=$(info $BBX 64 $BZ | sed -E 's/.* energy=([0-9]+).*/\1/')
ingot_into $BBX 64 $BZ
ctl wait 20
LINE_C=$(info $BGX 64 $BZ)
LINE_D=$(info $BBX 64 $BZ)
ENERGY_C1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$LINE_C")
ENERGY_D1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$LINE_D")
TOTAL_C=$(sed -E 's/.* burn=[0-9]+\/([0-9]+) .*/\1/' <<<"$LINE_C")
TOTAL_D=$(sed -E 's/.* burn=[0-9]+\/([0-9]+) .*/\1/' <<<"$LINE_D")
echo "  generator+blasting on iron ingot: $LINE_C"
echo "  generator only on iron ingot:     $LINE_D"
echo "  burn total with blasting: $TOTAL_C (want 1000 = iron ingot energy 20000 / 20); energy $ENERGY_C0 -> $ENERGY_C1, no-red $ENERGY_D0 -> $ENERGY_D1"
if [ "$SELFTEST" = generator-blasting ]; then
    # Inverted: demand that the blasting branch burned no recipe. While it works that
    # demand is false and this leg fails (EXIT:1, as an inverted leg must). If the
    # rule regressed the demand would hold and the leg would deliberately PASS
    # (exit 0): the hosted inverted job then goes red instead of accepting a
    # broken product.
    marker='(selftest, must fail)'
    if [ "$TOTAL_C" = 0 ]; then
        echo "PASS(selftest): the blasting-augmented generator burned no recipe, so the real assertion cannot fail"
        exit 0
    fi
    fail "SELFTEST generator-blasting: the inverted demand (no blasting burn) is false because the blasting branch works; the leg fails as required $marker"
fi
[ "$TOTAL_C" = 1000 ] || fail "the blasting burn total is $TOTAL_C ticks, want 1000 (iron ingot energy 20000 / 20)"
[ "$ENERGY_C1" -gt "$ENERGY_C0" ] || fail "the blasting-augmented generator made no energy: $ENERGY_C0 -> $ENERGY_C1"
[ "$TOTAL_D" = 0 ] || fail "the generator without a red augment burned the iron ingot: burn total $TOTAL_D"
[ "$ENERGY_D1" = 0 ] || fail "the generator without a red augment made energy from the iron ingot: $ENERGY_D0 -> $ENERGY_D1"
echo "  the blasting augment burned the iron ingot's GeneratorRecipe (20000 FE -> $TOTAL_C total) while the same ingot was refused without it"

echo "== the factory augment: parallel FE-driven slots (0.2.20) =="
# Upstream's factory branch (BlockIronFurnaceTileBase.java:835-925): ItemAugmentFactory in
# BLUE runs the tier's active FACTORY_INPUT slots in parallel (2/4/6 by tier, :845-846),
# each on its own recipe and total (getFactoryCookTime, :273-305), spending
# cookingTime*20 FE per item (:859-866). A netherite furnace is energy tier 2, so it runs
# all six. The FE comes from a generator furnace beside it through the ENERGY capability,
# moved at level_tick_post (a block entity is out of the world during its own tick).
FZ=-4
FX2=0
FGX=1
FPX=8
ctl command "execute in minecraft:the_end run setblock $FX2 64 $FZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $FGX 64 $FZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $FPX 64 $FZ ironfurnaces:netherite_furnace" >/dev/null
ctl wait 6
# The factory augment into BLUE through the real menu.
open_settings_gui $FX2 64 $FZ
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory"
ctl wait 4
expect $FX2 64 $FZ "blue=ironfurnaces:augment_factory:1"
ctl close >/dev/null 2>&1 || true
ctl wait 4
# The generator furnace beside it: generator augment in BLUE, coal in slot 6.
open_settings_gui $FGX 64 $FZ
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator"
ctl wait 4
expect $FGX 64 $FZ "blue=ironfurnaces:augment_generator:1"
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# Phase A: with no factory inputs the FE has nowhere to go but the buffer: it must rise.
# Eight coal, not one: one coal is exactly 32,000 RF of burn units, which a netherite
# generator (1,000 RF/tick) spends in 32 ticks - it ran out before the first read and the
# first attempt read a flat 32000 -> 32000 (run 50060742908).
ctl wait 30
FACT_A1=$(info $FX2 64 $FZ)
E_A1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$FACT_A1")
ctl wait 30
FACT_A2=$(info $FX2 64 $FZ)
E_A2=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$FACT_A2")
echo "  factory charged from the generator beside it: energy $E_A1 -> $E_A2"
case "$E_A1$E_A2" in ''|*[!0-9]*) fail "a factory energy read was not parsed: '$E_A1' -> '$E_A2'" ;; esac
[ "$E_A1" -gt 0 ] || fail "the factory furnace received no energy from the generator beside it: $FACT_A1"
[ "$E_A2" -gt "$E_A1" ] || fail "the factory furnace's energy did not rise: $E_A1 -> $E_A2"
# Phase B: six raw iron, one per factory input (307..312), through the real menu: carry the
# stack and right-click each slot (a right click places one item).
open_settings_gui $FX2 64 $FZ
ctl give minecraft:raw_iron 6 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
for slot in 307 308 309 310 311 312; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot right-click the factory input $slot"
    ctl wait 2
done
ctl wait 4
FACT_FILL=$(info $FX2 64 $FZ)
FACT_IN=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$FACT_FILL")
IN_FILLED=$(tr ',' '\n' <<<"$FACT_IN" | grep -c '^minecraft:raw_iron:1$' || true)
echo "  factory inputs after the fill: $IN_FILLED/6 raw iron; energy=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$FACT_FILL")"
# Not asserted here: a netherite factory cooks in 5 ticks, so a slot can already be
# empty again by the read. The six one-ingot-per-slot outputs below are the assertion.
ctl close >/dev/null 2>&1 || true
# The plain netherite furnace beside it: one raw iron and one coal finish exactly one ingot.
ctl container $FPX 64 $FZ minecraft:raw_iron 1 >/dev/null
ctl container $FPX 64 $FZ minecraft:coal 1 >/dev/null
ctl wait 30
FACT_DONE=$(info $FX2 64 $FZ)
PLAIN_FACT=$(info $FPX 64 $FZ)
FACT_OUT=$(sed -E 's/.* factory_out=([^ ]+).*/\1/' <<<"$FACT_DONE")
FACT_IN_LEFT=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$FACT_DONE")
OUT_COUNT=$(tr ',' '\n' <<<"$FACT_OUT" | grep -c '^minecraft:iron_ingot:1$' || true)
IN_LEFT=$(tr ',' '\n' <<<"$FACT_IN_LEFT" | grep -c '^none$' || true)
echo "  factory after 30 ticks: $FACT_DONE"
echo "  plain furnace beside it: $PLAIN_FACT"
echo "  factory ingots: $OUT_COUNT/6, inputs left: $IN_LEFT/6 empty"
case "$PLAIN_FACT" in
    *"output=minecraft:iron_ingot:1"*) ;;
    *) fail "the plain netherite furnace did not finish its one ingot: $PLAIN_FACT" ;;
esac
if [ "$SELFTEST" = factory-augment ]; then
    # Inverted: demand that the factory did NOT make six ingots. While the factory works
    # that demand is false and this leg fails (EXIT:1, as an inverted leg must). If the
    # factory rule regressed the demand would hold and the leg would deliberately PASS
    # (exit 0): the hosted inverted job then goes red instead of accepting a broken product.
    marker='(selftest: must fail)'
    if [ "$OUT_COUNT" = 6 ]; then
        fail "SELFTEST factory-augment: the inverted demand (not six ingots) is false because the factory works; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the factory made no six ingots, so the real assertion cannot fail"
    exit 0
fi
[ "$OUT_COUNT" = 6 ] || fail "the factory made $OUT_COUNT ingots, want 6: $FACT_DONE"
[ "$IN_LEFT" = 6 ] || fail "the factory left $IN_LEFT inputs empty, want 6: $FACT_DONE"
echo "  six parallel factory slots each finished their own ingot while the plain furnace finished one"

echo "== the factory's two- and four-slot ranges by energy tier (0.2.25) =="
# `start`/`size` (`BlockIronFurnaceTileBase.java:845-846`) index FACTORY_INPUT: energy
# tier 0 runs two slots (9,10), tier 1 four (8..11) and tier 2 all six. A gold furnace is
# energy tier 1 with a 200,000 FE buffer (`Tier::energy_capacity`, Config.java:172-174), so
# its 307/312 are outside the range: the menu refuses them and the tick never cooks them.
# A netherite furnace (tier 2) on the same fill cooks all six.
FTZ=-10
GOLDF=0
GENF=1
NETHF=2
ctl command "execute in minecraft:the_end run setblock $GOLDF 64 $FTZ ironfurnaces:gold_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $GENF 64 $FTZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $NETHF 64 $FTZ ironfurnaces:netherite_furnace" >/dev/null
ctl wait 6
for p in "$GOLDF"; do
    open_settings_gui $p 64 $FTZ
    ctl give ironfurnaces:augment_factory 1 >/dev/null
    ctl wait 4
    INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
    case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot" ;; esac
    ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
    ctl wait 4
    ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory"
    ctl wait 4
    expect $p 64 $FTZ "blue=ironfurnaces:augment_factory:1"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4
done
# The generator furnace between them charges both factories.
open_settings_gui $GENF 64 $FTZ
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator"
ctl wait 4
expect $GENF 64 $FTZ "blue=ironfurnaces:augment_generator:1"
# Thirty-two coal: the gold furnace alone needs 200 ticks of generation to reach its cap.
ctl give minecraft:coal 32 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# The FE gate: the gold furnace holds exactly its 200,000 FE and no more.
ctl wait 120
CHARGE1=$(info $GOLDF 64 $FTZ)
E1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CHARGE1")
ctl wait 120
CHARGE2=$(info $GOLDF 64 $FTZ)
E2=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CHARGE2")
ctl wait 60
CHARGE3=$(info $GOLDF 64 $FTZ)
E3=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CHARGE3")
echo "  gold factory charged: energy $E1 -> $E2 -> $E3 (capacity 200000)"
case "$E1$E2$E3" in ''|*[!0-9]*) fail "a gold energy read was not parsed: '$E1' '$E2' '$E3'" ;; esac
[ "$E1" -gt 0 ] || fail "the gold furnace received no energy from the generator beside it: $CHARGE1"
[ "$E2" = 200000 ] || fail "the gold furnace holds $E2 FE after charging, want its 200,000 capacity"
[ "$E3" = 200000 ] || fail "the gold furnace's FE rose past its 200,000 capacity: $E2 -> $E3"
# The netherite factory is set up only after the gold is full: a tier-2 factory pulls
# into its 1,000,000 FE buffer first when both are empty, and the gold would starve.
open_settings_gui $NETHF 64 $FTZ
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory"
ctl wait 4
expect $NETHF 64 $FTZ "blue=ironfurnaces:augment_factory:1"
ctl close >/dev/null 2>&1 || true
ctl wait 60
# One raw iron into every factory input of the gold furnace, through the real menu: 307 and
# 312 are outside its range, so the slot rule refuses them and the two items stay carried.
open_settings_gui $GOLDF 64 $FTZ
ctl give minecraft:raw_iron 6 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
for slot in 307 308 309 310 311 312; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot right-click the factory input $slot"
    ctl wait 2
done
EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == null and .slot < 300)][0].slot // empty')
ctl click-slot "$EMPTY_SLOT" >/dev/null || fail "cannot park the carried raw iron"
ctl wait 2
ctl close >/dev/null 2>&1 || true
GOLD_INFO=$(info $GOLDF 64 $FTZ)
GOLD_IN=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$GOLD_INFO")
GOLD_PROG=$(sed -E 's/.* factory_progress=([^ ]+).*/\1/' <<<"$GOLD_INFO")
GOLD_COOKING=$(tr ',' '\n' <<<"$GOLD_PROG" | awk -F/ '$1 > 0' | wc -l | tr -d ' ')
P0=$(cut -d, -f1 <<<"$GOLD_PROG")
P5=$(cut -d, -f6 <<<"$GOLD_PROG")
echo "  gold factory inputs: $GOLD_IN"
echo "  gold factory progress: $GOLD_PROG (cooking $GOLD_COOKING/6; slot 7: $P0, slot 12: $P5)"
[ "$GOLD_IN" = "none,minecraft:raw_iron:1,minecraft:raw_iron:1,minecraft:raw_iron:1,minecraft:raw_iron:1,none" ] \
    || fail "the gold factory's inputs are not one raw iron in slots 8..11 with 7/12 refused: $GOLD_IN"
[ "$GOLD_COOKING" = 4 ] || fail "the gold factory cooks $GOLD_COOKING slots, want exactly 4 (slots 8..11): $GOLD_PROG"
[ "$P0" = "0/0" ] || fail "slot 7 of the gold factory reads $P0, want 0/0 (outside its range)"
[ "$P5" = "0/0" ] || fail "slot 12 of the gold factory reads $P5, want 0/0 (outside its range)"
# The differential: the same six fills on a netherite furnace (tier 2) cook all six.
open_settings_gui $NETHF 64 $FTZ
ctl give minecraft:raw_iron 6 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
for slot in 307 308 309 310 311 312; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot right-click the factory input $slot"
    ctl wait 2
done
ctl close >/dev/null 2>&1 || true
ctl wait 30
NETH_INFO=$(info $NETHF 64 $FTZ)
NETH_OUT=$(sed -E 's/.* factory_out=([^ ]+).*/\1/' <<<"$NETH_INFO")
NETH_COUNT=$(tr ',' '\n' <<<"$NETH_OUT" | grep -c '^minecraft:iron_ingot:1$' || true)
echo "  netherite factory outputs: $NETH_COUNT/6 ingots"
if [ "$SELFTEST" = factory-tier ]; then
    # Inverted: demand that the gold furnace cooked all six. While the tier range works
    # that demand is false and this leg fails (EXIT:1, as an inverted leg must). If the
    # range regressed the demand would hold and the leg would deliberately PASS (exit 0),
    # turning the hosted inverted job red instead of accepting a broken product.
    if [ "$SELFTEST" = 1 ]; then
        marker='(selftest, must fail)'
    else
        marker='(selftest: must fail)'
    fi
    if [ "$GOLD_COOKING" = 4 ]; then
        fail "SELFTEST factory-tier: the inverted demand (six cooking slots) is false because the tier range works; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the gold factory cooked $GOLD_COOKING slots, so the six-slot demand cannot fail"
    exit 0
fi
[ "$NETH_COUNT" = 6 ] || fail "the netherite factory made $NETH_COUNT ingots from the same six fills, want 6: $NETH_INFO"

echo "== the two-slot factory range at energy tier 0 (copper) =="
# `start`/`size` (`BlockIronFurnaceTileBase.java:845-846`) over FACTORY_INPUT: energy tier 0
# runs indexes 2..4 - factory inputs 9 and 10 (menu slots 309, 310). A copper furnace is
# energy tier 0 with an 80,000 FE buffer (`Tier::energy_capacity`, Config.java:168-170,
# :182-186), so its 307/308/311/312 are outside the range: the menu refuses them and the
# tick never cooks them. The gold leg above proved tier 1; this one proves the bottom tier.
T0Z=-12
COPF=16
GEN0F=17
CTRLF=18
ctl command "execute in minecraft:the_end run setblock $COPF 64 $T0Z ironfurnaces:copper_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $GEN0F 64 $T0Z ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $CTRLF 64 $T0Z ironfurnaces:copper_furnace" >/dev/null
ctl wait 6
put_in_menu $COPF 64 $T0Z ironfurnaces:augment_factory 305
expect $COPF 64 $T0Z "blue=ironfurnaces:augment_factory:1"
put_in_menu $GEN0F 64 $T0Z ironfurnaces:augment_generator 305
expect $GEN0F 64 $T0Z "blue=ironfurnaces:augment_generator:1"
# The generator's fuel: coal into its own slot 6 (menu 306).
open_settings_gui $GEN0F 64 $T0Z
ctl command "clear @s minecraft:coal" >/dev/null 2>&1 || true
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# The charge gate: the copper furnace holds exactly its 80,000 FE cap and no more.
ctl wait 120
CH0_1=$(info $COPF 64 $T0Z)
T0E1=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CH0_1")
ctl wait 40
CH0_2=$(info $COPF 64 $T0Z)
T0E2=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CH0_2")
echo "  copper factory charged: energy $T0E1 -> $T0E2 (capacity 80000)"
case "$T0E1$T0E2" in ''|*[!0-9]*) fail "a copper energy read was not parsed: '$T0E1' '$T0E2'" ;; esac
[ "$T0E1" -gt 0 ] || fail "the copper furnace received no energy from the generator beside it: $CH0_1"
[ "$T0E2" = 80000 ] || fail "the copper furnace holds $T0E2 FE, want its 80,000 capacity"
# One raw iron into each of 307..312 through the real menu: only 309/310 may stick.
open_settings_gui $COPF 64 $T0Z
ctl command "clear @s minecraft:raw_iron" >/dev/null 2>&1 || true
ctl give minecraft:raw_iron 6 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
for slot in 307 308 309 310 311 312; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot right-click the factory input $slot"
    ctl wait 2
done
EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == null and .slot < 300)][0].slot // empty')
ctl click-slot "$EMPTY_SLOT" >/dev/null || fail "cannot park the carried raw iron"
ctl wait 2
ctl close >/dev/null 2>&1 || true
COPPER_INFO=$(info $COPF 64 $T0Z)
COPPER_IN=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$COPPER_INFO")
COPPER_PROG=$(sed -E 's/.* factory_progress=([^ ]+).*/\1/' <<<"$COPPER_INFO")
COPPER_ACTIVE=$(tr ',' '\n' <<<"$COPPER_PROG" | grep -vc '^0/0$' || true)
C0=$(cut -d, -f1 <<<"$COPPER_PROG")
C1=$(cut -d, -f2 <<<"$COPPER_PROG")
C2=$(cut -d, -f3 <<<"$COPPER_PROG")
C3=$(cut -d, -f4 <<<"$COPPER_PROG")
C4=$(cut -d, -f5 <<<"$COPPER_PROG")
C5=$(cut -d, -f6 <<<"$COPPER_PROG")
echo "  copper factory inputs: $COPPER_IN"
echo "  copper factory progress: $COPPER_PROG (active $COPPER_ACTIVE/6; slots 7/8/11/12: $C0 $C1 $C4 $C5)"
if [ "$SELFTEST" = factory-tier-0 ]; then
    # Inverted: demand that the copper furnace did NOT cook exactly two slots. While the
    # tier range works that demand is false and this leg fails (EXIT:1, as an inverted leg
    # must). If the range regressed (none or all six) the demand would hold and the leg
    # would deliberately PASS (exit 0), turning the hosted inverted job red instead of
    # accepting a broken product.
    if [ "$SELFTEST" = 1 ]; then
        marker='(selftest, must fail)'
    else
        marker='(selftest: must fail)'
    fi
    if [ "$COPPER_ACTIVE" != 2 ]; then
        echo "PASS(selftest): the copper factory cooked $COPPER_ACTIVE slots, so the two-slot demand cannot fail"
        exit 0
    fi
    fail "SELFTEST factory-tier-0: the inverted demand (not two cooking slots) is false because the tier range works; the leg fails as required $marker"
fi
[ "$COPPER_IN" = "none,none,minecraft:raw_iron:1,minecraft:raw_iron:1,none,none" ] \
    || fail "the copper factory's inputs are not one raw iron in slots 9/10 with 7/8/11/12 refused: $COPPER_IN"
[ "$COPPER_ACTIVE" = 2 ] || fail "the copper factory shows $COPPER_ACTIVE active slots, want exactly 2 (slots 9/10): $COPPER_PROG"
[ "$C2" != "0/0" ] || fail "factory input 9 did not start: $COPPER_PROG"
[ "$C3" != "0/0" ] || fail "factory input 10 did not start: $COPPER_PROG"
for pair in "$C0" "$C1" "$C4" "$C5"; do
    [ "$pair" = "0/0" ] || fail "an out-of-range slot reads '$pair', want 0/0: $COPPER_PROG"
done
# The no-augment control: the same copper furnace without the factory augment. Its 309/310
# still accept raw iron (that rule is the tier's range, not the augment), but the furnace
# branch never cooks the factory slots and it pulls no FE: progress stays 0/0, output none.
open_settings_gui $CTRLF 64 $T0Z
ctl command "clear @s minecraft:raw_iron" >/dev/null 2>&1 || true
ctl give minecraft:raw_iron 2 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot (control)" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up (control)"
ctl wait 4
for slot in 309 310; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot right-click the factory input $slot on the control"
    ctl wait 2
done
ctl close >/dev/null 2>&1 || true
CTRL_INFO=$(info $CTRLF 64 $T0Z)
CTRL_PROG=$(sed -E 's/.* factory_progress=([^ ]+).*/\1/' <<<"$CTRL_INFO")
CTRL_OUT=$(sed -E 's/.* factory_out=([^ ]+).*/\1/' <<<"$CTRL_INFO")
CTRL_ENERGY=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CTRL_INFO")
CTRL_ACTIVE=$(tr ',' '\n' <<<"$CTRL_PROG" | grep -vc '^0/0$' || true)
echo "  no-augment control: $CTRL_INFO"
[ "$CTRL_ACTIVE" = 0 ] || fail "the no-augment copper furnace cooked $CTRL_ACTIVE factory slots: $CTRL_PROG"
[ "$CTRL_OUT" = "none,none,none,none,none,none" ] || fail "the no-augment copper furnace produced factory output: $CTRL_OUT"
[ "$CTRL_ENERGY" = 0 ] || fail "the no-augment copper furnace pulled energy: $CTRL_ENERGY FE"
echo "  the tier-0 range cooked exactly slots 9/10 while the no-augment control raised nothing"

echo "== the comparator counts the factory slots in factory mode (0.2.23) =="
# `getComparatorInputOverride` (BlockIronFurnaceBase.java:305-343): while the factory
# augment is in BLUE the slot list is the tier's active factory inputs and outputs
# (netherite: twelve slots), so one full input reads floor(14/12) + 1 = 2, while the
# same stack in a furnace-mode furnace reads the three furnace slots: floor(14/3) + 1 = 5.
FCZ=-3
ctl command "execute in minecraft:the_end run fill -2 99 -1 20 99 $FCZ minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -2 100 -2 20 100 $FCZ minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock 0 100 $FCZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock 4 100 $FCZ ironfurnaces:netherite_furnace" >/dev/null
ctl wait 6
# The factory augment into BLUE through the real menu, then a full stack into factory
# input 7 (menu slot 307).
open_settings_gui 0 100 $FCZ
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory"
ctl wait 4
expect 0 100 $FCZ "blue=ironfurnaces:augment_factory:1"
ctl give minecraft:raw_iron 64 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
ctl click-slot 307 >/dev/null || fail "cannot click the factory input 307"
ctl wait 4
ctl close >/dev/null 2>&1 || true
ctl wait 4
# The same full stack in a furnace-mode netherite furnace's input (the differential).
ctl container 4 100 $FCZ minecraft:raw_iron 64 >/dev/null
say "ironfurnaces redstone 0 100 $FCZ 3" >/dev/null
say "ironfurnaces redstone 4 100 $FCZ 3" >/dev/null
ctl wait 8
FACTORY_INFO=$(info 0 100 $FCZ)
FURNACE_INFO=$(info 4 100 $FCZ)
echo "  factory furnace with a full input: $FACTORY_INFO"
echo "  furnace-mode furnace with the same stack: $FURNACE_INFO"
case "$FACTORY_INFO" in
    *"factory_in=minecraft:raw_iron:64"*) ;;
    *) fail "the factory input did not take the full stack: $FACTORY_INFO" ;;
esac
case "$FURNACE_INFO" in
    *"input=minecraft:raw_iron:64"*) ;;
    *) fail "the furnace-mode input did not take the full stack: $FURNACE_INFO" ;;
esac
for fx in 0 4; do
    ctl command "execute in minecraft:the_end run setblock $((fx + 1)) 100 $FCZ minecraft:comparator[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((fx + 2)) 100 $FCZ minecraft:redstone_wire" >/dev/null
done
ctl wait 40
FACTORY_COMP=$(wire_power 2 100 $FCZ)
FURNACE_COMP=$(wire_power 6 100 $FCZ)
echo "  wire power: factory-mode=$FACTORY_COMP (want 2) furnace-mode=$FURNACE_COMP (want 5)"
case "$FACTORY_COMP$FURNACE_COMP" in ''|*[!0-9]*) fail "a comparator wire was not parsed: '$FACTORY_COMP' / '$FURNACE_COMP'" ;; esac
if [ "$SELFTEST" = factory-comparator ]; then
    # Inverted: demand the furnace slots' 5 from the factory furnace. While the factory
    # slot set is counted that demand is false, so this leg FAILS (EXIT:1) as an inverted
    # leg must. If the factory rule regressed to the furnace slots the demand would hold
    # and the leg would deliberately PASS (exit 0): the hosted inverted job then goes red
    # instead of accepting a broken product.
    # SELFTEST=1 now routes to the newest inversion (auto-split); a family one is named
    # and prints "(selftest: must fail)".
    marker='(selftest: must fail)'
    if [ "$FACTORY_COMP" = 5 ]; then
        echo "PASS(selftest): the factory comparator read the furnace slots' 5, so the real assertion cannot fail"
        exit 0
    fi
    fail "SELFTEST factory-comparator: the inverted demand (the furnace slots' 5) is false because the factory works; the leg fails as required $marker"
fi
[ "$FACTORY_COMP" = 2 ] || fail "the factory-mode comparator read $FACTORY_COMP, want 2 (twelve slots, one full)"
[ "$FURNACE_COMP" = 5 ] || fail "the furnace-mode comparator on the same stack read $FURNACE_COMP, want 5"
echo "  the factory's twelve slots read 2 where the furnace's three read 5 on the same stack"

echo "== the mode-3 comparator slot set at energy tier 0 (copper factory) =="
# The 0.2.23 leg proved the factory comparator on netherite (energy tier 2, twelve slots),
# where the fixed set and the jar's unbraced furnace line coincide: one full input reads 2
# either way. At energy tier 0 the set is four slots (inputs 9/10 and outputs 15/16), so one
# full input reads floor(14/4) + 1 = 4; the jar's unbraced line (slots 1 and 2 added in every
# mode) would count six and read floor(14/6) + 1 = 3, and the furnace-mode copper reads
# floor(14/3) + 1 = 5. This row reuses the 0.2.23 leg's stone floor at y=99 and its cleared
# y=100 (the comparator row above).
FC0Z=-3
CFX=8
CPX=12
ctl command "execute in minecraft:the_end run setblock $CFX 100 $FC0Z ironfurnaces:copper_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $CPX 100 $FC0Z ironfurnaces:copper_furnace" >/dev/null
ctl wait 6
# The factory augment into BLUE through the real menu, then a full stack into factory
# input 309 (index 2 - the first slot the tier-0 range cooks).
open_settings_gui $CFX 100 $FC0Z
ctl command "clear @s ironfurnaces:augment_factory" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot (tier 0)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up (tier 0)"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory (tier 0)"
ctl wait 4
expect $CFX 100 $FC0Z "blue=ironfurnaces:augment_factory:1"
ctl command "clear @s minecraft:raw_iron" >/dev/null 2>&1 || true
ctl give minecraft:raw_iron 64 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot (tier 0)" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up (tier 0)"
ctl wait 4
ctl click-slot 309 >/dev/null || fail "cannot click the factory input 309"
ctl wait 4
ctl close >/dev/null 2>&1 || true
ctl wait 4
# The furnace-mode differential: the same full stack in the copper furnace's input (slot 0).
ctl container $CPX 100 $FC0Z minecraft:raw_iron 64 >/dev/null
say "ironfurnaces redstone $CFX 100 $FC0Z 3" >/dev/null
say "ironfurnaces redstone $CPX 100 $FC0Z 3" >/dev/null
ctl wait 8
TIER0_INFO=$(info $CFX 100 $FC0Z)
TIER0_PLAIN=$(info $CPX 100 $FC0Z)
echo "  tier-0 factory furnace with a full input: $TIER0_INFO"
echo "  tier-0 furnace-mode furnace with the same stack: $TIER0_PLAIN"
case "$TIER0_INFO" in
    *"factory_in=none,none,minecraft:raw_iron:64,none,none,none"*) ;;
    *) fail "the tier-0 factory input 309 did not take the full stack: $TIER0_INFO" ;;
esac
case "$TIER0_PLAIN" in
    *"input=minecraft:raw_iron:64"*) ;;
    *) fail "the tier-0 furnace-mode input did not take the full stack: $TIER0_PLAIN" ;;
esac
for fx in $CFX $CPX; do
    ctl command "execute in minecraft:the_end run setblock $((fx + 1)) 100 $FC0Z minecraft:comparator[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((fx + 2)) 100 $FC0Z minecraft:redstone_wire" >/dev/null
done
ctl wait 40
TIER0_COMP=$(wire_power $((CFX + 2)) 100 $FC0Z)
TIER0_PLAIN_COMP=$(wire_power $((CPX + 2)) 100 $FC0Z)
echo "  wire power: tier-0 factory=$TIER0_COMP (want 4) furnace-mode=$TIER0_PLAIN_COMP (want 5)"
case "$TIER0_COMP$TIER0_PLAIN_COMP" in ''|*[!0-9]*) fail "a tier-0 comparator wire was not parsed: '$TIER0_COMP' / '$TIER0_PLAIN_COMP'" ;; esac
if [ "$SELFTEST" = factory-comparator-tier ]; then
    # Inverted: demand the factory furnace did NOT read its four-slot value 4. While the
    # tier-0 set works that demand is false and this leg fails (EXIT:1, as an inverted leg
    # must). If the set regressed (the jar's six slots read 3, or the furnace's three read 5)
    # the demand would hold and the leg would deliberately PASS (exit 0), turning the hosted
    # inverted job red instead of accepting a broken product. SELFTEST=1 routes to the
    # newest inversion (the generator-mode comparator).
    marker='(selftest: must fail)'
    if [ "$TIER0_COMP" != 4 ]; then
        echo "PASS(selftest): the tier-0 factory comparator read $TIER0_COMP, so the 4 demand cannot fail"
        exit 0
    fi
    fail "SELFTEST factory-comparator-tier: the inverted demand (not 4) is false because the tier-0 factory set works; the leg fails as required $marker"
fi
[ "$TIER0_COMP" = 4 ] || fail "the tier-0 factory-mode comparator read $TIER0_COMP, want 4 (four slots, one full)"
[ "$TIER0_PLAIN_COMP" = 5 ] || fail "the tier-0 furnace-mode comparator read $TIER0_PLAIN_COMP, want 5"
echo "  the tier-0 factory's four slots read 4 where the furnace's three read 5 on the same stack"

echo "== the generator-mode comparator mirrors the FE buffer, not the container =="
# The port's generator branch publishes the energy handler's signal through the settings gate
# (`src/support.rs` publish_strength; the pin's `EnergyHandler::comparator_signal`:
# 1 + floor(14 * amount / capacity), 0 empty). It is NOT the container's fullness: the jar's own
# `getComparatorInputOverride` (BlockIronFurnaceBase.java:305-343) counts the container slots
# [1, 2, 6] in generator mode (the unbraced furnace line plus slot 6), so the port's energy
# answer is a recorded deviation (notes.md). This leg proves the port's answer on an iron
# generator furnace (energy tier 0, 80,000 FE, 40 RF/t doubled to 80 by the speed augment):
# a full input stack with no FE reads 0 in mode 3 where the container path alone reads 5,
# the furnace charged to its cap reads 15 (the generator stops at 80,000 and stays), mode 0
# reads 0, and a plain furnace reads 0.
GZ=-8
GFX=0
GPX=4
# The floor under the comparator row AND the pocket the player stands in when the GUI
# opens (z+1..z+2): without it the player falls out of the menu's reach before a click.
ctl command "execute in minecraft:the_end run fill -2 99 $GZ 24 99 $(( GZ + 2 )) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -2 100 $GZ 24 100 $(( GZ + 2 )) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $GFX 100 $GZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $GPX 100 $GZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
# The generator augment into BLUE and the speed augment into GREEN through the real menu.
open_settings_gui $GFX 100 $GZ
ctl command "clear @s ironfurnaces:augment_generator" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot (generator comparator)" ;; esac
echo "  menu wells before the clicks: $(ctl screen | jq -c '[.slots[] | select(.slot >= 303 and .slot <= 306) | {slot, item}]')"
PICK=$(ctl click-slot "$INV_SLOT" 2>&1) || fail "cannot pick the generator augment up: $PICK"
echo "  pick reply: $PICK"
ctl wait 4
BLUE=$(ctl click-slot 305 2>&1) || fail "cannot click the blue augment slot for the generator: $BLUE"
echo "  blue click reply: $BLUE"
ctl wait 4
expect $GFX 100 $GZ "blue=ironfurnaces:augment_generator:1"
ctl command "clear @s ironfurnaces:augment_speed" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_speed 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_speed" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given speed augment is in no menu slot (generator comparator)" ;; esac
PICK=$(ctl click-slot "$INV_SLOT" 2>&1) || fail "cannot pick the speed augment up: $PICK"
echo "  pick reply: $PICK"
ctl wait 4
GREEN=$(ctl click-slot 304 2>&1) || fail "cannot click the green augment slot for the speed augment: $GREEN"
echo "  green click reply: $GREEN"
ctl wait 4
expect $GFX 100 $GZ "green=ironfurnaces:augment_speed:1"
ctl close >/dev/null 2>&1 || true
ctl wait 4
# A full input stack: the container path alone would read floor(14/3) + 1 = 5.
ctl container $GFX 100 $GZ minecraft:raw_iron 64 >/dev/null
say "ironfurnaces redstone $GFX 100 $GZ 3" >/dev/null
say "ironfurnaces redstone $GPX 100 $GZ 3" >/dev/null
ctl wait 8
for fx in $GFX $GPX; do
    ctl command "execute in minecraft:the_end run setblock $((fx + 1)) 100 $GZ minecraft:comparator[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((fx + 2)) 100 $GZ minecraft:redstone_wire" >/dev/null
done
ctl wait 40
GEN_EMPTY_INFO=$(info $GFX 100 $GZ)
GEN_EMPTY_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN_EMPTY_INFO")
GEN_EMPTY_COMP=$(wire_power 2 100 $GZ)
PLAIN_COMP=$(wire_power 6 100 $GZ)
echo "  generator furnace, full input, no FE: $GEN_EMPTY_INFO"
echo "  wire power: generator-empty=$GEN_EMPTY_COMP (want 0) plain-furnace=$PLAIN_COMP (want 0)"
case "$GEN_EMPTY_E$GEN_EMPTY_COMP$PLAIN_COMP" in ''|*[!0-9]*) fail "a generator-comparator read was not parsed: '$GEN_EMPTY_E' '$GEN_EMPTY_COMP' '$PLAIN_COMP'" ;; esac
case "$GEN_EMPTY_INFO" in
    *"input=minecraft:raw_iron:64"*) ;;
    *) fail "the generator furnace's input did not take the full stack: $GEN_EMPTY_INFO" ;;
esac
[ "$GEN_EMPTY_E" = 0 ] || fail "the generator furnace holds $GEN_EMPTY_E FE before any fuel, want 0"
[ "$GEN_EMPTY_COMP" = 0 ] || fail "the generator furnace with a full input and no FE read $GEN_EMPTY_COMP, want 0 (the container path reads 5)"
[ "$PLAIN_COMP" = 0 ] || fail "the plain furnace read $PLAIN_COMP, want 0"
# Coal into the generator's own fuel slot (menu 306): generation starts at 80 FE/t.
open_settings_gui $GFX 100 $GZ
ctl command "clear @s minecraft:coal" >/dev/null 2>&1 || true
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot (generator comparator)" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up (generator comparator)"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot (generator comparator)"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# The charge-to-cap wait: read the buffer every 100 ticks until the generator's own stop.
GEN_E=0
GEN_LINE=""
for round in $(seq 1 24); do
    ctl wait 100
    GEN_LINE=$(info $GFX 100 $GZ)
    GEN_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN_LINE")
    case "$GEN_E" in ''|*[!0-9]*) fail "a generator energy read was not parsed: '$GEN_E' from '$GEN_LINE'" ;; esac
    if [ "$GEN_E" = 80000 ]; then
        break
    fi
done
echo "  generator charged: $GEN_LINE"
[ "$GEN_E" = 80000 ] || fail "the generator holds $GEN_E FE after charging, want its 80,000 cap: $GEN_LINE"
ctl wait 40
GEN_CAP_LINE=$(info $GFX 100 $GZ)
GEN_CAP_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN_CAP_LINE")
echo "  generator 40 ticks later: $GEN_CAP_LINE"
[ "$GEN_CAP_E" = 80000 ] || fail "the generator rose past its 80,000 cap: 80000 -> $GEN_CAP_E"
GEN_COMP=$(wire_power 2 100 $GZ)
echo "  wire power at the cap in mode 3: $GEN_COMP (want 15)"
case "$GEN_COMP" in ''|*[!0-9]*) fail "the charged generator's wire power was not parsed: '$GEN_COMP'" ;; esac
if [ "$SELFTEST" = generator-comparator ]; then
    # Inverted: demand the charged generator's comparator did NOT read 15. While the
    # energy signal works that demand is false and this leg fails (EXIT:1, as an inverted
    # leg must). If the generator comparator regressed (the container's 5, or 0) the demand
    # would hold and the leg would deliberately PASS (exit 0), turning the hosted inverted
    # job red instead of accepting a broken product.
    if [ "$SELFTEST" = 1 ]; then
        marker='(selftest, must fail)'
    else
        marker='(selftest: must fail)'
    fi
    if [ "$GEN_COMP" != 15 ]; then
        echo "PASS(selftest): the charged generator comparator read $GEN_COMP, so the 15 demand cannot fail"
        exit 0
    fi
    fail "SELFTEST generator-comparator: the inverted demand (not 15) is false because the energy signal works; the leg fails as required $marker"
fi
[ "$GEN_COMP" = 15 ] || fail "the generator furnace at its 80,000 cap read wire power $GEN_COMP, want 15"
say "ironfurnaces redstone $GFX 100 $GZ 0" >/dev/null
ctl wait 8
MODE0_COMP=$(wire_power 2 100 $GZ)
echo "  wire power in mode 0: $MODE0_COMP (want 0)"
case "$MODE0_COMP" in ''|*[!0-9]*) fail "the mode-0 wire power was not parsed: '$MODE0_COMP'" ;; esac
[ "$MODE0_COMP" = 0 ] || fail "the generator furnace at its cap in mode 0 read $MODE0_COMP, want 0"
echo "  the generator's FE buffer read 15 through the comparator (0 in mode 0) while a plain furnace read 0"

echo "== the generator's FE moves into a neighbour and the source falls (energy transfer) =="
# The 0.2.25 factory charge legs watched only the factory's side: a generator beside it
# charged it to its cap. This leg watches the SOURCE. A generator furnace (iron, energy
# tier 0, 80,000 FE) is charged to its cap first with no factory augment anywhere, so
# nothing pulls yet; then an empty netherite factory furnace beside it gets its factory
# augment and starts pulling through the pin's energy capability. `move_energy`
# (horizon-mod-vocab/src/item/energy_capability.rs:72-95) takes the amount from the from
# handler and moves it once; from.extract and to.insert each carry their own limits
# (content/resource.rs move_once), and this port declares capacity as both limits on
# every face (src/support.rs energy_buffer), so the generator's stored FE is the
# effective source limit and the factory's capacity the receiving one. The factory's
# buffer must rise while the generator's falls; a lone factory with the same augment and
# no generator neighbour must stay at 0.
ETZ=2
EGX=0
EFX=1
ECX=10
ctl command "execute in minecraft:the_end run setblock $EGX 64 $ETZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $EFX 64 $ETZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $ECX 64 $ETZ ironfurnaces:netherite_furnace" >/dev/null
ctl wait 6
# The generator augment into BLUE, the speed augment into GREEN (80 RF/t) and coal into
# the generator's own fuel slot (306), all through the real menu.
open_settings_gui $EGX 64 $ETZ
ctl command "clear @s ironfurnaces:augment_generator" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot (energy transfer)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up (energy transfer)"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator (energy transfer)"
ctl wait 4
expect $EGX 64 $ETZ "blue=ironfurnaces:augment_generator:1"
ctl command "clear @s ironfurnaces:augment_speed" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_speed 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_speed" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given speed augment is in no menu slot (energy transfer)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the speed augment up (energy transfer)"
ctl wait 4
ctl click-slot 304 >/dev/null || fail "cannot click the green augment slot (energy transfer)"
ctl wait 4
expect $EGX 64 $ETZ "green=ironfurnaces:augment_speed:1"
ctl command "clear @s minecraft:coal" >/dev/null 2>&1 || true
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot (energy transfer)" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up (energy transfer)"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot (energy transfer)"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# Charge to the cap first: with no factory augment anywhere nothing pulls yet.
GEN_E=0
GEN_LINE=""
for round in $(seq 1 24); do
    ctl wait 100
    GEN_LINE=$(info $EGX 64 $ETZ)
    GEN_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN_LINE")
    case "$GEN_E" in ''|*[!0-9]*) fail "a generator energy read was not parsed: '$GEN_E' from '$GEN_LINE'" ;; esac
    if [ "$GEN_E" = 80000 ]; then
        break
    fi
done
echo "  generator charged before the factory: $GEN_LINE"
[ "$GEN_E" = 80000 ] || fail "the generator holds $GEN_E FE after charging, want its 80,000 cap: $GEN_LINE"
BEFORE_FAC=$(info $EFX 64 $ETZ)
BEFORE_FAC_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$BEFORE_FAC")
case "$BEFORE_FAC_E" in ''|*[!0-9]*) fail "the factory's energy before the pull was not parsed: '$BEFORE_FAC'" ;; esac
echo "  factory before its augment: $BEFORE_FAC"
[ "$BEFORE_FAC_E" = 0 ] || fail "the factory beside the charged generator holds $BEFORE_FAC_E FE before its factory augment, want 0"
# Now the factory augment: the factory starts pulling every tick.
open_settings_gui $EFX 64 $ETZ
ctl command "clear @s ironfurnaces:augment_factory" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot (energy transfer)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up (energy transfer)"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory (energy transfer)"
ctl wait 4
expect $EFX 64 $ETZ "blue=ironfurnaces:augment_factory:1"
ctl close >/dev/null 2>&1 || true
ctl wait 40
AFTER_FAC=$(info $EFX 64 $ETZ)
AFTER_FAC_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$AFTER_FAC")
AFTER_GEN=$(info $EGX 64 $ETZ)
AFTER_GEN_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$AFTER_GEN")
echo "  factory after the pull: $AFTER_FAC"
echo "  generator after the pull: $AFTER_GEN"
case "$AFTER_FAC_E$AFTER_GEN_E" in ''|*[!0-9]*) fail "an energy read after the pull was not parsed: '$AFTER_FAC_E' '$AFTER_GEN_E'" ;; esac
if [ "$SELFTEST" = energy-transfer ]; then
    # Inverted: demand the factory's buffer did NOT rise. While the transfer works that
    # demand is false and this leg fails (EXIT:1, as an inverted leg must). If the transfer
    # regressed (no pull) the demand would hold and the leg would deliberately PASS (exit
    # 0), turning the hosted inverted job red instead of accepting a broken product.
    marker='(selftest: must fail)'
    if [ "$AFTER_FAC_E" -gt 0 ]; then
        fail "SELFTEST energy-transfer: the inverted demand (no rise) is false because the transfer works; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the factory rose nothing, so the real assertion cannot fail"
    exit 0
fi
[ "$AFTER_FAC_E" -gt 0 ] || fail "the factory beside the charged generator holds $AFTER_FAC_E FE after its augment, want a rise from 0: $AFTER_FAC"
[ "$AFTER_GEN_E" -lt 80000 ] || fail "the generator still holds $AFTER_GEN_E FE after the factory pulled, want a fall from 80,000: $AFTER_GEN"
ctl wait 40
LATER_FAC=$(info $EFX 64 $ETZ)
LATER_FAC_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$LATER_FAC")
case "$LATER_FAC_E" in ''|*[!0-9]*) fail "the factory's later energy was not parsed: '$LATER_FAC'" ;; esac
echo "  factory 40 ticks later: $LATER_FAC"
[ "$LATER_FAC_E" -gt "$AFTER_FAC_E" ] || fail "the factory's FE did not keep rising: $AFTER_FAC_E -> $LATER_FAC_E"
# The control: the same augment on a factory with no generator beside it.
open_settings_gui $ECX 64 $ETZ
ctl command "clear @s ironfurnaces:augment_factory" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot (control)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up (control)"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the control factory"
ctl wait 4
expect $ECX 64 $ETZ "blue=ironfurnaces:augment_factory:1"
ctl close >/dev/null 2>&1 || true
ctl wait 40
CTRL_LINE=$(info $ECX 64 $ETZ)
CTRL_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$CTRL_LINE")
echo "  lone factory with the same augment: $CTRL_LINE"
case "$CTRL_E" in ''|*[!0-9]*) fail "the lone factory's energy was not parsed: '$CTRL_LINE'" ;; esac
[ "$CTRL_E" = 0 ] || fail "the lone factory pulled $CTRL_E FE with no generator beside it"
echo "  the generator fell from 80000 to $AFTER_GEN_E as the factory rose 0 -> $AFTER_FAC_E -> $LATER_FAC_E; the lone factory stayed 0"

echo "== the generator pushes FE into the furnace below it (0.2.26) =="
# The jar's generator branch calls `energyOut()` every tick (:988): min(maxExtract, energy) is
# offered to every neighbour whose handler can receive and is not full (:1216-1244). The port
# keeps the jar's default energy-out face (DOWN: placeConfig() writes DOWN=2, :2150-2161; the
# per-face settings GUI is not carried). A plain furnace below declares the same block_energy
# buffer on its tier, and no factory augment exists in this scene, so nothing pulls. The
# receiver is placed only after the generator is charged (a receiver below would drain the
# buffer every tick and the charge would never reach the cap), and today it then stays at 0.
PUZ=0
PGX=22
ctl command "execute in minecraft:the_end run setblock $PGX 63 $PUZ minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $PGX 64 $PUZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
open_settings_gui $PGX 64 $PUZ
ctl command "clear @s ironfurnaces:augment_generator" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot (generator push)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up (generator push)"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator (generator push)"
ctl wait 4
expect $PGX 64 $PUZ "blue=ironfurnaces:augment_generator:1"
ctl command "clear @s ironfurnaces:augment_speed" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_speed 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_speed" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given speed augment is in no menu slot (generator push)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the speed augment up (generator push)"
ctl wait 4
ctl click-slot 304 >/dev/null || fail "cannot click the green augment slot (generator push)"
ctl wait 4
expect $PGX 64 $PUZ "green=ironfurnaces:augment_speed:1"
ctl command "clear @s minecraft:coal" >/dev/null 2>&1 || true
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot (generator push)" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up (generator push)"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot (generator push)"
ctl wait 4
ctl close >/dev/null 2>&1 || true
# Charge the generator to its cap first: with the stone floor below, nothing can receive.
PUSH_GEN=0
PUSH_LINE=""
for round in $(seq 1 24); do
    ctl wait 100
    PUSH_LINE=$(info $PGX 64 $PUZ)
    PUSH_GEN=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$PUSH_LINE")
    case "$PUSH_GEN" in ''|*[!0-9]*) fail "a generator energy read was not parsed: '$PUSH_GEN' from '$PUSH_LINE'" ;; esac
    if [ "$PUSH_GEN" = 80000 ]; then
        break
    fi
done
echo "  generator charged before the push: $PUSH_LINE"
[ "$PUSH_GEN" = 80000 ] || fail "the generator holds $PUSH_GEN FE after charging, want its 80,000 cap: $PUSH_LINE"
# Now the receiver: a plain furnace below the charged generator.
ctl command "execute in minecraft:the_end run setblock $PGX 63 $PUZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 20
PLAIN_AFTER=$(info $PGX 63 $PUZ)
PLAIN_AFTER_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$PLAIN_AFTER")
GEN_AFTER=$(info $PGX 64 $PUZ)
GEN_AFTER_E=$(sed -E 's/.* energy=([0-9]+).*/\1/' <<<"$GEN_AFTER")
case "$PLAIN_AFTER_E$GEN_AFTER_E" in ''|*[!0-9]*) fail "an energy read after the push was not parsed: '$PLAIN_AFTER_E' '$GEN_AFTER_E'" ;; esac
echo "  plain furnace below after 20 ticks: $PLAIN_AFTER"
echo "  generator after the push: $GEN_AFTER"
if [ "$SELFTEST" = generator-push ]; then
    # Inverted: demand the neighbour received nothing. While the push works that demand is
    # false and this leg fails (EXIT:1, as an inverted leg must). If the push regressed the
    # demand would hold and the leg would deliberately PASS (exit 0), turning the hosted
    # inverted job red instead of accepting a broken product.
    marker='(selftest, must fail)'
    if [ "$PLAIN_AFTER_E" -gt 0 ]; then
        fail "SELFTEST generator-push: the inverted demand (no FE in the neighbour) is false because the push works; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the neighbour received nothing, so the real assertion cannot fail"
    exit 0
fi
[ "$PLAIN_AFTER_E" -gt 0 ] || fail "the plain furnace below the charged generator holds $PLAIN_AFTER_E FE after 20 ticks, want a rise from 0 (the generator pushes): $PLAIN_AFTER"
[ "$GEN_AFTER_E" -lt 80000 ] || fail "the generator still holds $GEN_AFTER_E FE after pushing, want a fall from 80,000: $GEN_AFTER"
echo "  the generator fell from 80000 to $GEN_AFTER_E as the plain furnace below rose 0 -> $PLAIN_AFTER_E"

echo "== the type block state follows the RED augment (0.2.27) =="
# The jar derives the TYPE property from slot 3 in every branch, every 24 ticks
# (`getStateType()` BlockIronFurnaceTileBase.java:1642-1651; the writes at :333-335 furnace,
# :897-899 factory, :1008-1010 generator and :1156-1158 its second place): smoking -> 1,
# blasting -> 2, anything else -> 0, and the blockstate selects the smoke/blast models from
# it. The port syncs it every tick: `set_block_property` writes only a changed value (the
# pin's contract), which is exactly the guard the jar's 24-tick write exists for. The read is
# `ctl block`'s state text, so the gate also proves the declared property reaches ctl.
type_state() { # X Y Z -> the blockstate text
    ctl block "$1" "$2" "$3" | jq -r '.block.state // empty'
}
type_value() { # STATE-TEXT -> the parsed type value
    sed -nE 's/.*type=([0-9]+).*/\1/p' <<<"$1"
}
TTX=-6
TTZ=1
ctl command "execute in minecraft:the_end run setblock $TTX 64 $TTZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
TYPE_STATE0=$(type_state $TTX 64 $TTZ)
echo "  placed furnace state: $TYPE_STATE0"
case "$TYPE_STATE0" in
    *"type=0"*) ;;
    *) fail "the placed furnace's ctl block state does not carry the declared type=0: '$TYPE_STATE0'" ;;
esac
# Smoking in RED -> 1.
open_settings_gui $TTX 64 $TTZ
ctl command "clear @s ironfurnaces:augment_smoking" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_smoking 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_smoking" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given smoking augment is in no menu slot (state type)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the smoking augment up (state type)"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot for the smoking augment"
ctl wait 4
expect $TTX 64 $TTZ "red=ironfurnaces:augment_smoking:1"
ctl close >/dev/null 2>&1 || true
ctl wait 30
TYPE_SMOKE_STATE=$(type_state $TTX 64 $TTZ)
TYPE_SMOKE=$(type_value "$TYPE_SMOKE_STATE")
echo "  smoking in RED: $TYPE_SMOKE_STATE"
case "$TYPE_SMOKE" in ''|*[!0-9]*) fail "the smoking furnace's type was not parsed: '$TYPE_SMOKE_STATE'" ;; esac
if [ "$SELFTEST" = state-type ] || [ "$SELFTEST" = 1 ]; then
    # Inverted: demand the RED augment did not set type=1. While the rule works that demand
    # is false and this leg fails (EXIT:1, as an inverted leg must); if the rule regressed the
    # demand would hold and the leg would deliberately PASS (exit 0), turning the hosted
    # inverted job red instead of accepting a broken product.
    marker='(selftest, must fail)'
    if [ "$TYPE_SMOKE" = 1 ]; then
        fail "SELFTEST state-type: the inverted demand (type != 1) is false because the red augment sets it; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the state stayed $TYPE_SMOKE, so the real assertion cannot fail"
    exit 0
fi
[ "$TYPE_SMOKE" = 1 ] || fail "the smoking augment in RED left type=$TYPE_SMOKE, want 1: $TYPE_SMOKE_STATE"
# Blasting in RED -> 2, on a second furnace.
TBX=-4
ctl command "execute in minecraft:the_end run setblock $TBX 64 $TTZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
open_settings_gui $TBX 64 $TTZ
ctl command "clear @s ironfurnaces:augment_blasting" >/dev/null 2>&1 || true
ctl give ironfurnaces:augment_blasting 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_blasting" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given blasting augment is in no menu slot (state type)" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the blasting augment up (state type)"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot for the blasting augment"
ctl wait 4
expect $TBX 64 $TTZ "red=ironfurnaces:augment_blasting:1"
ctl close >/dev/null 2>&1 || true
ctl wait 30
TYPE_BLAST_STATE=$(type_state $TBX 64 $TTZ)
TYPE_BLAST=$(type_value "$TYPE_BLAST_STATE")
echo "  blasting in RED: $TYPE_BLAST_STATE"
[ "$TYPE_BLAST" = 2 ] || fail "the blasting augment in RED left type=$TYPE_BLAST, want 2: $TYPE_BLAST_STATE"
# The control: a furnace nobody opened keeps the declared default.
TCX=-2
ctl command "execute in minecraft:the_end run setblock $TCX 64 $TTZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
TYPE_CTRL_STATE=$(type_state $TCX 64 $TTZ)
TYPE_CTRL=$(type_value "$TYPE_CTRL_STATE")
echo "  plain furnace control: $TYPE_CTRL_STATE"
[ "$TYPE_CTRL" = 0 ] || fail "a plain furnace's type is $TYPE_CTRL, want the declared default 0: $TYPE_CTRL_STATE"
echo "  the state followed the red augment: none 0, smoking $TYPE_SMOKE, blasting $TYPE_BLAST; a plain furnace stayed $TYPE_CTRL"

echo "== auto-split spreads one factory input over the active slots (0.2.24) =="
# The jar's factory tick calls `split(false, start, size)` every tick and `split(true, start,
# size)` after a slot finishes while the auto-split toggle is on (`BlockIronFurnaceTileBase.java:
# 847-849`, `:878-880`, `isAutoSplit` `:1537-1539`): `fillEmptySlots` (`:504`) hands one item to
# every empty factory input, then `getSplitCounts` (`:467`) evens the counts out. The button is
# the jar's `autoSplitButton` (settings index 11) on the port's own panel.
ASZ=-2
AFX=20
AGX=21
ctl command "execute in minecraft:the_end run setblock $AFX 64 $ASZ ironfurnaces:netherite_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AGX 64 $ASZ ironfurnaces:netherite_furnace" >/dev/null
ctl wait 6
open_settings_gui $AFX 64 $ASZ
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given factory augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the factory"
ctl wait 4
expect $AFX 64 $ASZ "blue=ironfurnaces:augment_factory:1"
ctl close >/dev/null 2>&1 || true
ctl wait 4
# The generator beside it charges the factory, as in the 0.2.20 leg.
open_settings_gui $AGX 64 $ASZ
ctl give ironfurnaces:augment_generator 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_generator" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given generator augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the generator augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot for the generator"
ctl wait 4
expect $AGX 64 $ASZ "blue=ironfurnaces:augment_generator:1"
ctl give minecraft:coal 8 >/dev/null
ctl wait 4
COAL_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:coal" and .slot < 300)][0].slot // empty')
case "$COAL_SLOT" in ''|null) fail "the given coal is in no menu slot" ;; esac
ctl click-slot "$COAL_SLOT" >/dev/null || fail "cannot pick the coal up"
ctl wait 4
ctl click-slot 306 >/dev/null || fail "cannot click the generator fuel slot"
ctl wait 4
ctl close >/dev/null 2>&1 || true
ctl wait 30
# Sixty raw iron into ONE factory input: a left click carries the whole stack.
open_settings_gui $AFX 64 $ASZ
ctl give minecraft:raw_iron 60 >/dev/null
ctl wait 4
IRON_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:raw_iron" and .slot < 300)][0].slot // empty')
case "$IRON_SLOT" in ''|null) fail "the given raw iron is in no menu slot" ;; esac
ctl click-slot "$IRON_SLOT" >/dev/null || fail "cannot pick the raw iron up"
ctl wait 4
ctl click-slot 307 >/dev/null || fail "cannot click the factory input 307"
ctl wait 4
SPLIT_OFF=$(info $AFX 64 $ASZ)
IN_OFF=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$SPLIT_OFF")
FILLED_OFF=$(tr ',' '\n' <<<"$IN_OFF" | grep -vc '^none$' || true)
# The auto-split button (id 7) through the real panel.
press_control 7
REPLY=$(settings_reply $AFX 64 $ASZ)
echo "  auto-split button reply: $REPLY"
case "$REPLY" in
    *"auto_split=1"*) ;;
    *) fail "the auto-split button did not write auto_split=1: $REPLY" ;;
esac
SPLIT_ON=$(info $AFX 64 $ASZ)
IN_ON=$(sed -E 's/.* factory_in=([^ ]+).*/\1/' <<<"$SPLIT_ON")
FILLED_ON=$(tr ',' '\n' <<<"$IN_ON" | grep -vc '^none$' || true)
echo "  factory inputs with auto-split off: $FILLED_OFF/6 non-empty; on: $FILLED_ON/6"
echo "  off: $SPLIT_OFF"
echo "  on:  $SPLIT_ON"
if [ "$SELFTEST" = auto-split ]; then
    # Inverted: demand that the split spread nothing. While the split works that demand is
    # false and this leg fails (EXIT:1, as an inverted leg must). If the split regressed the
    # demand would hold and the leg would deliberately PASS (exit 0), turning the hosted
    # inverted job red instead of accepting a broken product.
    marker='(selftest: must fail)'
    if [ "$FILLED_ON" = 6 ]; then
        fail "SELFTEST auto-split: the inverted demand (one non-empty factory input) is false because the split works; the leg fails as required $marker"
    fi
    echo "PASS(selftest): the split spread nothing, so the real assertion cannot fail"
    exit 0
fi
[ "$FILLED_OFF" = 1 ] || fail "auto-split off read $FILLED_OFF non-empty factory inputs, want 1"
[ "$FILLED_ON" = 6 ] || fail "auto-split on read $FILLED_ON non-empty factory inputs, want 6"
echo "  the toggle spread one input over all six active factory slots"
ctl close >/dev/null 2>&1 || true
ctl wait 4

echo "== augments: the colour slots and the speed augment's halved cook (0.2.15) =="
# Two iron furnaces in a fresh row: the left one gets its augments through the real
# menu (click-slot, so the menu's slot rules decide), the right one stays plain.
# Upstream slots: red 3 (blasting/smoking), green 4 (speed/fuel), blue 5
# (factory/generator); menu slot ids are 300 + the container slot.
# Away from the End exit portal at (0,64,0): the arena kills the dragon, and standing on
# the portal opens the win screen, which refuses every interact ("the win screen is open").
AUX=8
PLAIN=12
AZ=-6
ctl command "execute in minecraft:the_end run tp @s 0.5 64 0.5" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AUX 64 $AZ ironfurnaces:iron_furnace"
ctl command "execute in minecraft:the_end run setblock $PLAIN 64 $AZ ironfurnaces:iron_furnace"
ctl wait 6
for p in "$AUX" "$PLAIN"; do
    block=$(ctl block "$p" 64 "$AZ" | jq -r '.block')
    echo "  block($p,64,$AZ): $block"
    case "$block" in
        *"ironfurnaces:iron_furnace"*) ;;
        *) fail "the augment test furnace at $p,64,$AZ is $block, not an iron furnace" ;;
    esac
done
open_settings_gui $AUX 64 $AZ
# A stack of two proves getMaxStackSize() = 1 in game: the slot keeps exactly one item.
ctl give ironfurnaces:augment_speed 2 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_speed" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given speed augment is in no menu slot: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the speed augment up"
ctl wait 4
ctl click-slot 304 >/dev/null || fail "cannot click the green augment slot"
ctl wait 4
expect $AUX 64 $AZ "green=ironfurnaces:augment_speed:1"
# The second item is still carried: park it in an empty inventory slot.
EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == null and .slot < 300)][0].slot // empty')
ctl click-slot "$EMPTY_SLOT" >/dev/null || fail "cannot put the carried augment back"
ctl wait 4
# The red slot refuses it: pick the spare speed augment up and click the red slot.
SPEED_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_speed" and .slot < 300)][0].slot // empty')
ctl click-slot "$SPEED_SLOT" >/dev/null || fail "cannot pick the second speed augment up"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot"
ctl wait 4
expect $AUX 64 $AZ "red=none"
# Put the carried stack back where it came from so the hand is free again.
ctl click-slot "$SPEED_SLOT" >/dev/null || fail "cannot put the carried augment back"
ctl wait 4
# The red slot does take a red-family augment (blasting).
ctl give ironfurnaces:augment_blasting 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_blasting" and .slot < 300)][0].slot // empty')
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the blasting augment up"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot with a red augment"
ctl wait 4
expect $AUX 64 $AZ "red=ironfurnaces:augment_blasting:1"
# The blue slot takes a blue-family augment (factory).
ctl give ironfurnaces:augment_factory 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_factory" and .slot < 300)][0].slot // empty')
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the factory augment up"
ctl wait 4
ctl click-slot 305 >/dev/null || fail "cannot click the blue augment slot"
ctl wait 4
expect $AUX 64 $AZ "blue=ironfurnaces:augment_factory:1"
# With the factory ported (0.2.20) a factory augment in BLUE switches the furnace to the
# factory branch, and this leg tests the furnace branch: the blue slot has taken it, now
# take it back out and park it.
ctl click-slot 305 >/dev/null || fail "cannot take the factory augment back out of the blue slot"
ctl wait 4
EMPTY_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == null and .slot < 300)][0].slot // empty')
ctl click-slot "$EMPTY_SLOT" >/dev/null || fail "cannot park the factory augment"
ctl wait 4
expect $AUX 64 $AZ "blue=none"
ctl close >/dev/null 2>&1 || true
ctl wait 8
# Both furnaces: one raw iron and one coal. The speed augment's cook total is half.
ctl container $AUX 64 $AZ minecraft:raw_iron 1 >/dev/null
ctl container $AUX 64 $AZ minecraft:coal 1 >/dev/null
ctl container $PLAIN 64 $AZ minecraft:raw_iron 1 >/dev/null
ctl container $PLAIN 64 $AZ minecraft:coal 1 >/dev/null
ctl wait 6
SPEED_TOTAL=$(info $AUX 64 $AZ | sed -E 's/.*cook=[0-9]+\/([0-9]+).*/\1/')
PLAIN_TOTAL=$(info $PLAIN 64 $AZ | sed -E 's/.*cook=[0-9]+\/([0-9]+).*/\1/')
echo "  cook totals with/without the speed augment: $SPEED_TOTAL / $PLAIN_TOTAL (want 80 / 160)"
[ "$SPEED_TOTAL" = 80 ] || fail "the speed-augmented iron furnace cooks in $SPEED_TOTAL ticks, want 80"
[ "$PLAIN_TOTAL" = 160 ] || fail "the plain iron furnace cooks in $PLAIN_TOTAL ticks, want 160"
# The burn is (fuel * cook / 200) / 2 for the speed augment (:1083-1086), so its coal is
# 320 ticks against the plain furnace's 1280 - the fuel cost of the halved cook.
SPEED_BURN=$(info $AUX 64 $AZ | sed -E 's/.*burn=[0-9]+\/([0-9]+).*/\1/')
PLAIN_BURN=$(info $PLAIN 64 $AZ | sed -E 's/.*burn=[0-9]+\/([0-9]+).*/\1/')
echo "  burn totals with/without the speed augment: $SPEED_BURN / $PLAIN_BURN (want 320 / 1280)"
[ "$SPEED_BURN" = 320 ] || fail "the speed-augmented iron furnace burns $SPEED_BURN ticks per coal, want 320 ((1600 * 80 / 200) / 2)"
[ "$PLAIN_BURN" = 1280 ] || fail "the plain iron furnace burns $PLAIN_BURN ticks per coal, want 1280"
ctl wait 85
SPEED_LINE=$(info $AUX 64 $AZ)
PLAIN_LINE=$(info $PLAIN 64 $AZ)
echo "  augmented: $SPEED_LINE"
echo "  plain:     $PLAIN_LINE"
if [ "$SELFTEST" = augments ]; then
    # Inverted: the augmented furnace really finished, so demanding it still cook must fail.
    case "$SPEED_LINE" in
        *"output=none"*) fail "SELFTEST augments: the augmented furnace still had no output ($SPEED_LINE); the flipped assertion fails" ;;
    esac
    fail "SELFTEST augments: the flipped assertion passed, so it proves nothing"
fi
case "$SPEED_LINE" in
    *"output=minecraft:iron_ingot:1"*) ;;
    *) fail "the augmented furnace did not finish in half the ticks: $SPEED_LINE" ;;
esac
case "$PLAIN_LINE" in
    *"output=none"*) ;;
    *) fail "the plain furnace finished too, so it is no differential: $PLAIN_LINE" ;;
esac
echo "  the speed augment halved the cook (80 vs 160): the augmented furnace smelted while the plain one still cooks"

echo "== the red augment selects the recipe family (0.2.17) =="
# Upstream checkRecipeType() (BlockIronFurnaceTileBase.java:220-237) switches the
# furnace's recipe type to BLASTING while ItemAugmentBlasting sits in the RED slot,
# to SMOKING for ItemAugmentSmoking, and back to SMELTING otherwise. At this pin
# every cooking recipe is 200 ticks (measured: 25 blasting, 9 smoking and 25
# smelting files all carry "cookingtime": 200; the pin's own tests agree), so the
# family shows in WHICH input matches, never in a shorter cook:
#  - stone has a smelting recipe (smooth stone) and none under blasting;
#  - beef cooks under smoking, raw iron does not (no smoking recipe for it).
BX=0
SX=4
ctl command "execute in minecraft:the_end run setblock $BX 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $SX 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 6
# The blasting augment goes into the RED slot through the real menu (303 = slot 3).
open_settings_gui $BX 64 $AZ
ctl give ironfurnaces:augment_blasting 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_blasting" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given blasting augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the blasting augment up"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot for blasting"
ctl wait 4
expect $BX 64 $AZ "red=ironfurnaces:augment_blasting:1"
ctl close >/dev/null 2>&1 || true
ctl wait 6
# stone + coal, with one smooth stone seeded in the output so a smelt WOULD have room:
# under blasting no recipe matches and nothing moves (the coal stays in the fuel slot).
ctl container $BX 64 $AZ minecraft:stone 1 >/dev/null
ctl container $BX 64 $AZ minecraft:coal 1 >/dev/null
ctl container $BX 64 $AZ minecraft:smooth_stone 1 >/dev/null
ctl wait 20
BLAST_LINE=$(info $BX 64 $AZ)
echo "  blasting furnace on stone: $BLAST_LINE"
if [ "$SELFTEST" = augment-blasting ]; then
    # Inverted: demand that the stone cooked under a blasting augment. While the
    # switch works that demand is false and this leg fails (EXIT:1, as an inverted
    # leg must). If the switch regresses to smelting the demand holds and the leg
    # deliberately PASSES (exit 0): the hosted inverted job then goes red instead
    # of silently accepting a broken product.
    case "$BLAST_LINE" in
        *"cook=0/"*)
            # The marker the hosted inverted-leg step greps for (it retries a
            # leg that exits non-zero somewhere else instead of accepting it).
            marker='(selftest: must fail)'
            fail "SELFTEST augment-blasting: the inverted demand (stone cooks under blasting) is false because the switch works; the leg fails as required $marker"
            ;;
    esac
    echo "PASS(selftest): stone cooked under a blasting augment, so the real assertion cannot fail"
    exit 0
fi
case "$BLAST_LINE" in
    *"cook=0/"*) ;;
    *) fail "the blasting-augmented furnace cooked stone, so it still matched smelting: $BLAST_LINE" ;;
esac
case "$BLAST_LINE" in
    *"fuel=minecraft:coal:1"*) ;;
    *) fail "the blasting-augmented furnace consumed its fuel for stone: $BLAST_LINE" ;;
esac
# The differential: the same stone, no augment, really smelts.
PX=20
ctl command "execute in minecraft:the_end run setblock $PX 64 $AZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 4
ctl container $PX 64 $AZ minecraft:stone 1 >/dev/null
ctl container $PX 64 $AZ minecraft:coal 1 >/dev/null
ctl wait 20
PLAIN_STONE=$(info $PX 64 $AZ)
echo "  plain furnace on stone: $PLAIN_STONE"
case "$PLAIN_STONE" in
    *"cook=0/"*) fail "the plain furnace did not start on the stone, so the blasting leg proves nothing: $PLAIN_STONE" ;;
esac
# Smoking: beef cooks, raw iron does not.
open_settings_gui $SX 64 $AZ
ctl give ironfurnaces:augment_smoking 1 >/dev/null
ctl wait 4
INV_SLOT=$(ctl screen | jq -r '[.slots[] | select(.item == "ironfurnaces:augment_smoking" and .slot < 300)][0].slot // empty')
case "$INV_SLOT" in ''|null) fail "the given smoking augment is in no menu slot" ;; esac
ctl click-slot "$INV_SLOT" >/dev/null || fail "cannot pick the smoking augment up"
ctl wait 4
ctl click-slot 303 >/dev/null || fail "cannot click the red augment slot for smoking"
ctl wait 4
expect $SX 64 $AZ "red=ironfurnaces:augment_smoking:1"
ctl close >/dev/null 2>&1 || true
ctl wait 6
ctl container $SX 64 $AZ minecraft:beef 1 >/dev/null
ctl container $SX 64 $AZ minecraft:coal 1 >/dev/null
ctl wait 180
BEEF_LINE=$(info $SX 64 $AZ)
echo "  smoking furnace on beef: $BEEF_LINE"
case "$BEEF_LINE" in
    *"output=minecraft:cooked_beef:1"*) ;;
    *) fail "the smoking-augmented furnace did not cook the beef: $BEEF_LINE" ;;
esac
ctl container $SX 64 $AZ minecraft:raw_iron 1 >/dev/null
ctl container $SX 64 $AZ minecraft:coal 1 >/dev/null
ctl wait 20
SMOKE_IRON=$(info $SX 64 $AZ)
echo "  smoking furnace on raw iron: $SMOKE_IRON"
case "$SMOKE_IRON" in
    *"cook=0/"*) ;;
    *) fail "the smoking-augmented furnace cooked raw iron, so it still matched smelting: $SMOKE_IRON" ;;
esac
case "$SMOKE_IRON" in
    *"input=minecraft:raw_iron:1"*) ;;
    *) fail "the raw iron left the smoking furnace's input: $SMOKE_IRON" ;;
esac
echo "  blasting matched no stone recipe while plain smelting did; smoking cooked beef and refused raw iron"

# == auto IO: the jar's per-face automation access, proved with hoppers (0.2.16) ==
# Upstream placeConfig() (BlockIronFurnaceTileBase.java:2150-2161) gives DOWN the
# output face, UP the input+fuel face and the four sides the fuel face;
# IgetSlotsForFace maps them to {2}, {0,1} and {1}. The container declares exactly
# that, so a hopper above the furnace pushes into input/fuel, a hopper below pulls
# the result, and no face, input or output names an augment slot (3-5).
echo "== auto IO: hoppers push into the input and pull the output through the jar's face map (0.2.16) =="
HX=20
HZ=-10
chest_items() { # chest_items X Y Z -> id:count list
    ctl container "$1" "$2" "$3" | jq -r '[.slots[] | select(. != null) | "\(.item):\(.count)"] | join(",")'
}
ctl command "execute in minecraft:the_end run setblock $HX 64 $HZ ironfurnaces:iron_furnace" >/dev/null
ctl command "execute in minecraft:the_end run setblock $HX 65 $HZ minecraft:hopper[facing=down]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $HX 66 $HZ minecraft:chest" >/dev/null
ctl wait 4
expect $HX 64 $HZ "input=none"
# Push through the UP face: raw iron into the input, then coal into the fuel.
ctl container $HX 66 $HZ minecraft:raw_iron 1 >/dev/null
ctl wait 24
expect $HX 64 $HZ "input=minecraft:raw_iron:1"
ctl container $HX 66 $HZ minecraft:coal 1 >/dev/null
ctl wait 24
# The furnace lights on the hopper's coal at once, so the fuel slot is already
# empty again by the time it is read: a non-zero burn and a running cook are the
# proof the coal arrived through the UP face.
LIT_LINE=$(info $HX 64 $HZ)
echo "  after the hopper's coal: $LIT_LINE"
case "$LIT_LINE" in
    *"burn=0/0"*) fail "the coal never reached the fuel slot through the hopper: $LIT_LINE" ;;
esac
case "$LIT_LINE" in
    *"cook=0/"*) fail "the furnace is not cooking after the hopper's coal: $LIT_LINE" ;;
esac
# The smelt finishes with the output still in place (no hopper below yet).
ctl wait 180
BEFORE_PULL=$(info $HX 64 $HZ)
echo "  before the bottom hopper: $BEFORE_PULL"
case "$BEFORE_PULL" in
    *"output=minecraft:iron_ingot:1"*) ;;
    *) fail "the smelt left no ingot for the pull to take: $BEFORE_PULL" ;;
esac
# Pull through the DOWN face: the hopper below takes the result into its chest.
ctl command "execute in minecraft:the_end run setblock $HX 63 $HZ minecraft:hopper[facing=down]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $HX 62 $HZ minecraft:chest" >/dev/null
ctl wait 24
AFTER_PULL=$(info $HX 64 $HZ)
PULLED=$(chest_items $HX 62 $HZ)
echo "  after the bottom hopper: $AFTER_PULL; bottom chest: $PULLED"
if [ "$SELFTEST" = hopper ]; then
    # Inverted: the ingot really was pulled, so demanding it still sit in the output must fail.
    case "$AFTER_PULL" in
        *"output=none"*)
            fail "SELFTEST hopper: the bottom hopper pulled the ingot (output=none); the flipped 'still there' fails"
            ;;
    esac
    fail "SELFTEST hopper: the flipped assertion passed (nothing was pulled), so it proves nothing"
fi
case "$AFTER_PULL" in
    *"output=none"*) ;;
    *) fail "the bottom hopper did not pull the result: $AFTER_PULL" ;;
esac
case "$PULLED" in
    *"minecraft:iron_ingot"*) ;;
    *) fail "the pulled ingot is not in the bottom chest: '$PULLED'" ;;
esac
# Augment protection: with six of the seven slots (0-5) filled, the bottom hopper takes the
# output ingot and leaves the red/green/blue augments where they are. The slots
# are filled first and the pulling hopper placed after, so every augment is in
# its own slot (the write goes to the first empty slot).
AX=16
ctl command "execute in minecraft:the_end run setblock $AX 64 $HZ ironfurnaces:iron_furnace" >/dev/null
ctl wait 4
ctl container $AX 64 $HZ minecraft:diamond 1 >/dev/null      # slot 0, no smelting recipe
ctl container $AX 64 $HZ minecraft:coal 1 >/dev/null         # slot 1
ctl container $AX 64 $HZ minecraft:iron_ingot 1 >/dev/null   # slot 2, the pull target
ctl container $AX 64 $HZ ironfurnaces:augment_speed 1 >/dev/null    # slot 3, red
ctl container $AX 64 $HZ ironfurnaces:augment_blasting 1 >/dev/null # slot 4, green
ctl container $AX 64 $HZ ironfurnaces:augment_factory 1 >/dev/null  # slot 5, blue
ctl command "execute in minecraft:the_end run setblock $AX 63 $HZ minecraft:hopper[facing=down]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $AX 62 $HZ minecraft:chest" >/dev/null
ctl wait 30
AUG=$(info $AX 64 $HZ)
AUG_PULLED=$(chest_items $AX 62 $HZ)
echo "  augment furnace after the pull: $AUG; chest: $AUG_PULLED"
for want in "red=ironfurnaces:augment_speed:1" "green=ironfurnaces:augment_blasting:1" "blue=ironfurnaces:augment_factory:1"; do
    case "$AUG" in
        *"$want"*) ;;
        *) fail "automation disturbed the augment slot ('$want'): $AUG" ;;
    esac
done
case "$AUG" in
    *"output=none"*) ;;
    *) fail "the bottom hopper did not pull the placed ingot: $AUG" ;;
esac
case "$AUG_PULLED" in
    *"minecraft:iron_ingot"*) ;;
    *) fail "the augment-phase chest has no ingot: '$AUG_PULLED'" ;;
esac
# Control: the same hopper tower between two plain chests moves the item, so the
# furnace legs above test the furnace's face map, not a dead rig.
CX=24
ctl command "execute in minecraft:the_end run setblock $CX 66 $HZ minecraft:chest" >/dev/null
ctl command "execute in minecraft:the_end run setblock $CX 65 $HZ minecraft:hopper[facing=down]" >/dev/null
ctl command "execute in minecraft:the_end run setblock $CX 64 $HZ minecraft:chest" >/dev/null
ctl wait 4
ctl container $CX 66 $HZ minecraft:diamond 1 >/dev/null
ctl wait 24
CTRL=$(chest_items $CX 64 $HZ)
CTRL_LEFT=$(chest_items $CX 66 $HZ)
echo "  control hopper (plain chests): bottom chest '$CTRL', top chest '$CTRL_LEFT'"
case "$CTRL" in
    *"minecraft:diamond"*) ;;
    *) fail "the control hopper moved nothing between plain chests: '$CTRL'" ;;
esac
[ -z "$CTRL_LEFT" ] || fail "the control hopper left '$CTRL_LEFT' in the top chest"
echo "  the hopper tower moves items (control) while the furnace took input on top and gave its output below, and the augment slots stayed"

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

echo "PASS: two tiers smelted (netherite before iron), a coal-scaled fuel burn, the no-fuel and non-smeltable controls stayed idle, the furnace menu showed its seven slots (three smelting + three augments + the generator's fuel) and withdrew the ingot, a copper furnace upgraded in place to iron keeping its contents, two upgrades before a tick kept every item, a spectator and an adventure player changed nothing while a survival player upgraded, spectator/adventure upgrade commands were refused with a parsed reply while survival and the console upgraded, 27 carried recipes crafted with exact outputs and consumed inputs (11 parent-material recipes skipped by name), the settings GUI's mode-3 click wrote the saved setting with a parsed reply, the gated comparator read a full slot as 5 in mode 3 and 0 in mode 0 while a vanilla furnace read 5 and an empty furnace 0, the remaining settings buttons wrote 0/0/0/5/5 and 2/3 on the same fill with the vanilla furnace at 5, the saved mode 4 / subtract 3 survived a panel close/reopen with a parsed wire power of 2 against a freshly opened default furnace at 0, a take from the result slot awarded the smelt's stored experience point and a broken furnace dropped its stored point, the silver/allthemodium/vibranium/unobtainium tiers register, silver cooks at 140 ticks while unobtainium finishes at once, the netherite->unobtainium harness chain and a held upgrade_silver2 both upgrade keeping contents, the reopened panel's drawn highlight read from its pixels lights button 4 while a fresh default panel lights button 0, the augment slots took their own colour through the menu (a stack of two left exactly one item, red refused a green augment then took a blasting one, blue took a factory one) and a speed augment halved an iron furnace's cook to 80 ticks so it smelted while a plain furnace was still cooking at 160, a generator augment in the blue slot with coal in the generator's own fuel slot filled the furnace's FE buffer (energy rose between two reads) while a plain furnace stayed at 0, a hopper above pushed raw iron and coal into the furnace's input and fuel while a hopper below pulled the finished ingot into a chest and left the three augment slots alone (the same tower on plain chests moved its item as the control), the factory-mode comparator read the twelve factory slots as 2 while the same stack in a furnace-mode furnace read 5, a gold factory charged to exactly its 200,000 FE cap cooked only its four active slots (7/12 read 0/0) while a netherite factory on the same fill cooked all six, a generator-mode iron furnace with a full input but no FE read 0 on its comparator wire and 15 charged to its 80,000 cap (0 in mode 0) while a plain furnace read 0, a charged generator's FE fell into the empty factory beside it whose buffer rose without stopping while a lone factory stayed at 0, a charged generator pushed FE into the plain furnace below it (the neighbour rose from 0 while the generator fell from its cap), the RED augment wrote the type block state (smoking 1, blasting 2) while a plain furnace stayed 0, and the package carries upstream's NOTICE"
