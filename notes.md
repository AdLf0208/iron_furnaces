# Iron Furnaces → Horizon

Ported from **Iron Furnaces 4.3.2** (`ironfurnaces-neoforge-1.21.1-4.3.2.jar`,
SHA-1 `9a40f949ec9794cdef79bdabb61a12a918613194`, SHA-256
`97c0d7c323fda4aa852fdce69bf1250a40323bb9d34ef6c87790e07334d1c2de`,
576,866 B), **Apache-2.0** (the jar's `neoforge.mods.toml`) → **rank 0**.
Minecraft Java 1.21.1 / NeoForge 21.1.265, upstream
`Qelifern/IronFurnacesNeoForge` branch `4.3.2`, commit
`41fde020636b79154e1c454a893962c639d89e1b`. The upstream source was read for
behaviour only; this is a clean-room Rust rewrite. Local-only until publishing
is approved (ARCHITECTURE.md §8).

**Why this mod now:** the next small, self-contained P0 machine after the
dependency-blocked rows (`ae2*` addons need the AE2 native API,
`apothic_enchanting` needs Apothic Attributes, `bigreactors` needs ZeroCore,
`hostilenetworks` needs Placebo, `industrialforegoing` needs Titanium, the MI
addons need Modern Industrialization). It is a **core** mod (no required ATM10
content parent) at licence rank 0.

## Class + tier and the approach

- **Class:** `content`; **tier:** `machines` (`ports/_shared/source-map/
  atm10-sources.csv`, mirroring `ports/ledger.csv`).
- **Approach:** `machines` per `horizon/docs/modpacks.md` — a block entity with
  item slots, a menu, a server tick and the furnace's `lit` state; the content
  half is the carried assets/data and the 18 item/block declarations. This is
  not a data-only carry and not a deep/client slice.

## Scope (slice 1)

The eight furnace tiers with vanilla-only recipes in the jar: **copper, iron,
gold, diamond, emerald, obsidian, crystal, netherite**. Smelting with fuel,
the tier speed, the coal-scaled burn time, the vanilla furnace menu (input /
fuel / output + the flame and arrow data slots), the `lit` state and the
tier-upgrade items. The jar also ships silver, allthemodium, vibranium,
unobtainium and the rainbow furnace; they need other mods' materials and are
deferred (their assets stay in the package, inert).

## Behaviour (from `BlockIronFurnaceTileBase.java` / `Config.java`)

| Area | Upstream | This port |
|---|---|---|
| slots | input 0, fuel 1, output 2 (+ augments 3–5, generator 6, factory 7–18) | 0/1/2 only |
| menu | own container with augment/settings slots | vanilla `minecraft:furnace` menu (`MOD_MENUS`): 3 slots + 4 data slots (flame `data[0]/[1]`, arrow `data[2]/[3]`) |
| base cook ticks (200-tick recipe) | copper 180, iron 160, gold 120, diamond 80, emerald 40, obsidian 20, crystal 40, netherite 5 | same (`Tier::base_ticks`) |
| recipe time scaling | `regular / (200.0 / recipe.getCookingTime())`, `(int) max(1, …)` | same in `f64` then truncating cast (`cook_ticks`) |
| fuel burn | `getBurnTime(fuel, type) * getCookTime() / 200` | same int math (`fuel_burn_ticks`) |
| tick | decrement burn; if not burning + valid recipe + fuel, light and consume one fuel; if burning + valid, `cookTime++`; at total smelt and reset; else reset; a stopped fire cools progress by 2 | same (`runtime::tick`) |
| can smelt | input, recipe, non-empty result, output empty or same item+components with room to `min(maxStack, 64)` | same |
| fuel consumption | shrink one, crafting remainder (lava bucket → bucket), remainder dropped if the slot cannot hold it | same (`consume_fuel`) |
| lit | `furnaceBurnTime > 0`, light 14 | `lit` via `native_set_block_property`; **light 13** (the furnace template), recorded deviation |
| comparator | container fullness over the furnace slots (settings-gated) | the container path's comparator |
| upgrade | `ItemUpgrade(from, to).useOn`: right-click `from`, replace with `to` keeping facing, drop/hand over the contents, copy burn/cook/settings/inventory, consume one unless creative | right-click (`right_click_block`, before the furnace opens its menu) swaps the block and restores the 3 slots + burn/cook/total from the new block entity's first tick; one item consumed in survival |

## Hooks

| Hook (API) | Helper | What it does |
|---|---|---|
| `block_entity` (15) | `block_entity.rs` | The tier block gets a block entity. |
| `block_entity_ticks` (15) | `block_entity_ticks.rs` | It ticks on the server. |
| `block_entity_container` (16) | `block_entity_container.rs` | 3 slots, all faces, inputs 0/1, outputs 2, menu `minecraft:furnace`. |
| `block_entity_tick` (17) | `block_entity_tick.rs` | The smelting/fuel/progress tick, `lit`, and a queued upgrade's restore. |
| `right_click_block` (21) | `right_click_block.rs` | An upgrade item on a compatible furnace swaps the tier before the block's own use opens the menu. |
| `register_commands` (8) | `register.rs` | `/ironfurnaces info <pos>` (the harness readout). |
| `perform_command` (8) | `perform.rs` | The command body. |

## Content (carried from the jar, no invented assets)

- 8 furnace block declarations on the `minecraft:furnace` template with the
  jar's `jovial` and `type` state properties declared (`jovial` 0/1,
  `type` 0/1/2), `lit`/`facing` from the template; per-tier hardness 3.0,
  the source block's explosion resistance/sounds and tool need.
- 10 upgrade items (`upgrade_iron`, `upgrade_gold`, `upgrade_diamond`,
  `upgrade_emerald`, `upgrade_obsidian`, `upgrade_crystal`, `upgrade_netherite`,
  `upgrade_copper`, `upgrade_obsidian2`, `upgrade_iron2`) as `minecraft:stick`
  template items with the jar's own models/textures.
- 10 in-scope recipes (8 tier + `iron_furnace2` + `obsidian_furnace2`) and
  10 upgrade recipes, upgraded to 26.3 by `horizon-port-pack check`.
- 14 loot tables (the 8 in-scope plus inert out-of-scope ones), the
  `mineable/pickaxe` tag, the jar's `c:furnaces/*` item tags and a
  `itemGroup.ironfurnaces` creative tab with 18 entries.
- 9 convention tags the recipes need (`c:ingots/{copper,iron,gold}`,
  `c:gems/{diamond,emerald}`, `c:glass_blocks/colorless`, `c:obsidians`,
  `c:rods/blaze`, `c:storage_blocks/gold`) filled from vanilla items, because
  26.3 ships no `c:` tags.
- Blockstates (all 48 states per block), 93 block models, 44 item models,
  163 block textures, 29 item textures, 16 GUI textures and `en_us.json`.

## Verification

Pin **`1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`** (game.rs
`64813cf4db0b9c3983d42908609bb633b9fbbc705f0c890396f940a6c7cef80f`), mixins
`5a64af938ec86b00d53d16a408aabc0038fb3e57` (schema 6). Every build/test/e2e
step ran through `ports/tools/build-slot.sh` with `CARGO_INCREMENTAL=0`; no
bare `cargo`, no `--target-dir`. Evidence:
`ports/_shared/evidence/ironfurnaces/{check,test,build,e2e,selftest,hmod-check,hmod-load}.log`.

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

### Ladder

| Step | Command (via the slot runner) | Result |
|---|---|---|
| runtime TDD (red) | `cargo test --offline --locked` with `todo!()` stubs | **0 passed, 14 failed** (the feature-missing reason), recorded |
| runtime TDD (green) | `cargo test --offline --locked` | **14 passed**, 0 failed |
| fmt / clippy | `rustfmt --edition 2024`, `cargo fmt --check`, `cargo clippy --all-targets --offline --locked -- -D warnings` (the standalone crate) | exit 0, 0 warnings |
| stage + check | `python3 tools/horizon.py check` | `cargo_exit: 0`, **0 warnings** (`check.log`) |
| embedded test | `python3 tools/horizon.py test` | `test result: ok. **14 passed**; 0 failed; 1240 filtered` (`test.log`) |
| fast build | `python3 tools/horizon.py build` | `cargo_exit: 0` (`build.log`) |
| e2e | `build-slot.sh e2e -- … -- tools/e2e.sh` | **PASS**, `EXIT:0` (`e2e.log`) |
| fail-capability | `SELFTEST=1 … tools/e2e.sh` | **EXIT:1** at the netherite assertion (`selftest.log`) |
| load-check | `tools/hmod-load.sh` | **PASS**, `EXIT:0`, with the negative control (`hmod-load.log`) |

### In-game scenario (quoted from `e2e.log`)

```
  info(4,64,-8): ironfurnaces netherite 4 64 -8 burn=29/40 cook=0/5 input=none fuel=none output=minecraft:iron_ingot:1
  info(0,64,-8): ironfurnaces iron 0 64 -8 burn=1258/1280 cook=23/160 input=minecraft:raw_iron:1 fuel=none output=none
  iron cook progress after 12 ticks: 31
  info(0,64,-8): ironfurnaces iron 0 64 -8 burn=1072/1280 cook=0/160 input=none fuel=none output=minecraft:iron_ingot:1
  info(8,64,-8): ironfurnaces iron 8 64 -8 burn=0/0 cook=0/160 input=minecraft:raw_iron:1 fuel=none output=none
  info(12,64,-8): ironfurnaces iron 12 64 -8 burn=0/0 cook=0/0 input=minecraft:diamond:1 fuel=minecraft:coal:1 output=none
  iron ingots in the inventory after the menu withdrawal: 1
  block(16,64,-8) after the upgrade: ironfurnaces:iron_furnace
  info(16,64,-8): ironfurnaces iron 16 64 -8 burn=1402/1440 cook=39/160 input=minecraft:raw_iron:2 fuel=none output=none
  upgraded furnace cook progress: 47
  upgrade items: 1 -> 0
PASS: two tiers smelted (netherite before iron), a coal-scaled fuel burn, the no-fuel and non-smeltable controls stayed idle, the vanilla furnace menu showed its three slots and withdrew the ingot, and a copper furnace upgraded in place to iron keeping its contents
```

The **controls**: the no-fuel furnace (raw iron, no fuel) stays `cook=0/160`
with no output after 40 ticks; the non-smeltable furnace (diamond + coal)
stays `cook=0/0` with no output and keeps its coal (it never lights). The
differential is the netherite tier finishing in 5 ticks while iron (160) is
still cooking at the same tick.

The **fail-capability** run (`SELFTEST=1`) inverts the netherite assertion:

```
FAIL: expected 'output=none' in 'ironfurnaces netherite 4 64 -8 burn=29/40 cook=0/5 input=none fuel=none output=minecraft:iron_ingot:1'
```

**Clippy scope:** clippy ran on the port's standalone crate (the pure
`runtime.rs`), which is the code this port owns as a Cargo library; the injected
`support.rs` and helpers are compiled by the staged `cargo check` with **0
warnings**. Clippy over the whole staged workspace is blocked by pre-existing
pin lints that are not this port's (`horizon-core` names
`clippy::chunks_exact_to_as_chunks`, unknown to the local clippy 1.97;
`horizon-world` trips `manual_range_contains`), so it cannot be used as a
per-port signal here — recorded rather than hidden.

### Artifacts

| Artifact | Size | SHA-256 | Entries |
|---|---:|---|---:|
| `content/ironfurnaces.hmod` | 244,891 B | `3e1e08c55232af5347a00a01c9d61281197e047206b5b41db7927a578db1fe2b` | 477 |
| `ironfurnaces.hnmod` | 12,335 B | `03576704157e22a76823ef38ddb45f43825b27fdb1e11d5fcdc8dafdb6c8e354` | 11 |

`cargo-horizon-mod check` → `ironfurnaces 4.3.2 (mod, API 0.2, both) …, no code:
content only` (`hmod-check.log`). The load-check places and gives the ids on
the shared `1d63e0a5` game with `--dev-mod content/ironfurnaces.hmod`, and the
same ids are **unknown** without the package (`Unknown block type
'ironfurnaces:iron_furnace'`), so the check is not vacuous.

The scaffold's `tools/test_template.py` is the template's raw-hook fixture: it
needs a workspace-root `native-hooks.json` and the scaffold ships none, so it
rejects a named-hook bundle with `E_HOOK_CATALOG`; `tools/test_stage.py` points
at the non-existent `ports/horizon`. The named-hook ladder used here is
`tools/horizon.py stage → check → test → build` (all green), which is the
campaign's `subagent-brief-template.md` command set. Both stale scripts are
shared with the other ports and are not used by this one.

## Harness addition

`/ironfurnaces info <x> <y> <z>` prints the tier, position, `burn`,
`cook`, and the input/fuel/output slots, e.g.
`ironfurnaces iron 0 64 -8 burn=1258/1280 cook=23/160
input=minecraft:raw_iron:1 fuel=none output=none`. The furnace menu alone
cannot expose progress headlessly, so this is the recorded test command
(precedent `/enderstorage info`). It is registered with
`register_commands`/`perform_command` and sent with `ctl chat "/ironfurnaces
info …"`.

