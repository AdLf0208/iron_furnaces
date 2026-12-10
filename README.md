# Iron Furnaces → Horizon

Iron Furnaces **4.3.2** (`ironfurnaces-neoforge-1.21.1-4.3.2.jar`, Apache-2.0)
ported to Horizon as **one native SDK package** (`.hmod`, mod API `0.2`), version **0.2.7**.
Pins: SDK nightly `0a875da91dbb0fdcb7ba8c42c11341aa229af51a`, horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3.

The eight fuel furnaces — copper, iron, gold, diamond, emerald, obsidian,
crystal, netherite — smelt with fuel at their upstream speed, open a furnace panel with the same
three slots (input / fuel / output) plus the settings GUI, show the lit state, and upgrade in place
with the tier-upgrade items. The settings GUI is this port's declared **client** extra half on a
`machines` ledger row. `notes.md` has the behaviour table, the hooks, the
deviations and the verification (`## Migration to the SDK format` is the 0.2.0
recipe and its traps); `FINDINGS.md` has the upstream analysis;
`ports/_shared/carry-work/ironfurnaces/SOURCE.md` has the jar provenance.

## Layout

- `horizon-mod.toml` — the only manifest and identity: `id`, `version = "0.2.7"`,
  `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]`, `[native]` pins.
- `Cargo.toml` — one crate; its only dependency is `horizon-mod-api` from the fetched
  `.horizon/sdk/` (never packed).
- `src/lib.rs` — the one `#[mod_api::horizon_mod] impl Hooks` and the `Furnace` Part.
- `src/support.rs` — the game glue: the block entity type, the three-slot container, the tick,
  the upgrade click and `/ironfurnaces info`.
- `src/runtime.rs` — the pure smelting/fuel/upgrade rules, byte-identical to the 0.1.0 file.
- `src/screen.rs` — the pure settings-GUI layout, button hit test and mode/subtract write rules.
- `assets/`, `data/` — the carried content (the jar's assets, the 26.3 data, the block/item
  declarations, the `c:` tags the recipes need).
- `tools/e2e.sh` — the fail-capable in-game scenario (The End arena), for a launcher-built game.
- `ironfurnaces.hmod` — the delivered package.

The retired `.hnmod` layout (`mixins/`, `content/`, `compatibility.json`, `tools/horizon.py`,
`tools/package.py`, the audit crate, the old `.hnmod`) is kept as evidence under
`../_shared/evidence/ironfurnaces/retired-hnmod-0.1.0/`; it is not part of this package.

## Commands

Every step runs through the campaign slot registry, from the campaign root:

```sh
ports/tools/build-slot.sh run --job ironfurnaces-sdk --port ports/ironfurnaces --step test -- \
    bash -c 'cd ports/ironfurnaces && CARGO_INCREMENTAL=0 cargo test --offline'
ports/tools/build-slot.sh run --job ironfurnaces-sdk --port ports/ironfurnaces --step build -- \
    bash -c 'cd ports/ironfurnaces && rm -f Cargo.lock && cargo horizon-mod build'
cargo horizon-mod check ironfurnaces.hmod        # from the port
cargo horizon-mod fits ironfurnaces.hmod --build nightly
```

Compile steps forward to the second build machine automatically — do **not** set
`BUILD_LOCAL=1` (the runner syncs the port there and pulls the evidence back).
The game leg uses `ports/tools/launcher-game.sh run ironfurnaces`, which exports
`GAME`/`CTL`/`CONTROL_GAME` and an `E2E_TMP` under `~/.cache/horizon-e2e` (never `/tmp`).

The harness readouts are `/ironfurnaces info <x> <y> <z>` and
`/ironfurnaces upgrade <x> <y> <z> <steps>` (send them with
`ctl chat "/ironfurnaces …"`). A player's command is gated by game mode: spectators and
adventure players are refused, survival/creative and console may upgrade.
`/ironfurnaces redstone <x> <y> <z> <mode> [subtract]` sets the jar's redstone mode (0 ignored,
1 low, 2 high, 3 comparator, 4 comparator minus subtract); it remains as a harness/diagnostic
readout for the same settings the GUI writes. The five mode buttons and the `+`/`-` subtract pair
are drawn on the furnace panel and send menu button ids to the server, exactly as upstream's
`PacketFurnaceSettings(pos, 8/9, value)` does. All five mode buttons and the `+`/`-` pair are
clicked in the game leg and read back as parsed redstone-wire powers (0/0/0/5/5 and 2/3), with a
vanilla furnace at 5 as the differential. A separate leg closes and reopens the panel after mode 4
and one `+` (subtract 3): with no further click the wire still reads 2 from the saved keys, while a
freshly opened default-mode furnace on the same fill reads 0.

## Licence

Apache-2.0. The port is **local-only** until the maintainer approves publishing
(ARCHITECTURE.md §8).
