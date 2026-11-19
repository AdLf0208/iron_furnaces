# Iron Furnaces → Horizon

Iron Furnaces **4.3.2** (`ironfurnaces-neoforge-1.21.1-4.3.2.jar`, Apache-2.0)
ported to Horizon as **one native SDK package** (`.hmod`, mod API `0.2`), version **0.2.0**.
Pins: SDK nightly `0b14f8acfd97fa2c750e42795249dcc981178ca4`, horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3.

The eight fuel furnaces — copper, iron, gold, diamond, emerald, obsidian,
crystal, netherite — smelt with fuel at their upstream speed, use the vanilla
furnace menu (input / fuel / output), show the lit state, and upgrade in place
with the tier-upgrade items. `notes.md` has the behaviour table, the hooks, the
deviations and the verification (`## Migration to the SDK format` is the 0.2.0
recipe and its traps); `FINDINGS.md` has the upstream analysis;
`ports/_shared/carry-work/ironfurnaces/SOURCE.md` has the jar provenance.

## Layout

- `horizon-mod.toml` — the only manifest and identity: `id`, `version = "0.2.0"`,
  `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]`, `[native]` pins.
- `Cargo.toml` — one crate; its only dependency is `horizon-mod-api` from the fetched
  `.horizon/sdk/` (never packed).
- `src/lib.rs` — the one `#[mod_api::horizon_mod] impl Hooks` and the `Furnace` Part.
- `src/support.rs` — the game glue: the block entity type, the three-slot container, the tick,
  the upgrade click and `/ironfurnaces info`.
- `src/runtime.rs` — the pure smelting/fuel/upgrade rules, byte-identical to the 0.1.0 file.
- `assets/`, `data/` — the carried content (the jar's assets, the 26.3 data, the block/item
  declarations, the `c:` tags the recipes need).
- `tools/e2e.sh` — the fail-capable in-game scenario (The End arena), for a launcher-built game.
- `ironfurnaces.hmod` — the delivered package.

The retired `.hnmod` layout (`mixins/`, `content/`, `compatibility.json`, `tools/horizon.py`,
`tools/package.py`, the audit crate, the old `.hnmod`) is kept as evidence under
`../_shared/evidence/ironfurnaces/retired-hnmod-0.1.0/`; it is not part of this package.

## Silver and the modded tiers

Four furnaces beyond the jar's vanilla-only eight, each with the upstream speed and upgrades:

| Furnace | Ticks per smelt | Crafted from | Upgrades |
| --- | --- | --- | --- |
| Silver | 140 | `c:ingots/silver` on an iron or copper furnace | copper → silver, iron → silver, silver → gold |
| Allthemodium | 5 | allthemodium or stellarite ingots and blocks on a netherite furnace | netherite → allthemodium |
| Vibranium | 3 | vibranium or infernium on an allthemodium furnace | allthemodium → vibranium |
| Unobtainium | 1 | unobtainium or voidium on a vibranium furnace | vibranium → unobtainium |

They need another mod's metals. Silver comes from any mod that fills
`c:ingots/silver`, such as [Vast Ores](https://github.com/voltzz900/vast-ores).
The modded tiers take Allthemodium's metals through `c:` tags, or
[Vast Depths](https://github.com/voltzz900/vast-ores)' stellarite, infernium and
voidium, which fill the same three steps; the `ironfurnaces:<tier>_ingots` and
`ironfurnaces:<tier>_corners` item tags list both. With neither mod, the recipes
are skipped and the furnaces are only reachable by command.

The jar gates these recipes with `neoforge:tag_empty`; Horizon leaves a file
with an unknown condition out, so the port drops the gate and relies on a
recipe with an empty tag being skipped when it loads.

## Not yet ported

- **No rainbow furnace.** It needs every other tier and is left out; its assets stay inert.
- **Augments, factory, generator, wireless heater, settings GUI, auto IO,
- **Light 13 when lit** (the `minecraft:furnace` template) vs upstream 14.
- **Vanilla-furnace → copper/iron upgrades** are implemented (the source is
- `jovial`/`type` states are declared and default to 0; the spooky/xmas
- The comparator uses the container path (furnace slot fullness), not
- No custom particles, sounds or animation; the furnace template's are used.
- The `c:furnaces` tags list the out-of-scope items; the loader drops the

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

Use `BUILD_LOCAL=1`: the port is not synced to the remote build box.

The harness readout is `/ironfurnaces info <x> <y> <z>` (send it with
`ctl chat "/ironfurnaces info …"`).

## Licence

Apache-2.0. The port is **local-only** until the maintainer approves publishing
(ARCHITECTURE.md §8).