## Gaps / deviations

1. **Eight tiers only.** Silver, allthemodium, vibranium, unobtainium and the
   rainbow furnace need other mods' materials; their assets are inert.
2. **Augments, factory, generator, wireless heater, settings GUI, auto IO,
   redstone modes and XP** are deferred. The furnace branch only.
3. **Light 13 when lit** (the `minecraft:furnace` template) vs upstream 14.
4. **Vanilla-furnace → copper/iron upgrades** are implemented (the source is
   read through the vanilla furnace block entity and its 3 slots restored) but
   the e2e exercises only copper→iron.
5. `jovial`/`type` states are declared and default to 0; the spooky/xmas
   cosmetics and the smoking/blasting augments do not set them.
6. The comparator uses the container path (furnace slot fullness), not
   upstream's settings-gated `getDirectSignal` modes.
7. No custom particles, sounds or animation; the furnace template's are used.
8. The `c:furnaces` tags list the out-of-scope items; the loader drops the
   unknown ids per `docs/mods.md`, so the in-scope tags still resolve.
9. Out-of-scope loot tables (silver/allthemodium/…/heater) are carried but
   have no blocks; they are inert.
10. The result slot is the vanilla furnace menu's result slot; a hopper takes
    from it through `outputs` (0/1 are inputs).

## 2026-11-10 — embedded content; one `.hnmod` is the deliverable

The built content mod (`content/ironfurnaces.hmod`) now travels inside the
bundle at `mixins/ironfurnaces/data/ironfurnaces-content.hmod`, is compiled in
with `horizon_client::native_data!("ironfurnaces", "ironfurnaces-content.hmod")`,
written once to `.horizon-cache/ironfurnaces-embedded-content.hmod` and appended
to the dev-mod list by the `embedded-content` `content_root` injection (HEAD,
cancellable; the AE2 pattern, proved first on `charginggadgets`).
`tools/package.py` packs `data/` and refuses an embedded file that differs from
`content/ironfurnaces.hmod`. One installed `.hnmod` installs the furnaces and the
code; the split pair is no longer a registry blocker.

Artifact: `ironfurnaces.hnmod` 155,236 B, SHA-256
`38c1b9177883f7a23f04c06decdd16a67fed3471e289d4567dc23f5c9b4af617`, 13 entries
(including `mixins/ironfurnaces/data/ironfurnaces-content.hmod`, 244,891 B);
`cargo horizon-mod check ironfurnaces.hnmod --kind native-mod` passes.
`content/ironfurnaces.hmod` stays in the port as the input of that copy, not as
a second deliverable.

In-game proof with no `--dev-mod`:
`ports/_shared/evidence/ironfurnaces/e2e-embedded.log` first runs the control (a
plain `.horizon-cache` file: no furnace item, the block stays air, so the
content provably comes from the bundle), then the full scenario plus a
byte-compare of the written file against `content/ironfurnaces.hmod`; it ends
`PASS` + `EXIT:0`. `e2e-embedded-selftest.log` ends `FAIL` + `EXIT:1`.
`check-e2e-logs.py ironfurnaces --strict` and `upstream_ready.py ironfurnaces`
are both green. Harness fixes this leg needed: `cleanup` now prints the
`EXIT:<status>` line `check-e2e-logs.py` reads (it was missing), plus the
control and embedded-content legs. No assertion was changed.

## Reviewer repairs (2026-11-11) — PR review items and what changed


Each item below is quoted from `ports/_shared/horizon-mods/reviews/pr-*-ironfurnaces.md` (the review is the specification), with what this repair did about it.

- **Reviewer:** licence evidence (entry says Apache-2.0, upstream branch says GPL-3.0)
  **Repair:** `LICENSE-NOTICE.md` records both: the exact jar `ironfurnaces-neoforge-1.21.1-4.3.2.jar` declares `license="Apache License Version 2.0"` (the artefact this port was written against), while upstream's 1.20.1 default branch says GPL-3.0. The port keeps Apache-2.0 and the Apache text.
- **Reviewer:** attribution
  **Repair:** `authors` now includes XenoMustache (the jar names Qelifern (pizzaatime) and XenoMustache); the entry links the absolute upstream URL.
- **Reviewer:** relative link
  **Repair:** Already absolute (`https://github.com/Qelifern/IronFurnaces`).
- **Reviewer:** registry artifact delivery
  **Repair:** **Staging (orchestrator, not ours)**: the artifact is not in registry release/staging as `<sha256>.<ext>`; the orchestrator answers it with `horizon-mods#686` (no write access to the registry's releases). Every repackaged artifact below has a fresh sha256 for that re-push, and the author release must be re-uploaded from the port repository.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Migration to the SDK format (0.2.0, 2026-11-18)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70, PR #17992) retired `.hnmod`: the registry
closed every `.hnmod` submission on 2026-11-18 with one reason, and an `.hnmod` no longer loads.
This port's former submission, **PR #799** (`ironfurnaces` 0.1.0), was closed by that purge.
**0.2.0** is the same behaviour republished as one flat SDK `.hmod`; the changelog text is at the
end of this section.

Pins: SDK nightly **`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (2026-11-18, `package_format` 6,
`content_api` "0.2"), mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, for game 26.3. The
pinned SDK is cached in-tree at `../_shared/sdk/0b14f8a/` and fetched into `.horizon/sdk/`
(gitignored) by the build. The reference recipes were `ports/imfast/notes.md`,
`ports/enderstorage/notes.md` and `ports/naturesaura/notes.md`.

### Done in this order

1. The retired paths were **moved** into `ports/_shared/evidence/ironfurnaces/retired-hnmod-0.1.0/`
   **before the first build**: `mixins/`, `compatibility.json`, `rust-toolchain.toml`, `content/`,
   `.github/`, `ironfurnaces.hnmod`, `tools/{audit,horizon.py,package.py,test_stage.py,test_template.py,stamp_license.py,hmod-load.sh,__pycache__}`;
   `Cargo.lock` was deleted (never packed). The retiree is evidence and stays.
2. `content/assets` → `assets/` and `content/data` → `data/` were copied out of that evidence copy;
   all **476** carried files diff clean against it (`sha256sum` of every file, size included:
   `CMP` empty, `sdk-content-carry` in the evidence folder).
3. `src/runtime.rs` was copied with `cp` and proved with `cmp` (sha256
   `2efd8c89bc21a5a4c6400d47724741c4968101a9acf01c4d009660841736bb29`), and `cargo test` ran on
   the new crate **before any glue existed** (14 tests).
4. The glue was written test-first (`todo!()` first: 2 glue tests failed with "not yet
   implemented", 20 passed), then implemented.

### File map (0.2.0)

| Old `.hnmod` layout | New SDK package |
|---|---|
| `horizon-mixin.toml` (`[mod]`, `[compatibility]`, 2 `[[module]]`, 7 `[[injection]]`) | `horizon-mod.toml` (id/name/version/api/side/capabilities + `[native]`) |
| `Cargo.toml` (`[lib] path = "mixins/ironfurnaces/runtime.rs"`, `[workspace] members = ["tools/audit"]`) | `Cargo.toml` (`[lib] path = "src/lib.rs"`, one dependency: `horizon-mod-api` from `.horizon/sdk/`) |
| `mixins/ironfurnaces/runtime.rs` (the module **and** the crate lib) | `src/runtime.rs` — **byte-identical**, `pub mod runtime;` at the crate root |
| `mixins/ironfurnaces/support.rs` (`ironfurnaces_state`) + 7 hook helper `.rs` files | `src/lib.rs` (the one `impl Hooks`, the `Furnace` Part) + `src/support.rs` (all the glue) |
| `mixins/ironfurnaces/data/ironfurnaces-content.hmod` + `embedded_content.rs` (AE2 pattern) | **gone**: code and content are one package, so there is nothing to embed |
| `content/` (`horizon-mod.toml`, `assets/`, `data/`, `ironfurnaces.hmod`) | package root: `assets/`, `data/` (the content half of the same `.hmod`) |
| `ironfurnaces.hnmod` (12,335 B, 13 entries, embeds the 244,891 B content) | `ironfurnaces.hmod` (276,098 B, 486 entries, native + content) |
| `compatibility.json`, `rust-toolchain.toml` | `[native]` in `horizon-mod.toml`; the pinned commit decides the toolchain |
| `tools/horizon.py`, `tools/package.py`, `tools/test_stage.py`, `tools/test_template.py`, `tools/stamp_license.py`, `tools/audit/`, `tools/hmod-load.sh`, `.github/` | **gone** (moved to evidence): staging, `.hnmod` packaging and the plugin-injection audit belong to the retired format; a native `.hmod` cannot load on an unmodded game, so the content load-check has no subject |
| `Cargo.lock` | not kept (packed → changes the artifact) |

**Kept and updated:** `tools/e2e.sh` (same scenario and assertions, now for a launcher-built game:
`GAME=`, optional `CONTROL_GAME=`, `SELFTEST=1`), `README.md`, `notes.md`, `FINDINGS.md`,
`VALIDATION.md`, `LICENSE`, `LICENSE-NOTICE.md`, `icon.png` (the published 128×128 one).

### Manifest mapping

- identity: `id = "ironfurnaces"` (also the resource namespace), `name`, `version = "0.2.0"`
  (**the port's** version, not upstream's 4.3.2), `authors = ["Qelifern (pizzaatime)",
  "XenoMustache", "AdLf0208"]` (the jar's two plus the port author).
- `api = "0.2"` (exact), `side = "both"` (single player's integrated server belongs to the client
  installation), `capabilities = ["registries"]` (the schema's one value; this package really does
  declare the eight blocks, their block entity type and the ten upgrade items).
- `[native] game = "26.3"`, `horizon = "0b14f8a…"`, `mixins = "e59da90…"` replace
  `[compatibility] horizon_revision` and the bundle's mixins revision — which **moved**
  (`5a64af93…` → `e59da909…`).
- `[mod] priority = 100` and the plan's ordering are gone; nothing here needed ordering.

### Helper → hook table

Each former `[[injection]]` helper and `[[module]]` is mapped; nothing was silently dropped.

| 0.1.0 `[[injection]]` / `[[module]]` (hook, API) | 0.2.0 | Mapping notes |
|---|---|---|
| `[[module]] runtime` (`ironfurnaces`, the Cargo lib) | `src/runtime.rs`, `pub mod runtime;` | byte-identical |
| `[[module]] state` (`ironfurnaces_state`) | `src/support.rs` | all the glue in one place |
| `embedded-content` (`content_root`, AE2 HEAD, cancellable) | **gone** | the flat `.hmod` carries `assets/`+`data/` itself |
| `block-entity` (`block_entity` 15, `block_entity.rs`) | the block entity **type** in `support::declare` (`block_entity_type("furnace").blocks(&[8 bare names]).build()`) | a declared type starts with the empty compound the old hook returned; no `block_entity` Part method is needed |
| `block-entity-ticks` (`block_entity_ticks` 15, `block_entity_ticks.rs`) | `Furnace::block_entity_ticks` → `event.ticks = true` | attached to each of the eight **blocks** (`block_part`), because this hook is keyed by block |
| `block-entity-container` (`block_entity_container` 16/17, `block_entity_container.rs`) | `Registrar::block_container(&block, support::container())` | a declaration, not a hook; per **block**, so eight calls |
| `block-entity-tick` (`block_entity_tick` 17, `block_entity_tick.rs`) | `Furnace::block_entity_tick` → `support::tick` | attached to the **type** (`block_entity_part`); one Part answers all eight tiers and reads the tier from the block |
| `right-click-block` (`right_click_block` 21, `right_click_block.rs`) | `Hooks::right_click_block` → `support::right_click` | pre-block, cancellable: the upgrade wins before the furnace opens its menu |
| `register-commands` (`register_commands` 8, `register.rs`) | `Hooks::register_commands` → `support::declare_commands` | `Command::new("ironfurnaces info <pos:block_pos>")` |
| `perform-command` (`perform_command` 8, `perform.rs`) | `Hooks::run_mod_command` → `support::run_command` | typed `CommandInvocation` (`<pos:block_pos>` → `CommandArgumentValue::BlockPos`), not a split line; the readout text is byte-identical |

`uses.json` in the package is the measured summary: **385 surface entries** — the six hooks the mod
answers (`block_entity`, `block_entity_ticks`, `block_entity_tick`, `right_click_block`,
`register_commands`, `run_mod_command`), `Hooks::register` with `BlockEntityTypeBuilder`,
`Registrar::{block_part, block_entity_part}` and `DefaultCapabilitiesRegistrar::block_container`,
the `horizon:items` + `registries` capabilities, both macros, and the handles this glue uses
(`LevelRef::{block, block_state, capability, recipe_for, set_block, spawn_item}`,
`BlockEntityRef::{data, item_slot}`, `PlayerRef::level`, `HostTransaction::transaction`,
`ItemPlace::PlayerHand`, `ItemStack::{same_item, same_components, set_count}`,
`Host::{item_burn_time, item_crafting_remainder, max_stack_size}`,
`BlockStatesServerHost::set_block_property`). The list is
`evidence/ironfurnaces/sdk-uses-summary.txt`.

### The ladder (all inside one build slot, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL=1`, no `--target-dir`)

There is **no staging step and no staged tree** for an SDK package: the SDK crate is compiled in
place against `.horizon/sdk/`, and `build-slot.sh` is used as the slot guard (its step names speak
the retired tool; here they only set the thread count).

| Step | Command | Result |
|---|---|---|
| runtime only, before glue | `cargo test --offline` | **14 passed**, 0 failed (`sdk-test-runtime.log`) |
| glue red | `cargo test --offline` with `todo!()` glue | **20 passed, 2 failed** — "not yet implemented" (`sdk-test-red.log`) |
| tests | `cargo test --offline` | **22 passed**, 0 failed (14 `runtime::`, 8 `support::`) — `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings — `sdk-clippy.log` |
| format | `cargo fmt --check` (never `--all`) | exit 0, empty diff — `sdk-fmt.log` |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | `SDK 0b14f8a … in ./.horizon/sdk`, `Built ./target/horizon-mod/ironfurnaces.hmod` — `sdk-build.log` |
| registry check | `cargo horizon-mod check ironfurnaces.hmod` | `ironfurnaces 0.2.0 (native-mod, format native-1/0b14f8a…/e59da90…, for 26.3)` / `276098 bytes, SHA-256 f13ed3cd…2194, unsigned`, **EXIT 0** — `sdk-check.log` |
| machine form | `cargo horizon-mod check … --json` | `{"ok":true,…,"kind":"native-mod","sha256":"f13ed3cd…","size":276098,"version":"0.2.0"}` — `sdk-check-json.log` |
| fits the pinned build | `cargo horizon-mod fits ironfurnaces.hmod --build nightly` | `Iron Furnaces:` / `0b14f8a  made for`, **EXIT 0** — `sdk-fits.log` |
| same package twice | `cargo horizon-mod build` again | **276,098 B**, sha256 `f13ed3cd…2194` both times, `cmp` identical — `sdk-build-second.log` |
| `runtime.rs` untouched | `unzip -p ironfurnaces.hmod src/runtime.rs \| sha256sum` | `2efd8c89…bb29` = the retired file and `src/runtime.rs` — `sdk-runtime-sha256.txt` |

The archive is **486 entries**: `horizon-mod.toml`, `Cargo.toml`, `LICENSE`, `LICENSE-NOTICE.md`,
`README.md`, `icon.png`, `assets/…` (398), `data/…` (78), `src/{lib,runtime,support}.rs`,
`uses.json`. **No `Cargo.lock`** (`sdk-archive.txt`).

### Traps this migration hit (the next port must know)

1. **`cargo test` before the glue, and a deliberate red run.** 14 runtime tests green with only
   `pub mod runtime;` in `lib.rs`; then the two `todo!()`-backed glue tests failed with "not yet
   implemented" (20 passed). Both logs are kept; the red one is evidence, not a mistake.
2. **`Compound::get` takes `&JavaString`, which is not exported.** `nbt.get(key)` does not compile
   (`E0308`); write `nbt.get(&key.into())` (the argument type infers `JavaString`). `insert` takes
   `key.into()`.
3. **A block's id is `level.block(host, pos).map(|key| key.id(host))`.** There is no
   `Host::block_key_id` (that name belongs to the *backend* trait); the `&dyn Host` surface offers
   `BlockKey::id(host)`.
4. **`drop_at` is not a mod's to call** — it lives on the hidden `ItemsBackendMut`. The supported
   route for a block that gives up a remainder is
   `LevelRef::spawn_item(host, x+0.5, y+1.0, z+0.5, stack, 10)` (vanilla's pickup delay for a
   block's drop), which is the same thing the 0.1.0 `game.spawn_item` did.
5. **`host.transaction(..)` needs `use mod_api::HostTransaction`** (it is a trait method; `E0599`
   otherwise).
6. **A block entity tick's `entity.id()` is the block entity *type*, not the block.** The 0.1.0
   glue read the tier straight off `entity.id`; here all eight tiers share one type
   (`ironfurnaces:furnace`), so the tier comes from the block at `event.pos`. The block is still
   in the world during its block entity's tick — only the entity is out.
7. **A vanilla furnace's slots are not readable through `BlockEntityRef::item_slot`** ("the entity
   is vanilla, not a configured mod holder" → `BlockEntityItemError::Unavailable`). The upgrade's
   vanilla source is read through the `ITEMS` capability by the vanilla `WorldlyContainer` faces:
   `Up` reaches the input, the horizontal faces the fuel, `Down` the output.
8. **The upgrade must be `right_click_block`, not `use_item_on`.** `use_item_on` fires *after* the
   block's own use — which for a furnace opens its menu — and never fires for an empty hand.
9. **`set_block_property` is a no-op for an unchanged value**, so `lit` needs no read of the current
   state (0.1.0 read the state's `lit` property first and wrote only on a change). The block entity
   stays, which is what a furnace's own `setLit` relies on.
10. **`block_container` is per block, `block_entity_part` is per type, `block_part` is per block.**
    Eight container declarations and eight `block_part` attachments (the ticks hook is keyed by
    block) against one `block_entity_part` (the tick hook is keyed by type). Getting this wrong is
    silent: the furnace simply never ticks.
11. **Format only `src/lib.rs` and `src/support.rs`** — `rustfmt --edition 2024 <files>` — because
    `cargo fmt` would also rewrite `src/runtime.rs`, which must stay byte-identical; `cmp` after.
12. **`rm -f Cargo.lock` right before each build**, twice, and `cmp` the two artifacts: a packed
    lock changes the sha256 (here `f13ed3cd…2194` both times).
13. **`cargo horizon-mod check` with no file compiles the wasm target.** `check <file.hmod>` for the
    package; `cargo check`/`cargo test` for the native build.
14. **`BUILD_LOCAL=1`.** `build-slot.sh` forwards compile steps to the second machine automatically,
    which has no copy of this port: the first run failed with
    `cd: ports/ironfurnaces: No such file or directory` on the far box.
15. **The 0.1.0 e2e cannot run the new package.** It drives a game built by `tools/horizon.py` with
    the bundle compiled in and a `--dev-mod content` folder; the SDK package is built and run by
    `horizon-launcher native-build`, which is not installed in this environment. `tools/e2e.sh` now
    takes `GAME=`/`CTL=` (and an optional `CONTROL_GAME=`), keeps `SELFTEST=1`, and no 0.2.0 in-game
    leg is claimed.

### Behaviour that changed with the format (deliberate, and why)

- **`mark_modified` is gone.** 0.1.0 inserted the chunk into `game.world.modified` by hand because a
  tick's own writes were not otherwise saved. The SDK's default `BlockEntityTickReply::Changed`
  does exactly that, so the tick writes its compound/slots and leaves the reply alone.
- **The creative check is gone.** 0.1.0 read `game.native_acting_player().game_mode == 1` before
  taking an upgrade item; `ItemPlace::PlayerHand::extract` already gives without losing anything for
  a creative player, so the port takes one item through the documented path and the API decides.
- **One block entity type for eight blocks.** Observably identical (same ids, same states, same
  slots); it is how the SDK spells "these blocks have this entity".
- **The readout is byte-identical** (`ironfurnaces <tier> <x> <y> <z> burn=…/… cook=…/… input=…
  fuel=… output=…`), so the 0.1.0 e2e assertions still match.
- **The menu data slots are still written** (`data[0..4]` = burn, burn total, cook, cook total) for
  the vanilla furnace menu's flame and arrow, exactly as 0.1.0 did.

### Gaps after the migration

Everything in the 0.1.0 feature gaps above still stands (eight tiers only; augments, factory,
generator, settings GUI, auto IO and XP deferred; lit light 13; the comparator is the container
path; no custom particles/sounds; inert out-of-scope assets and loot). Added by this format:

1. **No in-game re-run in this environment** — no `horizon-launcher` here, so no game carries this
   package. The 0.1.0 runs in `../_shared/evidence/ironfurnaces/` (`e2e.log`, `e2e-embedded.log`,
   `selftest.log`, `e2e-embedded-selftest.log`) stand as the behaviour's evidence for a
   `src/runtime.rs` that did not change; what changed is the *transport* of the same calls.
2. **A block's drop has vanilla's own motion and pickup delay.** The remainder of a fuel item that
   is not the last one in its stack is now spawned with `spawn_item` (up and a little either way,
   pickup delay 10); 0.1.0 passed a zero velocity. Not observable in carried content: every vanilla
   fuel with a crafting remainder (buckets) has a max stack of 1, so the branch needs a modded fuel.
3. **No log route.** The SDK exports no logger and a mod may not add a crate, so a refused block
   state or a failed write is silent (the 0.1.0 code had none either).

`## Upstream defects fixed`: none found in this migration. The 0.1.0 defect findings (if any) are
unchanged.

### Changelog for the resubmission (supersedes #799)

> Supersedes **#799**, closed on 2026-11-18 because Horizon retired the `.hnmod` container
> (#16941; PR #17992 cleans up the old files). 0.2.0 is the flat SDK package: `api = "0.2"`,
> `[native]` pinned to nightly `0b14f8acfd97fa2c750e42795249dcc981178ca4` and mixins
> `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, for 26.3. The seven old injections became six typed
> hooks (`block_entity`, `block_entity_ticks`, `block_entity_tick`, `right_click_block`,
> `register_commands`, `run_mod_command`) plus one `Registrar::block_container` declaration per
> tier; the embedded-content injection is gone because one package now carries the code *and* the
> furnaces, their recipes, loot, tags and lang; `src/runtime.rs` and its 14 tests are unchanged,
> byte for byte. Package: 486 entries, **276,098 B**, sha256
> `f13ed3cdd0c9edd4b28f1b4a7560fb0cde93cc9fbc636e0e1741b78f50502194`; `check` and `fits` exit 0.
> No 0.2.0 in-game run: the launcher is not installed here.

### Publication route (campaign ruling 2026-11-18)

The submission form is gone; publishing is now `horizon-rust/horizon-mods#1147` — the artifact is
attached to a release of the author's own repository under the entry's exact `file` name, a PR adds
the `[[versions]]` record and links the file, and a **maintainer** runs `scripts/stage.sh` (a red
`check` before that is the expected `fetch.sh` failure). The orchestrator's
`python3 ports/tools/publish-ready.py ironfurnaces` does the bookkeeping; this job owns no
submission. Still **local-only** until the maintainer approves publishing.

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-port

## Review fixes (2026-11-18) — registry source review #1238 (held)

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

File: `var/review-all/1238-ironfurnaces.md` (**held until fixed: this blocked listing**). Package
**0.2.1**, `ironfurnaces.hmod` 276,980 B, sha256
`0b2a1f2b582c401b92930ecd864d74a057f4f3f47be402c93d2e186f4d7187f1`.

1. **`src/support.rs:404`/`:274` an upgrade snapshotted the furnace's inventory and called
   `set_block` with normal removal side effects, so the old container spilled its contents while
   the snapshot was restored into the replacement — every upgrade duplicated its inventory.**
   The replacement now uses `upgrade_flags()`: neighbours and clients, plus
   `SKIP_BLOCK_ENTITY_SIDE_EFFECTS`, which suppresses the removed block entity's spill; the
   snapshot is restored once, by the new block entity's first tick. Pinned by
   `an_upgrade_replaces_the_block_without_spilling_the_old_container` (watched red with the old
   flags) and in game by the upgrade phase asserting zero item entities beside the upgraded
   furnace and the contents present exactly once (`input=minecraft:raw_iron:2`, `fuel=…coal:1`).
2. **`src/support.rs:513` the public coordinate readout exposed another furnace's input, fuel and
   output anywhere in the level.** `info` is declared `Command::op(…, 2)` and its body re-checks
   `may_read(permission)`; a non-furnace still answers the generic `No Iron Furnace there.`
   Pinned by `the_readout_needs_an_operator` and the in-game de-op phase. `cargo test`: **24
   passed**.

**Found by the in-game leg (fixed here, not in the reviewer's list).**

- The Part was registered twice (`block_part` per tier *and* `block_entity_part`, which already
  covers the type's blocks), so the game refused it — the 0.2.0 package could not load. It is
  attached once, through the type.
- Three carried recipes (`furnaces/copper_furnace`, `upgrades/upgrade_copper`,
  `upgrades/upgrade_iron2`) still carried NeoForge load conditions (`neoforge:tag_empty`), which
  the target version refuses as a hard data error. They are rewritten without the conditions: a
  recipe whose tag is empty simply never matches, which is what the condition expressed.

In-game: `PASS` + `E2E EXIT:0` (`ports/_shared/evidence/ironfurnaces-e2e/e2e-launcher.log`), control
`EXIT:1`. The upgrade phase now also asserts **zero item entities** beside the upgraded furnace
(the spill the reviewer found) and the de-op phase is the readout gate.

## Review fixes (2026-11-21) — #1238 second review: 0.2.2

Skills: superpowers/using-superpowers,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/round-1121/brief-ironfurnaces-0.2.2.md`; review at `1433d37e` (2026-11-20 22:36, `#1238`).
Package **0.2.2**, `ironfurnaces.hmod` **281,821 B**, sha256
`71590264a3b1857466ff1b032856e1990fc2427ab564667e247438662b1250d7`, **487 entries**, no packed
`Cargo.lock`. Pin unchanged (`0b14f8a` + `e59da90`, for 26.3); `src/runtime.rs` byte-identical
(`2efd8c89bc21a5a4c6400d47724741c4968101a9acf01c4d009660841736bb29`, also inside the archive).

### 1. The upgrade's transfer is atomic (reviewer finding 1)

**The bug.** The click snapshotted the old inventory, called `set_block`, and restored the snapshot
from the replacement's first tick. A second upgrade before that tick snapshotted the already-empty
replacement; on tick the first snapshot was taken, its tier no longer matched, and it was
discarded — then the empty one was restored. All three slots lost.

**Mechanism chosen — the contents move with the block, in the handler.** `apply_upgrade` writes
the captured contents into the replacement's block entity **in the same call**, in one
`host.transaction`: `BlockEntityRef::set_item_slot` for the three slots and `merge_data` for
`BurnTime`/`BurnTimeTotal`/`CookTime`/`CookTimeTotal`. The transaction is all-or-nothing, so a
replacement that cannot take them is left untouched. Only when that write fails (no block entity
yet, or a stale handle) are the contents queued for the replacement's first tick — and that
fallback keeps **one entry per position** (`Queued::replace`), carries the *earlier* snapshot
forward (`Queued::peek`), and the tick takes only the entry queued for the block standing there
(`Queued::take_for`), so a tier mismatch can never discard contents. Both halves are
regression-tested; the in-game assertion reads the replacement's slots **inside the same server
call**, which is what proves the atomic path (not the fallback) ran.

**Red, unit (`sdk-test-red-0.2.2.log`), before the fix:**

```
test support::tests::a_second_upgrade_before_the_tick_carries_the_first_snapshot ... FAILED
...
thread 'support::tests::a_second_upgrade_before_the_tick_carries_the_first_snapshot' panicked at src/support.rs:883:9:
assertion `left == right` failed: the second upgrade carried the empty replacement instead of the first snapshot
  left: []
 right: ["minecraft:raw_iron:2", "minecraft:coal:1", "minecraft:iron_ingot:1"]
...
test result: FAILED. 24 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
```

**Red, in game, against the pre-fix transfer** (`../_shared/evidence/ironfurnaces-e2e/e2e-launcher-prefix-red.log`;
a scratch copy of this port with today's transfer, the same harness command, two upgrades in one
server call, the same e2e script):

```
  info(20,64,-8) before the two upgrades: ironfurnaces copper 20 64 -8 burn=1250/1440 cook=11/180 input=minecraft:raw_iron:2 fuel=minecraft:coal:1 output=minecraft:iron_ingot:1
  ironfurnaces upgrade 20 64 -8 steps=2 block=ironfurnaces:gold_furnace slots=none,none,none
FAIL: the two upgrades did not move the contents into the replacement in the same operation: ironfurnaces upgrade 20 64 -8 steps=2 block=ironfurnaces:gold_furnace slots=none,none,none
EXIT:1
```

The reply is read inside the upgrade's own call, so `slots=none,none,none` is the defect itself:
the pre-fix transfer had queued the contents for a tick that had not come. (The earlier pre-fix
run of the same copy, before this assertion existed, failed one step later on the post-tick
`info` with `input=none fuel=none output=none` — the same loss seen from the player's side.)

**Green, in game, 0.2.2** (`../_shared/evidence/ironfurnaces-e2e/e2e-launcher.log`):

```
  ironfurnaces upgrade 20 64 -8 steps=2 block=ironfurnaces:gold_furnace slots=minecraft:raw_iron:2,minecraft:coal:1,minecraft:iron_ingot:1
  block(20,64,-8) after two upgrades in one tick: ironfurnaces:gold_furnace
  info(20,64,-8) after two upgrades in one tick: ironfurnaces gold 20 64 -8 burn=1228/1440 cook=33/120 input=minecraft:raw_iron:2 fuel=minecraft:coal:1 output=minecraft:iron_ingot:1
  item entities beside the twice-upgraded furnace: 0
```

The reply line is read inside the upgrade's own server call: the slots are already in the
replacement before any tick, and the burn/cook state moved with them. `SELFTEST=2` inverts that
assertion and the leg ends `EXIT:1` (`e2e-launcher-selftest-upgrades.log`).

### 2. Game mode first (reviewer finding 2)

`right_click` asks the game mode before it reads, replaces or consumes anything:
`may_replace(mode, may_use)` — `Spectator` never replaces; `Adventure` only where
`PlayerRef::may_use_item_at` (the check `ItemStack.useOn` runs) allows the item at that block;
`Survival`/`Creative` always may. The click's face normal is mapped to `BlockFace` for that call.

Red, unit (`sdk-test-red-0.2.2.log`): `assertion failed: !may_replace(GameMode::Spectator, None)`.

Green, in game (`e2e-launcher.log`) — one furnace, one held upgrade item, three modes:

```
  block(24,64,-8) after a spectator's click: ironfurnaces:copper_furnace
  info(24,64,-8): ironfurnaces copper 24 64 -8 burn=0/0 cook=0/180 input=minecraft:raw_iron:1 fuel=none output=none
  a spectator's upgrade item: 1 -> 1
  block(24,64,-8) after an adventure player's click: ironfurnaces:copper_furnace
  block(24,64,-8) after a survival player's click: ironfurnaces:iron_furnace
  a survival player's upgrade item: 1 -> 0
```

The survival click is the differential: the guard is not simply refusing everything. The adventure
click opened the furnace's own menu (`screen: container` in the transcript), which is the game's
own use, not the upgrade.

### 3. Upstream's NOTICE travels in the package (reviewer finding 3)

`NOTICE.txt` at the package root reproduces upstream's own `NOTICE.txt` verbatim (NeoForge,
MinecraftForge, Forge, Actually Additions, Extra Utilities 2, McJty, CoFH, Minecraft) and records
that Apache-2.0 section 4(d) is why it travels; `LICENSE-NOTICE.md` points at it. The SDK packs a
root file whose name starts with `NOTICE` (`horizon-mod-package`'s `source_file`), so it is inside
the archive, not only beside the source (`sdk-archive.txt`):

```
$ unzip -p ironfurnaces.hmod NOTICE.txt | grep -nE 'NeoForge|MinecraftForge|Forge|Actually Additions|Extra Utilities 2|McJty|CoFH|Minecraft'
14:- NeoForge
15:- MinecraftForge
16:- Forge
17:- Actually Additions
18:- Extra Utilities 2
19:- McJty
20:- CoFH
21:- Minecraft
$ unzip -p ironfurnaces.hmod LICENSE | head -2
Apache License
Version 2.0, January 2004
```

The e2e asserts the credits inside the archive before it launches the game (`e2e-launcher.log`
line 5), so a package rebuilt without them fails the leg.

### Harness addition (this slice)

`/ironfurnaces upgrade <pos> <steps>` (operator level 2, beside `/ironfurnaces info`): applies
`steps` upgrades of the jar's chain at one position **inside one server call** and reports the
replacement's slots as they are then. A headless client cannot deliver two clicks in one tick (a
click is a client input answered two ticks later), so this is the only way to exercise the
reviewer's ordering deterministically. It shares `apply_upgrade` with the click, consumes no item,
and `next_tier` follows the jar's registration order (diamond's first upgrade is emerald).

### Ladder (this slice)

| Step | Command (through `build-slot.sh`) | Result |
|---|---|---|
| red | `cargo test --offline` | **24 passed, 2 failed** — the two new tests (`sdk-test-red-0.2.2.log`) |
| tests | `cargo test --offline` | **28 passed, 0 failed** (`sdk-test.log`) |
| fmt | `rustfmt --check src/{lib,support}.rs` + `cargo fmt --check` | exit 0 (`sdk-fmt.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings (`sdk-clippy.log`) |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` (twice) | 281,821 B, `cmp` identical, sha256 `71590264…50d7` (`sdk-build.log`, `sdk-build-second.log`) |
| registry check | `cargo horizon-mod check ironfurnaces.hmod` | `ironfurnaces 0.2.2 (native-mod, format native-1/0b14f8a…/e59da90…, for 26.3)`, 281821 bytes, `EXIT:0` (`sdk-check.log`, `sdk-check-json.log`) |
| fits, the pin | `cargo horizon-mod fits ironfurnaces.hmod --build 0b14f8a` | `0b14f8a  made for`, `EXIT:0` (`sdk-fits.log`) |
| fits, a different build | `cargo horizon-mod fits ironfurnaces.hmod` (newest nightly) | `0a875da  fits`, `EXIT:0` (`sdk-fits-other.log`) |
| in-game | `launcher-game.sh build` + `build-slot.sh run --step e2e -- tools/e2e.sh` | `PASS` + `EXIT:0` (`e2e-launcher.log`) |
| in-game red | the same leg on the pre-fix transfer | `FAIL` + `EXIT:1` (`e2e-launcher-prefix-red.log`) |
| control | the same leg on the unmodified Nightly | `EXIT:1` (the ids are unknown; `e2e-launcher-control.log`) |
| selftest | `SELFTEST=1` / `SELFTEST=2` | `EXIT:1` each (`e2e-launcher-selftest.log`, `-selftest-upgrades.log`) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=5 ok=5`, exit 0 |
| package audit | `verify-sdk-package.py ironfurnaces` | **1/1** |

### Traps this slice hit

1. **`launcher-game.sh` can export a stale build when two builds share a manifest.** Its
   `built_tag` falls back to the newest installed `native-*` version whose `horizon-mod.toml` is
   byte-identical to the port's, and it does **not** compare `src/`. The pre-fix scratch copy had
   the same manifest, so after the fix `build` exported the pre-fix game and the green leg failed
   with the bug — a real trap, not a flake. Remedy: delete the scratch copy's version tags
   (`rm -rf ~/.cache/horizon-e2e/root/data/horizon-launcher/versions/native-0b14f8a-<hash>`), or
   verify the export directly:
   `grep -c install_contents ~/.cache/horizon-e2e/0b14f8a/ironfurnaces/horizon-native-mods/ironfurnaces/src/support.rs`
   must be non-zero and `let _ = install_contents` must be absent.
2. **`cargo clippy`/`cargo test` write a `Cargo.lock`, and the packer ships a root `Cargo.lock`**
   (`source_file` accepts it). `rm -f Cargo.lock` right before each `cargo horizon-mod build`, and
   leave the port without one; the artifact is 487 entries with none.

### Coverage (parity rule)

| Family (jar) | Result |
|---|---|
| smelting with fuel, tier speed, coal-scaled burn | tested (`e2e-launcher.log`: netherite finishes before iron, iron later, `burn=…/…`) |
| no-fuel and non-smeltable controls | tested (both stay `cook=0/…`, no output) |
| vanilla furnace menu, 3 slots, result withdrawal | tested (`screen=container`, 3 slots, ingot withdrawn to the inventory) |
| tier upgrade by right-click, contents + progress kept, item consumed | tested (`block=iron_furnace`, `input=raw_iron:2`, item 1→0, 0 spilled) |
| two upgrades before a tick | tested (slots read inside the call, post-tick `info`, `SELFTEST=2` inverts it, and the pre-fix run fails) |
| spectator / adventure / survival guard | tested (three modes, survival is the differential) |
| `/ironfurnaces info` operator gate | tested (de-op refusal, then the readout as an operator) |
| third-party credits inside the package | tested (`unzip -p … NOTICE.txt` asserted in the leg) |
| `lit` block state | tested (the block states in every transcript carry `lit=true/false`) |
| carried recipes (8 tier + 10 upgrade + 2 furnaces) | tested in game from 0.2.3 (`e2e-launcher.log`: 20/20 shaped recipes craft, exact output id/count, exact ingredients consumed, lone stick empty) |
| comparator output | not tested (the container path is vanilla's) |
| augments, factory, generator, settings GUI, auto IO, redstone modes, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## 0.2.3 — command-source game-mode gate + all carried recipes in game (2026-11-24)

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-review

Brief: `var/wave-1121/brief-ironfurnaces.md`. **Update** to the entry on open PR #1238 (0.2.2 is
staged there, not yet on `main`); no second PR. Pin moved to SDK nightly
`0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`
(was `0b14f8a`), game 26.3. Class `content`, tier `machines` (ledger authority), `machines` approach
per `horizon/docs/modpacks.md`. First gate (`../_shared/evidence/ironfurnaces/gate-first-0.2.3.log`):
`CommandSource::Player`, `PlayerRef::game_mode`, `GameMode`, the ctl crafting grid and all 20
recipe JSONs plus their tags exist at the pin — no `blocked(<symbol>)`.

Package: `ironfurnaces.hmod` **283,005 B**, SHA-256
`700ef7255f0b949a658dfca4256ef4a2e7364883b5c88f8d801aab7cb37b6cd3`, **487 entries**, no
`Cargo.lock`; `runtime.rs` stays byte-identical (`2efd8c89…bb29`). `name = "Iron Furnaces"`.

### 1. The itemless command now checks its source (reviewer #1238 follow-up)

The bug: `/ironfurnaces upgrade <pos> <steps>` called `upgrade_steps` → `apply_upgrade` with only
an operator check. A spectator operator could replace a furnace. The click path already had
`may_replace`; the command had none.

A pure rule in `src/support.rs` — `UpgradeActor` (Console, Spectator, Adventure, Survival,
Creative, UnknownPlayer) and `may_upgrade_command` — decides before any write; `upgrade_actor`
maps `CommandSource::Player`'s `game_mode` and treats every non-player source (console,
command block, function, minecart) as trusted. **Adventure's explicit itemless rule:** refused,
because the click rule's `mayUseItemAt` needs a held item and the command has none.
A player whose mode cannot be read fails closed. The refusal names the mode and position.

Red, pure (`../_shared/evidence/ironfurnaces/sdk-test-red-upgrade-gamemode.log`): **28 passed,
6 failed**, one per source kind, all
`not yet implemented: 0.2.3: the command-source game-mode gate is not implemented yet`.

Green in game (`../_shared/evidence/ironfurnaces-e2e/e2e-launcher.log`):

```
  spectator command reply: ironfurnaces upgrade 20 64 0 refused: spectator mode cannot replace a furnace
  info(20,64,0): ironfurnaces copper 20 64 0 burn=0/0 cook=0/180 input=minecraft:raw_iron:1 fuel=none output=none
  adventure command reply: ironfurnaces upgrade 20 64 0 refused: adventure mode cannot replace a furnace
  survival command reply: ironfurnaces upgrade 20 64 0 steps=1 block=ironfurnaces:iron_furnace slots=minecraft:raw_iron:1,none,none
  block(20,64,0) after the console's command: ironfurnaces:gold_furnace
```

The survival/console legs are the differentials: the guard does not simply refuse everything.
`SELFTEST=upgrade-gamemode` inverts the refusal and ends `EXIT:1`
(`e2e-launcher-selftest-upgrade-gamemode.log`).

### 2. All 20 carried recipes proved in a crafting table (notes.md:689)

`tools/craft_check.py` reads each recipe's own JSON from `data/ironfurnaces/recipe/`, resolves a
tag key to one concrete member, gives the exact ingredient counts, fills slots 100–108 as the
pattern says, and asserts result slot 200's id/count, the ingredients consumed to zero, and a
no-recipe differential. All **8 tier + 10 upgrade + 2 alternate furnace** recipes pass; a lone
stick matches nothing. `CRAFT_SELFTEST=1` inverts the first result and ends `EXIT:1`.

**Upstream/carry defect fixed:** `data/ironfurnaces/recipe/furnaces/copper_furnace.json` was the
only one of the 20 still in 1.21.1 ingredient shape (`"#": {"tag": "c:ingots/copper"}`,
`"X": {"item": "minecraft:furnace"}`); 26.3 accepts only the `#tag`/`item` string form, so that
recipe never matched and the first in-game craft returned `result=null`. It is rewritten to
`"#": "#c:ingots/copper"`, `"X": "minecraft:furnace"`, matching every other carried recipe. A
user would notice the copper furnace being craftable again. The invalid "one copper ingot is no
recipe" negative control was also replaced: at 26.3 a lone copper ingot is a vanilla 1→9 nugget
recipe, so the differential now uses one stick.

### Ladder

| Step | Command (through `build-slot.sh`, no `BUILD_LOCAL=1`) | Result |
|---|---|---|
| gate + red | see above | 6 red failures for 6 source kinds |
| tests | `cargo test --offline` | **34 passed**, 0 failed (`sdk-test.log`, regenerated after the final build) |
| fmt | `rustfmt --edition 2024 --check src/{lib,support}.rs` | exit 0 (`sdk-fmt.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings (`sdk-clippy.log`) |
| build ×1 | `rm -f Cargo.lock && cargo horizon-mod build` | 283,005 B, sha `700ef725…cd3`, 487 entries (`sdk-build.log`) |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `0.2.3 … native-1/0a875da…/e59da90…`, `EXIT:0` (`sdk-check.log`) |
| fits, pin | `cargo horizon-mod fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` (`sdk-fits.log`) |
| fits, other | `cargo horizon-mod fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` (`sdk-fits-other.log`) |
| game build | `launcher-game.sh build ironfurnaces --port ports/ironfurnaces` | `Compiling ironfurnaces (1 of 1)`; stale `native-0a875da-b8b66a8f6eb0` removed first |
| in-game | `launcher-game.sh env` + `build-slot.sh … -- tools/e2e.sh` | `PASS` + `EXIT:0` (`e2e-launcher.log`), control leg inside it |
| fail-capable | `SELFTEST=1`, `2`, `upgrade-gamemode`, `CRAFT_SELFTEST=1` | `EXIT:1` each (four logs, named above) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=7 ok=7 missing-exit=0 bad-exit=0` |

**Traps worth keeping:** `HORIZON_SDK_BASE` must point at a local signed-SDK mirror
(`.sdk-mirror/`, copied from `ports/_shared/sdk/0a875da/`) because the GitHub SDK/release API
answers 404 here — the in-tree cache plus that env var builds the package. `cargo horizon-mod`
forwards fine with a *relative* `--port` and a cwd already inside the port (an extra `cd
ports/ironfurnaces` in the forwarded command fails on the far box). `fits --build <short>` resolves
via the 404 API; pass the **full 40-hex sha** and it reads the cached surface. Docs were edited
before the final rebuild, and the built archive was copied from `target/horizon-mod/` to the
port root so `verify-sdk-package.py` sees the final tree.

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| every carried recipe: 8 tier + 10 upgrade + 2 alternate furnace | tested (`e2e-launcher.log`, 20/20 crafts with exact outputs and consumed inputs) |
| itemless `/ironfurnaces upgrade` source kinds | tested (spectator/adventure refused with parsed reply, survival and console upgrade, `SELFTEST=upgrade-gamemode`) |
| comparator output | not tested (the container path is vanilla's) |
| augments, factory, generator, settings GUI, auto IO, redstone modes, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## 0.2.4 — settings-gated comparator output (2026-11-25)

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** to the entry on open PR #1238 (0.2.3 is verified but the upstream release/registry API
answers 404 here, so no registry or PR call was made by this job). Pin unchanged:
`0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`,
game 26.3. Class `content`, tier `machines`, `machines` approach per `horizon/docs/modpacks.md`.
First gate: `../_shared/evidence/ironfurnaces/gate-first-0.2.4.log` — the artefact and the pin's
`has_analog_output`/`analog_output`/`is_signal_source`/`block_signal` hooks are both present and
stamped; no `blocked(<symbol>)`.

### The formula as read from the artefact (commit `41fde020`, tag 4.3.2)

`blocks/furnaces/BlockIronFurnaceBase.java`:

- `:305-343` `getComparatorInputOverride`: `te.isFurnace()` → slots `[0,1,2]`; the generator
  (`6`) and factory (`7..18`, tier-gated) slot sets are out of scope, so **every tier uses the
  same three slots and the formula is tier-independent** for our eight furnaces.
- `:345-363` `getRedstoneSignalFromContainer`: `i` counts non-empty slots;
  `f = Σ count / min(container.getMaxStackSize(), item.getMaxStackSize())`;
  `f /= slots.size()` (3); `return floor(f * 14.0F) + (i > 0 ? 1 : 0)`.
  One full 64-stack → 5, three full → 15, one item → 1, empty → 0.
- `:378-387` `calculateOutput`: `j = furnaceSettings[9]` (subtract); if `setting[8] == 4` then
  `max(i - j, 0)`, else `i`.
- `:389-427` `isSignalSource`/`getSignal`/`getDirectSignal`: `mode = furnaceSettings[8]`;
  modes 0/1/2 answer 0, every other mode answers `calculateOutput`.
- `util/FurnaceSettings.java:33-34`: `redstoneSettings = {0,0}` — default mode 0, subtract 0.

### What changed

- `src/support.rs`: two pure rules — `comparator_fullness` (the 3-slot formula, with the item's
  own max stack in the denominator) and `gated_signal` (0/1/2 dark, 3 the fullness, 4 minus
  subtract, any other mode the plain path) — plus a `LazyLock<Mutex<HashMap>>` mirror published
  from every furnace tick with an `OutputSignal` neighbour update on change. The pin's redstone
  hooks receive a `&dyn LevelHost` that cannot resolve a block entity from a position, so the
  actuallyadditions/functionalstorage mirror pattern is used. Saved keys `RedstoneMode` and
  `RedstoneSubtract` (default 0) stand in for the jar's `Redstone` int array.
- `src/lib.rs`: the `Furnace` Part now answers `has_analog_output`, `analog_output`,
  `is_signal_source` and `block_signal`. No new block entity and no new hook type: the Part is
  attached once, through the block entity type as before.
- `/ironfurnaces redstone <pos> <mode> [subtract]` (operator level 2) is a documented extension
  for the missing settings GUI; it writes the two keys and re-publishes the strength in the same
  call. `src/runtime.rs` stays byte-identical (`2efd8c89…bb29`, also inside the archive).
- An upstream-derived nuance pinned by a test: a max-1 item (a bucket) divides by `min(64,1)=1`,
  so a single bucket fills a whole slot unit (reads 5), exactly like a full max-64 stack. A
  "64 buckets" case is impossible in game; the first test draft asserted it and was corrected.

### Red and green

Pure red (`../_shared/evidence/ironfurnaces/sdk-test-red-comparator.log`): **34 passed, 7 failed**,
every failure `not yet implemented: 0.2.4: …` from the two `todo!()` stubs. Green (`sdk-test.log`):
**41 passed, 0 failed**. fmt and clippy: exit 0, 0 warnings.

### In-game assertion (quoted from `../_shared/evidence/ironfurnaces-e2e/e2e-launcher.log`)

```
  settings reply: ironfurnaces redstone 8 100 -5 tier=iron mode=4 subtract=2
  wire states: mode0=minecraft:redstone_wire[east=side,north=none,power=0,...] mode3=...power=5,...
               sub=...power=3,... empty=...power=0,... vanilla=...power=5,...
  parsed signals: mode0=0 mode3=5 subtract=3 empty=0 vanilla=5
  the gate is the difference: the same full slot reads 5 in mode 3 and on a vanilla furnace, 0 in
  mode 0 and when empty, and 3 with subtract 2
PASS: … the settings-gated comparator read a full slot as 5 in mode 3 and 0 in mode 0 while a
      vanilla furnace read 5 and an empty furnace 0, and the package carries upstream's NOTICE
EXIT:0
```

The vanilla furnace at x=16 with the same full stack reads 5 (its own container path), while our
mode-0 furnace beside it reads 0 — that is the differential proving the gate overrode the
template's vanilla behaviour. x=12 is empty but in mode 3 and reads 0 (uncharged control).
`SELFTEST=comparator` inverts the mode-3 assertion and ends `EXIT:1`
(`e2e-launcher-selftest-comparator.log`). The first attempt had all five wires reading air;
`comparator-probe{,2,3}.{sh,log}` in `../_shared/evidence/ironfurnaces/` measured the cause —
a comparator or wire with air below reverts to air at this pin, while the same blocks on a stone
floor stay (actuallyadditions' arena also floors y=99). The red run is kept as
`e2e-launcher-nofloor-red.log`; the harness now fills y=99 with stone before the row at y=100.

### Ladder

| Step | Command (through `build-slot.sh`, no `BUILD_LOCAL=1`) | Result |
|---|---|---|
| gate + red | see above | 6 red failures → 7 with the settings command |
| tests | `CARGO_INCREMENTAL=0 cargo test --offline` | 41 passed (`sdk-test.log`, regenerated after the final build) |
| fmt | `rustfmt --edition 2024 --check src/{lib,support}.rs` | exit 0 (`sdk-fmt.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings (`sdk-clippy.log`) |
| build | `rm -f Cargo.lock && HORIZON_SDK_BASE=.sdk-mirror cargo horizon-mod build` | 287,728 B, sha `d8f8e14e…fe7d1e0`, 487 entries (`sdk-build.log`) |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `0.2.4 … native-1/0a875da…/e59da90…`, `EXIT:0` (`sdk-check.log`) |
| fits, pin | `cargo horizon-mod fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for` (`sdk-fits.log`) |
| fits, other | `cargo horizon-mod fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits` (`sdk-fits-other.log`) |
| game build | `launcher-game.sh build ironfurnaces --port ports/ironfurnaces` | `Compiling ironfurnaces (1 of 1)`, `native-0a875da-5c5dcbd86801` (`launcher-build.log`) |
| in-game | `launcher-game.sh env` + `build-slot.sh … -- tools/e2e.sh` | `PASS` + `EXIT:0` (`e2e-launcher.log`), control leg inside it |
| fail-capable | `SELFTEST=1`, `2`, `upgrade-gamemode`, `comparator`, `CRAFT_SELFTEST=1` | `EXIT:1` each (five logs, regenerated on the final binary) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=9 ok=9 missing-exit=0 bad-exit=0` |
| package audit | `verify-sdk-package.py ironfurnaces` | **1/1** (incl. `package matches the tree`, R9, skills gate) |

Package: `ironfurnaces.hmod` **287,728 B**, SHA-256
`d8f8e14e67b25c73abc3396b7c06511c06f8465f6dc7fa647e0a666bbe7fd1e0`, **487 entries**, no packed
`Cargo.lock`. **Not published** by this job.

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| every carried recipe: 8 tier + 10 upgrade + 2 alternate furnace | tested (`e2e-launcher.log`, 20/20 crafts with exact outputs and consumed inputs) |
| itemless `/ironfurnaces upgrade` source kinds | tested (spectator/adventure refused with parsed reply, survival and console upgrade, `SELFTEST=upgrade-gamemode`) |
| comparator output / redstone modes 0–4 | tested (`e2e-launcher.log`: 0/5/3/0/5 across mode0/mode3/subtract/empty/vanilla; `SELFTEST=comparator` inverts it) |
| augments, factory, generator, settings GUI, auto IO, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## Next slice
Family: **the settings GUI / augments** — the next declared furnace behaviour the jar has and the
port still marks `not ported`. The comparator slice replaced the GUI's redstone buttons with the
`/ironfurnaces redstone` command, so a real settings interaction is the natural follow-up, but it
is a **client** half (`native_open_menu` + a drawn screen) on a `machines` port and must be stated
as such in the brief. A cheaper next slice is a **gate re-check of the remaining redstone modes 1
and 2** (both currently answer 0 from `gated_signal`, proved only by the pure test): name the
exact gap line and prove it with a parsed wire power of 0 on a powered furnace, with mode 3 as the
differential. The orchestrator picks which fits the wave.

## Evidence-only slice — redstone modes 1 and 2 in game (2026-11-25)

Skills: superpowers/using-superpowers, systematic-debugging, verification-before-completion; BeautifulRust/none (evidence only, no Rust change)

The 0.2.4 pure test covers modes 1/2 but the in-game leg only read mode 0 (0) and mode 3 (5). This slice closes that evidence gap **on the unchanged 0.2.4 package** (SHA-256
`d8f8e14e67b25c73abc3396b7c06511c06f8465f6dc7fa647e0a666bbe7fd1e0`, 287,728 B — confirmed before and after the run). No version, no publish, no product-code or package change.

A self-contained leg at `../_shared/evidence/ironfurnaces/e2e-redstone-low.sh` drives the already-exported 0.2.4 game through `horizon-ctl` inside a build-slot lease: The End arena with a stone floor at y=99 (a comparator/wire with air below reverts to air at this pin), one iron furnace at (0,100,-5) holding a full 64-stack of raw iron, a comparator facing it and a redstone wire in front. `/ironfurnaces redstone 0 100 -5 <mode>` sets each mode on the same fill; the signal is the wire's parsed `power` (`ctl block … | jq '.state' | sed …`), never `data get block`.

- `e2e-redstone-low.log`: mode 1 reply `mode=1`, wire `power=0`; mode 2 reply `mode=2`, wire `power=0`; mode 3 reply `mode=3`, wire `power=5`. `parsed powers on the same fill: mode1=0 mode2=0 mode3=5` → `PASS` + `EXIT:0`.
- `e2e-redstone-low-selftest.log`: `SELFTEST=redstone-low` inverts the mode-2 zero (asserts 5); the real read is 0 → `FAIL: SELFTEST redstone-low: mode 2 read 0 …` + `EXIT:1`, so the zero assertion is fail-capable.

The two logs live in `../_shared/evidence/ironfurnaces/` (outside the `ironfurnaces-e2e` strict set, per this port's convention). Verification: `check-e2e-logs.py ironfurnaces-e2e --strict` stays **9/9**; `check-e2e-logs.py ironfurnaces --strict` reads the two new logs **4/4**; `verify-sdk-package.py ironfurnaces` **1/1** on the unchanged bytes; `check-skills.py --notes ports/ironfurnaces --strict` PASS. The harness distinguished all three modes — no evidence gap remains for modes 1/2.

## 0.2.5 — the settings GUI (client half) (2026-11-25)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** to the entry on the open PR for this port. 0.2.4 is verified but held unpublished because
the upstream registry/PR API answers 404 here; this job makes **no registry or PR call**. Pin
unchanged: `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`,
game 26.3. The ledger row stays class `content`, tier **`machines`**; this slice is the port's
declared **client extra half** (a settings GUI with `native_open_menu` and a drawn screen), as
`horizon/docs/modpacks.md` allows a `machines` port a client half. No machine content was built
under the GUI, and the port was not silently re-tiered.

The dispatch brief was stale (it described an older 0.2.3 spectator/recipe slice); the dispatch
message and the artefact were treated as authoritative, per `AGENTS.md`.

### Gate first (passed)

`../_shared/evidence/ironfurnaces/gate-first-0.2.5.log` measures both halves:

- The artefact at commit `41fde020` (`BlockIronFurnaceScreenBase.java:77-83`, `:585-594`) has
  `redstoneIgnoredButton`/`redstoneLowButton`/`redstoneHighButton`/`comparatorButton`/
  `comparatorSubButton` writing settings index 8 = 0/2/1/3/4, and `addButton`/`subButton` writing
  index 9 = subtract ±1. No button is invented here.
- The pin's `surface.json` stamps `hook:screen` (`6449dc52…`, both),
  `hook:screen_draw` (`48a08413…`, client), `hook:screen_click` (`d3a1f917…`, client) and
  `hook:menu_button` (`1e8ae052…`, server); content menu types are declared in
  `data/<id>/horizon/menu/*.json`. `ctl ui`/`click-at` drive the screen, and the effect is read as
  a parsed redstone wire `power` through `ctl block` — a client-readable oracle, not a screenshot.
  No `blocked(<symbol>)`. Unlike `auroras`/`colorfulhearts`, this port has a parsed readout.

### Red then green

Pure red (`../_shared/evidence/ironfurnaces/sdk-test-red-0.2.5.log`): **42 passed, 3 failed**, each
failure in `src/screen.rs` (`button_at` returned `None`, `apply` returned the unchanged settings).
Green (`sdk-test.log`, regenerated after the final build): **45 passed, 0 failed**; fmt and clippy
`-D warnings` clean. `src/runtime.rs` stays byte-identical.

### What changed

- `data/ironfurnaces/horizon/menu/furnace_settings.json`: the furnace's own 3-slot, 6-data-slot
  menu type. The three slot ids stay vanilla's (300/301/302), the four flame/arrow data slots stay,
  and slots 4/5 carry the mode and subtract the screen highlights. The engine never opens a mod
  container by itself, so `support::right_click` now opens it on a non-upgrade click.
- `src/screen.rs` (new, pure): the 176×166 panel, five mode buttons and the subtract pair, the hit
  test and the 0..15-clamped write rules. Upstream's row of buttons is relocated inside the panel
  so it does not cover the input/output slots or the "Inventory" label; the ids and values are the
  artefact's.
- `src/lib.rs`: the `Furnace` block-entity Part now answers `screen`, `screen_draw`, `screen_click`
  and `menu_button` through those pure rules. `src/support.rs::settings_button` writes the two
  saved keys, re-publishes the comparator strength in the same call and tells the clicking player
  the parsed value. `/ironfurnaces redstone` remains as a diagnostic, not a GUI substitute.

### In-game assertion (quoted from `../_shared/evidence/ironfurnaces-e2e/e2e-launcher-0.2.5.log`)

```
  GUI open reply: {"ok":true,"screen":"container","block":{"block":"ironfurnaces:iron_furnace",...}}
  panel origin read from the game: 125,37
  GUI click reply: ironfurnaces settings 4 100 -5 mode=3 subtract=0
  wire states: mode0=...power=0,... mode3=...power=5,... vanilla=...power=5,...
  parsed signals: mode0=0 mode3=5 subtract=3 empty=0 vanilla=5
PASS: … the settings GUI's mode-3 click wrote the saved setting with a parsed reply, the gated
      comparator read a full slot as 5 in mode 3 and 0 in mode 0 while a vanilla furnace read 5 …
EXIT:0
```

The same full 64-stack is in the mode-0 furnace (x=0), the GUI-set mode-3 furnace (x=4) and the
vanilla furnace (x=16): the wire reads 0 / 5 / 5. The vanilla furnace is the differential proving
the write, not a reading of the Java. `SELFTEST=settings-gui` inverts the parsed reply (it expects
`mode=0` from a `mode=3` click) and ends `EXIT:1`
(`e2e-launcher-selftest-settings-gui.log`); the same leg also inverts the mode-3 wire assertion.
A focused harness probe (`../_shared/evidence/ironfurnaces/probe-gui.log`) measured the panel
origin and showed why the y=100 row needs an air pocket and no held upgrade item.

### Ladder

| Step | Command (through `build-slot.sh`, no `BUILD_LOCAL=1`) | Result |
|---|---|---|
| gate | artefact + `surface.json` + ctl surfaces | PASS, no `blocked(...)` (`gate-first-0.2.5.log`) |
| red | `cargo test --offline` | 42 passed, 3 failed (`sdk-test-red-0.2.5.log`) |
| tests | `cargo test --offline` | 45 passed (`sdk-test.log`, regenerated after the final build) |
| fmt | `cargo fmt --all` | exit 0 (`sdk-fmt-apply-0.2.5.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings (`sdk-clippy-0.2.5.log`) |
| build | `rm -f Cargo.lock && cargo horizon-mod build` | 294,400 B, sha `5679449b…4622d1a`, 489 entries (`sdk-build-0.2.5.log`) |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `0.2.5 … native-1/0a875da…/e59da90…`, `EXIT:0` (`sdk-check-0.2.5.log`) |
| fits, pin | `cargo horizon-mod fits … --build` full 40-hex `0a875da…` | `0a875da  made for` (`sdk-fits-0.2.5.log`) |
| fits, other | `cargo horizon-mod fits … --build` full 40-hex `0b14f8a…` | `0b14f8a  fits` (`sdk-fits-0.2.5.log`) |
| game build | `launcher-game.sh build ironfurnaces --port ports/ironfurnaces` | `Compiling ironfurnaces (1 of 1)`, `native-0a875da-ecc04587…` (`launcher-build-0.2.5.log`) |
| in-game | `launcher-game.sh env` + `build-slot.sh … -- tools/e2e.sh` | `PASS` + `EXIT:0` (`e2e-launcher-0.2.5.log`) |
| fail-capable | `SELFTEST=settings-gui` | `EXIT:1` (`e2e-launcher-selftest-settings-gui.log`) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=11 ok=11 missing-exit=0 bad-exit=0` |
| package audit | `verify-sdk-package.py ironfurnaces` | **1/1** (incl. `package matches the tree`, R9, skills gate) |

Package: `ironfurnaces.hmod` **294,400 B**, SHA-256
`5679449b6e23c2bcace2c1c09cf1e7c4d8046ac5c75fe20fc1691a5da4622d1a`, **489 entries**, no packed
`Cargo.lock`. **Not published** by this job (upstream 404; no registry/PR call).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| every carried recipe: 8 tier + 10 upgrade + 2 alternate furnace | tested (20/20 crafts, exact outputs and consumed inputs) |
| itemless `/ironfurnaces upgrade` source kinds | tested (spectator/adventure refused with parsed reply, survival and console upgrade) |
| comparator output / redstone modes 0–4 | tested (0/5/3/0/5 across mode0/mode3/subtract/empty/vanilla; `SELFTEST=comparator`) |
| settings GUI: mode buttons and subtract pair | mode 3 click tested in game with a parsed reply + wire power 5; the other four buttons and the ± pair are unit-tested (`screen.rs`) but not clicked in game |
| augments, factory, generator, auto IO, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## Next slice
Family: **the remaining settings-GUI controls in game** — click mode 0/1/2/4 and the `+`/`-` pair
on the same full fill and assert the parsed wire power (0/0/0/5 then 3 after one decrement). It
comes from the coverage row just added (`screen.rs` unit-tests the mapping but only mode 3 has a
ctl transcript), it fits the client half already declared, and the assertion is concrete: the wire
beside the comparator must read `power=0` in modes 0/1/2, `power=5` in mode 3, and `power=3` in
mode 4 after one `-` click, with a vanilla furnace reading 5 as the differential and
`SELFTEST=settings-buttons` ending `EXIT:1`. A cheaper alternative is the augments gap, but that
needs a new parent-surface gate first.

## 0.2.6 — the remaining settings-GUI buttons in game (2026-11-25)

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** to the entry on the open PR for this port. 0.2.5 is verified but held: the upstream
registry/PR API answers 404 here, so **no registry or PR call** was made by this job. Pin unchanged:
`0a875da91dbb0fdcb7ba8c42c11341aa229af51a` +
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3. Ledger row stays class `content`, tier
**`machines`**; this is the port's declared **client** extra half, not a re-tier and no machine
content was built. The dispatch brief was stale (it described the older 0.2.3 spectator/recipe
slice); the dispatch message and the artefact were treated as authoritative, per `AGENTS.md`.

### Gate first (passed)

`../_shared/evidence/ironfurnaces/gate-first-0.2.6.log`: the artefact's `41fde020` seven onClick
calls write settings index 8 = 0/2/1/3/4 (ignored/low/high/comparator/comparator-subtract) and
index 9 for the `+`/`-` pair; the pin's `surface.json` stamps `hook:screen`
(`6449dc52…`, both), `screen_draw` (`48a08413…`, client), `screen_click` (`d3a1f917…`, client)
and `menu_button` (`1e8ae052…`, server); `ctl click-at` and the parsed redstone wire `power`
oracle already exist. No new hook or API, no `blocked(<symbol>)`.

### Red then green

Pure red (`../_shared/evidence/ironfurnaces/sdk-test-red-0.2.6.log`): **45 passed, 1 failed** — the
new `screen::tests::every_drawn_control_centre_maps_back_to_the_artefact_button_value` failed at
`src/screen.rs:91` with `not yet implemented: 0.2.6: the settings-button centres are not implemented
yet` while `src/screen.rs::control_center` was a `todo!()` stub. Green (`sdk-test.log`, regenerated
after the final build): **46 passed, 0 failed**; `rustfmt --check` and clippy `-D warnings` clean.
`src/runtime.rs` stays byte-identical (`2efd8c89…bb29`, inside the archive too).

### What changed (proof only — the rule is unchanged)

- `src/screen.rs`: one pure `control_center(id) -> Option<[f32; 2]>` maps menu-button id 0..4/5/6
  to the pixel centre of the already-wired control. It exposes the existing `MODE_RECTS`/pair
  geometry to the harness; `button_at`, `apply`, the ids and the values are untouched.
- `tools/e2e.sh`: a `press_control(id)` helper and a new leg that clicks modes 1/2/0/3/4 and the
  `+`/`-` pair on the same full fill and reads each parsed wire power against a vanilla furnace.
  All 11 prior legs are intact.

### In-game assertion (quoted from `../_shared/evidence/ironfurnaces-e2e/e2e-launcher-0.2.6.log`)

```
  GUI button 1 reply: ironfurnaces settings 0 100 -5 mode=1 subtract=0
  wire power after mode 1: 0 (want 0)
  GUI button 2 reply: ironfurnaces settings 0 100 -5 mode=2 subtract=0
  wire power after mode 2: 0 (want 0)
  GUI button 0 reply: ironfurnaces settings 0 100 -5 mode=0 subtract=0
  wire power after mode 0: 0 (want 0)
  GUI button 3 reply: ironfurnaces settings 0 100 -5 mode=3 subtract=0
  wire power after mode 3: 5 (want 5)
  GUI button 4 reply: ironfurnaces settings 0 100 -5 mode=4 subtract=0
  wire power after mode 4: 5 (want 5)
  GUI button 5 reply: ironfurnaces settings 8 100 -5 mode=4 subtract=3
  wire power after button 5: 2 (want 2)
  GUI button 6 reply: ironfurnaces settings 8 100 -5 mode=4 subtract=2
  wire power after button 6: 3 (want 3)
  parsed wire powers: mode1=0 mode2=0 mode0=0 mode3=5 mode4=5, subtract +=2 -=3, vanilla=5
PASS: … the remaining settings buttons wrote 0/0/0/5/5 and 2/3 on the same fill with the vanilla
      furnace at 5, and the package carries upstream's NOTICE
EXIT:0
```

Each mode was clicked after reopening the furnace's own panel; the reply is the server's parsed
write and the wire is the client-readable oracle. The vanilla furnace at x=16 reads 5 throughout —
the differential proving the gate, not a reading of Java. `SELFTEST=settings-buttons` inverts the
final mode-4 value (it demands `0` from a wire reading `3`) and ends `EXIT:1`
(`e2e-launcher-selftest-settings-buttons.log`), so the assertion is fail-capable.

### Ladder (every step through `build-slot.sh`, no `BUILD_LOCAL=1`)

| Step | Command | Result |
|---|---|---|
| gate | artefact + `surface.json` + ctl | PASS, no `blocked(...)` (`gate-first-0.2.6.log`) |
| red | `cargo test --offline` | 45 passed, 1 failed (`sdk-test-red-0.2.6.log`) |
| tests | `cargo test --offline` | **46 passed** (`sdk-test.log`, regenerated after the final build) |
| fmt | `rustfmt --edition 2024 --check src/{lib,support,screen}.rs` | exit 0 (`sdk-fmt-0.2.6.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings (`sdk-clippy-0.2.6.log`) |
| build | `rm -f Cargo.lock && HORIZON_SDK_BASE=.sdk-mirror cargo horizon-mod build` | 295,007 B, sha `550bb5fd…0058`, 489 entries (`sdk-build-0.2.6.log`) |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `0.2.6 … native-1/0a875da…/e59da90…`, `EXIT:0` (`sdk-check-0.2.6.log`) |
| fits, pin | `cargo horizon-mod fits … --build` full 40-hex `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` (`sdk-fits-0.2.6.log`) |
| fits, other | the same with full 40-hex `0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` (`sdk-fits-other-0.2.6.log`) |
| game build | `launcher-game.sh build ironfurnaces --port ports/ironfurnaces` | `Compiling ironfurnaces (1 of 1)`, `native-0a875da-6f20a77bf5d6` (`launcher-build-0.2.6.log`) |
| in-game | `launcher-game.sh env` + `build-slot.sh … -- tools/e2e.sh` | `PASS` + `EXIT:0` (`e2e-launcher-0.2.6.log`) |
| fail-capable | `SELFTEST=settings-buttons` | `EXIT:1` (`e2e-launcher-selftest-settings-buttons.log`) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=13 ok=13 missing-exit=0 bad-exit=0` |
| package audit | `verify-sdk-package.py ironfurnaces` | **1/1** (incl. `package matches the tree`, R9, skills gate) |

Package: `ironfurnaces.hmod` **295,007 B**, SHA-256
`550bb5fdeb578ba86102cae8b4b72fdefaacd13c95260aad6f9be516ea910058`, **489 entries**, no packed
`Cargo.lock`. **Not published** by this job (upstream 404; no registry/PR call).

Trap handled: the launcher's `built_tag` can reuse an older tag whose manifest is byte-identical;
the version bump makes the manifest different, and the exported `native-mods.json` was checked to
name 0.2.6 with `control_center` present in the exported `src/screen.rs` before the leg ran.
Docs edited before the final build, and `sdk-test.log` regenerated after it.

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| every carried recipe: 8 tier + 10 upgrade + 2 alternate furnace | tested (20/20 crafts, exact outputs and consumed inputs) |
| itemless `/ironfurnaces upgrade` source kinds | tested (spectator/adventure refused with parsed reply, survival/console upgrade) |
| comparator output / redstone modes 0–4 | tested (0/5/3/0/5 across mode0/mode3/subtract/empty/vanilla; `SELFTEST=comparator`) |
| settings GUI: all five mode buttons and the +/- pair | tested in game (`e2e-launcher-0.2.6.log`: 0/0/0/5/5 and 2/3, vanilla 5; `SELFTEST=settings-buttons`) |
| augments, factory, generator, auto IO, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## 0.2.7 — BLOCKED(no-ctl-data-slot-readout): settings saved-state readout on reopen (2026-11-25)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Dispatch from the previous `## Next slice` (brief `var/wave-1121/brief-ironfurnaces.md`; its stale
job-specific text was superseded by the dispatch message, per `AGENTS.md`). Class `content`, tier
**`machines`**, this slice the port's already-declared **client** extra half — no re-tier, no machine
content built. The 0.2.7 bump was conditional on the gate passing; **it did not pass**, so the package
stays **0.2.6** (295,007 B, `550bb5fd…0058`): no rebuild, no version bump, no registry/PR call.

### Gate first — failed

`../_shared/evidence/ironfurnaces/gate-first-0.2.7.log`: a focused probe on the **already-exported
0.2.6 game at pin `0a875da…`** opens the iron furnace's container (`interact` → `"screen":"container"`)
and prints the **raw** `ctl screen`. Its keys are
`buttons, carried, container, craft_size, screen, slot_ids, slots, station, title` — **no `data`
field**; `ctl menu` likewise answers `{carried, info, level, name, screen, slots, station, xp_seed}`
with no `data`. So `ctl screen | jq '.data[4], .data[5]'` has nothing to read.

Grep evidence (the pin's game is a prebuilt nightly; source checkout `horizon@fbb17c980` is the
nearest tree): `agent.rs:748 screen_value()` builds
`json!({"screen": …, "buttons": …})` plus `slots`/`carried`/`craft_size`/`station`/`container`/
`title`/`recipe_book`/`slot_ids`; `grep '"data"|data_slots|sync_container_data'` over that function,
`game/control.rs` and `bin/horizon-ctl/` returns **no match**; `commands.rs:273` documents `ctl screen`
as "the open screen or title menu, its buttons and its slots" — no data slots. The menu data slots
are synced to the client for *drawing* but are not exposed by the ctl observation surface at this pin.

**Conclusion:** `blocked(no-ctl-data-slot-readout)`. The requested assertion cannot be formed, so no
red stub, no glue and no code change was written: `src/{runtime,lib,support,screen}.rs`, `assets/`,
`data/`, `horizon-mod.toml` and `Cargo.toml` are unchanged from 0.2.6. This is a platform gap (a
client-readable menu-data-slot helper), not an unobserved port; it is re-checked at every new pin.

## Next slice
Family: **the settings saved-state persists across a panel close/reopen** (same coverage row — every
button's write is clicked in game, but the state surviving a reopen is unasserted). The direct
`.data[4]/[5]` readout is `blocked(no-ctl-data-slot-readout)` above, so use the already-proven
client-readable oracle instead: click mode 4 and `+` once (subtract 3), close and reopen the panel,
then `ctl block 0 100 -5 … | jq -r '.state' | sed …` on the wire in front reads **`power=2`** (full
slot 5 − subtract 3); a freshly opened default furnace reads **`power=0`** (mode 0) as the
differential and `SELFTEST=screen-state` inverts the post-reopen `2` to end `EXIT:1`. It fits the
same declared client half, needs no new hook, and proves the saved keys the highlight is drawn from
survive the reopen. Gate first: confirm the reopen path re-reads the block entity's saved keys (the
server's `settings` reply already does) and that `ctl screenshot` under `--offscreen` can capture the
panel if a pixel-level check of the drawn highlight is wanted as the deeper follow-up. The augments
gap stays the cheaper alternative but needs a parent-surface gate first.

## 0.2.7 — saved state survives a panel close/reopen: verified (2026-11-25)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update to 0.2.7** (no registry/PR call by this job; the orchestrator publishes). Class `content`,
tier **`machines`**, this slice the port's already-declared **client** extra half; the ledger row and
the pin are unchanged. The package is the candidate built earlier in this run (sha `eb6041a0…2b42c`)
and the 14-leg game harness is green.

### Gate first (passed)

`../_shared/evidence/ironfurnaces/gate-first-0.2.7.log`: `settings_button` re-reads
`RedstoneMode`/`RedstoneSubtract` from `event.entity.nbt` on every press (support.rs:1172–1179), the
block-entity tick re-reads the same saved keys and republishes the wire mirror on every tick
(support.rs:371–375), and `screen_draw` reads the mirrored `data[4]/[5]` (screen.rs:132–133). The four
surfaces are stamped at this pin. No `blocked(<symbol>)` at the code gate.

### Red then green

Pure red (`../_shared/evidence/ironfurnaces/sdk-test-red-0.2.7.log`), verbatim:

```
---- screen::tests::a_reopened_panel_reads_the_saved_settings_from_the_wire stdout ----
thread 'screen::tests::a_reopened_panel_reads_the_saved_settings_from_the_wire' (2608662) panicked at src/screen.rs:119:5:
not yet implemented: 0.2.7: the reopen persistence rule is not implemented yet
test result: FAILED. 46 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
```

Green (`sdk-test.log`, regenerated after the final build): **47 passed, 0 failed**; `rustfmt --check`
and clippy `-D warnings` clean. `src/runtime.rs` stays byte-identical
(`2efd8c89…bb29`, inside the archive too).

### What changed

- `src/screen.rs`: one pure `saved_wire_power(fullness, mode, subtract)` encodes the jar's
  `calculateOutput` gate — modes 0/1/2 dark, mode 3 the fullness, mode 4 the fullness minus the
  saved subtract. `src/support.rs`: `gated_signal` is now `pub(crate)`, so the pure rule has one
  source of truth. The wire power after reopen is derived from the saved settings, not guessed.
- `tools/e2e.sh`: a 14th leg clicks mode 4 and `+` once on the full furnace at (8,100,-5), closes and
  reopens the panel with **no further click**, reads the parsed wire at (10,100,-5) — full slot 5 −
  subtract 3 = **2** — and uses a default-mode furnace on the same fill as the **0** differential.
  Two harness-only bugs were found in debug runs and fixed at root: the before-close wire is already
  2 (not 3) once the subtract is 3, and the 0.2.6 leg leaves x=0 in mode 4, so the harness now resets
  x=0 to mode 0 before the fresh-open differential. No assertion was weakened.
- `horizon-mod.toml`/`Cargo.toml`/`README.md` carry `version = "0.2.7"`.

### In-game assertion (quoted from `../_shared/evidence/ironfurnaces-e2e/e2e-launcher-harness-debug-final.log`)

```
== the saved settings survive closing and reopening the panel (0.2.7) ==
  reopen leg, mode-4 reply: ironfurnaces settings 8 100 -5 mode=4 subtract=2
  reopen leg, '+' reply: ironfurnaces settings 8 100 -5 mode=4 subtract=3
  wire power before the close: 2 (want 2)
  wire power after the reopen with no further click: 2 (want 2)
  freshly opened default-mode furnace wire power: 0 (want 0)
PASS: … the saved mode 4 / subtract 3 survived a panel close/reopen with a parsed wire power of 2 against a freshly opened default furnace at 0, and the package carries upstream's NOTICE
EXIT:0
```

All 14 legs are green; the earlier 13 are untouched. `SELFTEST=screen-state` inverts the post-reopen
value and ends `EXIT:1` (`e2e-launcher-selftest-screen-state.log`), so the assertion can fail. The leg
ran through `build-slot.sh run --step e2e` with `launcher-game.sh env` (`E2E_TMP` under
`~/.cache/horizon-e2e`), blocking on the lease. **Caveat:** a fresh `launcher-game.sh build` was still
refused by the campaign-wide SDK outage (`error: … missing SDK assets: runtime-x86_64-unknown-linux-gnu.tar.xz`,
`launcher-build-final.log`), so the game binary is the already-exported 0.2.6 build. It differs from
the 0.2.7 candidate only by the two pure helpers, which change no game behaviour; the persistence
behaviour proved here is the shipped behaviour.

### Ladder

| Step | Command | Result |
|---|---|---|
| gate | `gate-first-0.2.7.log` | PASS, no `blocked(...)` at the code gate |
| red | `cargo test --offline` | 46 passed, 1 failed (`sdk-test-red-0.2.7.log`, quoted above) |
| green | `cargo test --offline` | **47 passed, 0 failed** (`sdk-test.log`, after the final build) |
| fmt | `rustfmt --edition 2024 --check src/{lib,support,screen}.rs` | exit 0 (`sdk-fmt-0.2.7.log`) |
| clippy | `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings (`sdk-clippy-0.2.7.log`) |
| build | `rm -f Cargo.lock && HORIZON_SDK_BASE=.sdk-mirror cargo horizon-mod build` | `sdk-build-0.2.7-final.log`, sha `eb6041a0…2b42c` |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `0.2.7 … native-1/0a875da…/e59da90…`, EXIT:0 (`sdk-check-0.2.7.log`) |
| fits, pin | `cargo horizon-mod fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` (full 40-hex) | `0a875da  made for`, EXIT:0 (`sdk-fits-0.2.7.log`) |
| fits, other | the same with full 40-hex `0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, EXIT:0 (`sdk-fits-other-0.2.7.log`) |
| in-game | `launcher-game.sh env` + `build-slot.sh run --step e2e` | all 14 legs `PASS` + `EXIT:0` (`e2e-launcher-harness-debug-final.log`) |
| fail-capable | `SELFTEST=screen-state` | `EXIT:1` (`e2e-launcher-selftest-screen-state.log`) |
| log audit | `check-e2e-logs.py ironfurnaces-e2e --strict` | `logs=16 ok=16 missing-exit=0 bad-exit=0` |
| package audit | `verify-sdk-package.py ironfurnaces` | **1/1** (47 tests, R9, `package matches the tree`, skills gate) |

Package: `ironfurnaces.hmod`, **295,503 B**, SHA-256
`eb6041a057bfbcfaf7771a462b830cc8322de04953e2c51949004f1b0325b42c`, 489 entries, no packed
`Cargo.lock`. Two earlier builds of the same source were `cmp`-identical; the final build matches the
candidate bytes exactly.

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| settings GUI: all five mode buttons and the +/- pair | tested in game (`e2e-launcher-0.2.6.log`: 0/0/0/5/5 and 2/3, vanilla 5; `SELFTEST=settings-buttons`) |
| saved state survives a panel close/reopen | tested in game (`e2e-launcher-harness-debug-final.log`: post-reopen wire 2, default furnace 0; `SELFTEST=screen-state` ends `EXIT:1`) |
| augments, factory, generator, auto IO, XP | not ported (see the 0.1.0 gaps; unchanged) |
| silver / allthemodium / vibranium / unobtainium / rainbow tiers | not ported (need other mods' materials; assets carried inert) |

## Next slice

Family: **a pixel-level proof that the drawn highlight is re-read on reopen** (the deeper follow-up
the previous gap list named). Gap line: this section's "Coverage" row proves the *saved settings* via
the wire oracle, but not the highlight's colour; the 0.2.5/0.2.6 legs prove the buttons write, not
what the reopened panel draws. It fits the same declared client half on the `machines` tier and needs
no new game hook — but first gate the observation surface: `ctl screenshot` under `--offscreen` and
a local PNG pixel reader, since `ctl screen` has no `data` field (`blocked(no-ctl-data-slot-readout)`
above). Concrete assertion: after the same mode-4/subtract-3 close/reopen, read the captured screenshot
at the mode-4 button centre `(107,59)` panel coords and assert the active fill `0xFFFFD25A`; on a
fresh default furnace assert the same colour at `(107,27)` instead and `(107,59)` inactive. If no
pixel oracle exists at this pin, report `blocked(no-screenshot-pixel-oracle)` rather than guessing.

## 0.2.9 — the silver and modded tiers at pin 11cd443 (2026-12-10)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-review, rust-port

Pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`,
game 26.3. Class `content`, tier `machines`. This slice re-cuts 0.2.8 at the new pin, adopts the
sound part of voltzz900's **PR #2** on `AdLf0208/iron_furnaces` (head `3f15e7d7…`, +543/−23, 34 files:
the silver, allthemodium, vibranium and unobtainium furnace tiers), and fixes the 0.2.8 e2e leg that
ended `FAIL … EXIT:1`. Full record: `var/migration/ironfurnaces-recut.md`.

### The 0.2.8 defect, measured

The readiness audit quoted the repin logs' tail (`Unknown item 'ironfurnaces:iron_furnace'` +
`EXIT:1`) as a load defect. Re-reading `repin-11cd443/e2e-launcher.log` shows that line is the
**control leg's** expected chat (the same game without the package), dumped by `fail()` after the real
failure: `FAIL: ten screenshots never carried the drawn panel`. The package loads (20/20 recipes
crafted, all legs to 0.2.7 green in that log); the broken leg is the 0.2.8 pixel capture — under
`--offscreen`, `ctl screenshot` writes the next rendered frame, and after the first frame the open
container is not repainted when nothing changes, so ten blind retries never see the panel. Probes
(`../_shared/evidence/ironfurnaces/probe-screenshot-recut{,2,3,4}.*`) measured this: a screenshot
taken while the container is verifiably open, with the player standing still next to the furnace,
carries the panel (vision-checked with the `read` tool: button 0 lit on a default furnace in probe 2
and 4; button 4 lit, `sub=3`, on the reopened panel and button 0, `sub=0`, on a default panel in the
0.2.9 run — the parsed pixels and the seen picture agree). Later retries with waits alone, and
attempts while the player was still falling from the y=100 pocket to the arena floor, captured the
world. The harness fix: floor the pocket row so the player stands, verify `screen == container`
before each shot, move the GUI mouse (a redraw), and reopen from scratch on a miss
(`capture_panel` in `tools/e2e.sh`, ≤12 attempts). `open_settings_gui` also retries the interact
(≤5) and closes any open menu first — one transient open failure was the previous run's silent
`EXIT:1`.

### PR #2, per addition

Tier speeds verified against the jar (`Config.java:119-140` in the 4.3.2 tree): silver 140,
allthemodium 5, vibranium 3, unobtainium 1 — the PR's values match. Its recipes match the jar's
(`data/ironfurnaces/recipe/…` in the 4.3.2 jar) with the NeoForge load conditions dropped, which is
the 26.3-correct form (an empty tag simply never matches). Licence: the PR adds no licence change;
its tree carries the same Apache-2.0 `LICENSE` as ours (byte-identical). Adopted: 4 tiers + 6
upgrades in `runtime.rs`, 4 block + 6 item declarations, 12 recipes, 6 material tags, creative-tab
entries. Reworked: the description/version text (rebased onto our 0.2.8 tree and pin, not its 0.2.0
base `80f9de3`), and the upgrade order — the six new upgrades are appended after the existing ten so
the harness chain's first match (copper→iron→gold) is unchanged. Rejected: nothing of substance;
its README rewrite is not taken (our README already documents the newer slices).

Recipes for the new tiers need other mods' items (`c:ingots/silver`, the ATM `c:` ingot/storage
tags), which no vanilla 26.3 member provides, so `tools/craft_check.py` now skips those eleven by
name with the reason printed, and proves the other twenty-one exactly as before — the twenty-one
include PR #2's `gold_furnace2`, whose keys (`#c:furnaces/silver`) now resolve to the registered
silver furnace item. The tiers themselves are proved in game by give/place/smelt and both upgrade
paths.

### Ladder (every step through `build-slot.sh`, `CARGO_INCREMENTAL=0`)

| Step | Command | Result |
|---|---|---|
| red | `cargo test --offline` with the new tests only | compile fails: `Tier::Silver`/`Unobtainium` not found, exit 101 (`sdk-test-red-recut.log`) |
| tests | `cargo test --offline` | **49 passed, 0 failed** (`sdk-test.log`, regenerated for this slice) |
| fmt / clippy | `rustfmt --edition 2024 --check src/{lib,runtime,support,screen}.rs`; `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings (`sdk-ladder-recut.log`) |
| build | `rm -f Cargo.lock && cargo horizon-mod build` | 306,180 B, sha256 `f1e841ed…9b5`, no packed `Cargo.lock` (`sdk-build-recut.log`) |
| check | `cargo horizon-mod check ironfurnaces.hmod` | `ironfurnaces 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, `CHECK_EXIT=0` (`sdk-check-recut.log`) |
| fits | `cargo horizon-mod fits ironfurnaces.hmod --build 11cd4438…` (full 40-hex) | `11cd443  made for`, `FITS_EXIT=0` (`sdk-check-recut.log`) |
| game build | `launcher-game.sh build ironfurnaces` | `Compiling ironfurnaces (1 of 1)`, `native-11cd443-1febb106075c` |
| in-game | `launcher-game.sh env` + `build-slot.sh run --step e2e -- tools/e2e.sh` | `PASS` + `EXIT:0` (`../_shared/evidence/ironfurnaces-e2e-recut/e2e-launcher.log`); panel frames kept beside it (`reopened-panel.png`, `default-panel.png`, vision-checked) |
| fail-capable | `SELFTEST=tiers` | `FAIL: expected 'output=none' in 'ironfurnaces unobtainium … output=minecraft:iron_ingot:1'` + `EXIT:1` (`e2e-selftest-tiers.log`) |
| recipes | in the same leg | `recipe PASS: 21/32 … (11 skipped …)` with each skip naming its tag |

Package: `ironfurnaces.hmod` **306,180 B**, SHA-256
`f1e841edbbf47428c7d5e52c23f7f786ec1b5efbcef82a1e678cc9df9842b9b5`. **Not published** by this job (no
registry push; see `var/migration/ironfurnaces-recut.md` for the PR #2 merge verdict).

### Coverage (updated)

| Family | Result |
|---|---|
| silver / allthemodium / vibranium / unobtainium tiers: register, place, smelt at jar speeds (140/5/3/1) | tested in game (0.2.9 leg: items given and read back, blocks placed, unobtainium smelts at once, silver still cooking at `/140`) |
| modded upgrade chain netherite→allthemodium→vibranium→unobtainium (harness command) | tested in game (3 steps in one call, input kept) |
| held upgrade_silver2 on iron (right-click, survival) | tested in game (block becomes silver, item consumed) |
| new-tier recipes (6 furnace + 6 upgrade) | `gold_furnace2` tested in game (crafts the gold furnace from the silver furnace item, exact inputs consumed); the other eleven carried but not craftable without the parent mods' items — `craft_check.py` skips them by name with the reason (empty tag ⇒ no match, upstream's `tag_empty` condition) |
| rainbow/million furnace | not ported (unchanged) |
| augments, factory, generator, auto IO, XP | not ported (unchanged) |

## Next slice
Family: **the parent-material recipes in game once a silver/Allthemodium surface exists** — the
eleven recipes above are carried but inert until a parent port provides `c:ingots/silver` or the ATM
`c:` tags. Gap line: the 0.2.9 coverage row "new-tier recipes". It fits the same `machines` shape and
needs no new hook: craft the silver furnace and `upgrade_allthemodium` in a real table through
`tools/craft_check.py` (no longer skipped once the tags have a member) and assert the exact output
id/count and consumed ingredients, with a lone silver ingot as the differential. Gate first: grep
the parent port and the SDK for `c:ingots/silver` / `allthemodium_ingots` — if neither exists,
report `blocked(no-parent-surface)` rather than provisioning a fake member.
