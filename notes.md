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

## Evidence-only slice — parent-material recipes (2026-12-10)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-parent-materials.md`. Pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`,
game 26.3. Class `content`, tier `machines`. **No product code, recipe, tag or package change**:
`ironfurnaces.hmod` stays **0.2.9**, 306,180 B, SHA-256
`f1e841edbbf47428c7d5e52c23f7f786ec1b5efbcef82a1e678cc9df9842b9b5` (verified before and after;
the new harness files under `tools/` are not packed — no `tools/` or `Cargo.lock` entry in the
archive). This slice is evidence only, so there is no version bump and nothing new to publish.
Report: `var/migration/slice-ironfurnaces-parent-materials.md`.

### Gate first — per material, measured

Full grep log: `../_shared/evidence/ironfurnaces/gate-parent-materials.log` (sections 1–13).
Commands were `grep -rn`/`find` over the ironfurnaces recipes and tags, the pin SDK
(`ports/_shared/sdk/11cd443/surface.json` + `api-source`), the named parent ports
(`ports/mekanism`, `ports/modern_industrialization`), every other port's item/tag declarations,
and the built `ports/allthemodium/allthemodium.hmod`. Verdicts:

| Material | Member in any port? | Verdict |
|---|---|---|
| `c:ingots/silver` | **No.** No `tags/item/ingots/silver.json` under any port (only upstream clones in `ports/_shared/upstream/`); Mekanism ships lead/osmium/tin/uranium ingots only, MI ships dusts/coke only, occultism ships `silver_dust` under `c:dusts/silver` (not an ingot), silentgear's `azure_silver_ingot` is lang-only with no tag membership. SDK `surface.json`/`api-source`: 0 hits for `silver_ingot`/`ingots/silver`. | `blocked(no-parent-surface)` |
| allthemodium | **Yes.** `ports/allthemodium` (content port, slice 1: the allthemodium metal set) registers `allthemodium:allthemodium_ingot` and `allthemodium:allthemodium_block`, with `data/c/tags/item/ingots/allthemodium.json` = `[allthemodium:allthemodium_ingot]` and `storage_blocks/allthemodium.json` = `[allthemodium:allthemodium_block]` in its built `.hmod`. Ironfurnaces' own `ironfurnaces:allthemodium_ingots`/`allthemodium_corners` tag files include `#c:ingots/allthemodium` / `#c:storage_blocks/allthemodium` as optional values, so they resolve when both packages are loaded. | tested (combined load, below) |
| vibranium / unobtainium | **No.** No tag file and no item declaration in any port (grep §12 empty outside ironfurnaces itself); the allthemodium port's scope explicitly excludes them. | `blocked(no-parent-surface)` |

The eleven skipped recipes split as: silver family 5 (`silver_furnace`, `silver_furnace2`,
`upgrade_silver`, `upgrade_silver2`, `upgrade_gold2`) blocked, allthemodium 2 tested, vibranium 2 +
unobtainium 2 blocked. Nothing was provisioned to fake a member.

### Combined-load probe, then the craft leg

Probe (`../_shared/evidence/ironfurnaces/probe-parent-load.log`, `EXIT:0`): the 0.2.9
launcher-built game launched with `--dev-mod ports/allthemodium/allthemodium.hmod` (read-only;
that package is an older-pin content build and ARR local-only — it is used here only as a test
fixture in a local game, never edited or published). All four ids registered by give + inventory
readback, and `give minecraft:silver_ingot` answered `{"error":"unknown item minecraft:silver_ingot"}`.

The leg itself is `tools/e2e-parent-materials.sh` + `tools/craft_parent_check.py` (new harness
files; the main `tools/e2e.sh`/`craft_check.py` are unchanged and still skip the eleven in the
ironfurnaces-only game). Quoted from `../_shared/evidence/ironfurnaces/e2e-parent-materials.log`:

```
silver differential: give minecraft:silver_ingot -> {"error":"unknown item minecraft:silver_ingot"} count=0
craft furnaces/allthemodium_furnace: grid={'allthemodium:allthemodium_block': 4, 'allthemodium:allthemodium_ingot': 4, 'ironfurnaces:netherite_furnace': 1} result={"count": 1, "item": "ironfurnaces:allthemodium_furnace", "slot": 200}
  consumed furnaces/allthemodium_furnace: {'allthemodium:allthemodium_block': 0, 'allthemodium:allthemodium_ingot': 0, 'ironfurnaces:netherite_furnace': 0}, output=1
craft upgrades/upgrade_allthemodium: grid={'allthemodium:allthemodium_block': 4, 'allthemodium:allthemodium_ingot': 4, 'minecraft:netherite_ingot': 1} result={"count": 1, "item": "ironfurnaces:upgrade_allthemodium", "slot": 200}
  consumed upgrades/upgrade_allthemodium: {'allthemodium:allthemodium_block': 0, 'allthemodium:allthemodium_ingot': 0, 'minecraft:netherite_ingot': 0}, output=1
one allthemodium ingot -> {"count": 9, "item": "allthemodium:allthemodium_nugget", "slot": 200}
one stick -> null
recipe PASS: 2/2 parent-surface recipes crafted with exact outputs and consumed inputs
PASS: ... EXIT:0
```

Pattern and expected output are read from the recipes' own JSONs. Differentials: one lone
allthemodium ingot gives no upgrade/furnace output (it matches the parent package's own 1→9 nugget
recipe — the same trap `craft_check.py` documents for copper, and the reason the assertion is
"no upgrade/furnace result", not "no result"); one lone stick matches nothing (`result=null`);
and the silver give is refused as an unknown item. `SELFTEST=parent-materials` inverts the first
expected output (`expected minecraft:stonex1`) and ends `FAIL` + `EXIT:1`
(`e2e-parent-materials-selftest.log`), so the craft assertion can fail. No screenshot was taken
in this leg (headless/offscreen harness, no visual claim made).

### Ladder (every game step through `build-slot.sh`, `BUILD_LOCAL` unset, no bare cargo)

| Step | Command | Result |
|---|---|---|
| gate | greps above | silver/vibranium/unobtainium: no member; allthemodium: member in `ports/allthemodium` (`gate-parent-materials.log`) |
| probe | `build-slot.sh e2e -- tools/../evidence/ironfurnaces/probe-parent-load.sh` equivalent via the evidence script | `EXIT:0`; 4/4 ids register, silver give refused |
| combined craft | `build-slot.sh e2e -- bash ports/ironfurnaces/tools/e2e-parent-materials.sh` | 2/2 crafts, exact outputs, ingredients consumed to zero; `PASS` + `EXIT:0` |
| fail-capable | `SELFTEST=parent-materials` same leg | `FAIL: furnaces/allthemodium_furnace: expected minecraft:stonex1, got …allthemodium_furnace…` + `EXIT:1` |
| 0.2.9 main leg re-run | `build-slot.sh run --step e2e -- bash ports/ironfurnaces/tools/e2e.sh` on the unchanged package | `recipe PASS: 21/32 … (11 skipped …)` + `PASS` + `EXIT:0` (`e2e-launcher-0.2.9-rerun.log`) |
| package | `sha256sum ironfurnaces.hmod` before/after | unchanged `f1e841ed…9b5`, 306,180 B; no packed lock/tools |
| gates | `check-slice.py ironfurnaces --strict`, `check-e2e-logs.py ironfurnaces --strict` | exit 0 / exit 0 (see report) |

Caveat worth keeping: the combined leg loads a parent package built at an older pin. It loads
and its tags resolve at `11cd443`, which is all this evidence claims; it does not make the
allthemodium port a current-pin surface, and the ironfurnaces-only game still correctly skips
all eleven. When/if a silver-providing port lands at this pin, the same combined-leg pattern
applies to the silver five.

### Coverage (updated)

| Family | Result |
|---|---|
| silver / allthemodium / vibranium / unobtainium tiers: register, place, smelt, upgrade paths | tested in game (0.2.9 leg, unchanged) |
| carried recipes, vanilla-material 21 | tested in game (0.2.9 leg re-run: 21/32, exact outputs and consumed inputs) |
| allthemodium recipes (`allthemodium_furnace`, `upgrade_allthemodium`) | tested in game **with the parent package loaded** (`e2e-parent-materials.log`: 2/2 crafts, exact output id/count, ingredients consumed to zero, lone-ingot/stick differentials, `SELFTEST=parent-materials` inverts to `EXIT:1`); inert in the ironfurnaces-only game |
| silver recipes (5) | `blocked(no-parent-surface)` — no `c:ingots/silver` member in any port or the pin SDK; `give minecraft:silver_ingot` refused as unknown item in the combined game |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` — no member anywhere (grep §12 empty) |
| rainbow/million furnace | not ported (unchanged) |
| augments, factory, generator, auto IO, XP | not ported (unchanged) |

## Next slice
Family: **the silver recipes once a silver surface exists** — the five rows above are the largest
remaining blocked family (5 of the 9 still inert). Gap line: this section's coverage rows for
silver. It fits the same `machines` shape and needs no new hook: re-run gate §1 (grep
`c:ingots/silver` across ports + the pin SDK); the day a port registers a silver ingot under that
tag (candidates by upstream content: a Modern Industrialization silver slice, an AllTheOres silver
slice, or Silent's Gems' silver set — each needs its own gate first), load that package read-only
beside the 0.2.9 game exactly as `tools/e2e-parent-materials.sh` does and craft `silver_furnace`
(pattern `#G#`/`GXG`/`#G#`, `X=#c:furnaces/iron`) and `upgrade_silver2` in a real table, asserting
the exact output id/count and consumed ingredients, with a lone gold ingot in the silver slots as
the wrong-material differential (result must be `null`) and `SELFTEST=parent-materials` ending
`EXIT:1`. If the gate still finds no member, report `blocked(no-parent-surface)` again with the
fresh grep log — do not provision a fake silver item.

## 0.2.10 — recut at pin 7ec3f5b (2026-12-15)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** (dispatch-gate: OURS on main, publish an Update, never an Add). Gate first
(`../_shared/evidence/ironfurnaces/gate-recut-7ec.log`): licence-gate exit 0
(`Apache-2.0 ... dispatchable`), dispatch-gate exit 0 (`OURS on main ... publish an Update`),
precheck exit 3 (`already ported-partial`, continue not scaffold). Merge state: no open
`ironfurnaces` PR by AdLf0208 on horizon-mods; main entry head is 0.2.9
(sha `f1e841ed…9b5`, owners `[AdLf0208]`, source `AdLf0208/iron_furnaces`), so 0.2.10 is
unused. Author repo verified by `gh repo view AdLf0208/iron_furnaces` (exists, main).
Manifest was 0.2.9 at `11cd4438…`; delivered sha re-measured `f1e841ed…9b5` (306,180 B).

Recut by `repin-port.sh ironfurnaces --bump patch --apply`: horizon
`11cd4438…` → `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, mixins unchanged `e59da909…`,
version 0.2.9 → **0.2.10** (horizon-mod.toml + Cargo.toml). No product-code change was
needed: the hosted ladder at the new pin is green on unchanged `src/` (49 tests).
One harness-only fix, from run 49578992843's failure
(`FAIL: the '+' press did not write subtract 3: ... mode=4 subtract=2` + `EXIT:1`): the
0.2.7 reopen leg presses mode-4 then `+` back-to-back in one panel; on the hosted
software renderer the second click-at can land before repaint. `tools/e2e.sh` now
re-presses `+` only while the server's parsed reply still shows subtract=2 (max 3);
the assertion is unchanged. The identical `+` click in the 0.2.6 leg worked in the
same failed run, so this is click delivery, not a product regression.

Hosted (Tier G primary, `gh-slice.sh`, `ROUTE_DECISION backend=github kind=full`,
GH core 86%, Circle remaining 29859/30000): run **49581060569** success on
`test/github-actions-ironfurnaces` @ `e909537…`, released launcher 0.2.110 direct
(`native-7ec3f5b-… built`, native-build `EXIT:0` guessed from log line). Ladder logs:
unit `49 passed; 0 failed` `EXIT:0`, clippy 0 warnings `EXIT:0`, fmt `EXIT:0`,
package-build `EXIT:0`. Headline e2e: `PASS: two tiers smelted ...` + `EXIT:0`
(incl. recipes `21/32`, 11 parent-material skipped by name; comparator 0/5/3/0/5;
settings buttons 0/0/0/5/5 then 2/3; reopen wire 2 vs default 0; silver 140 /
unobtainium instant; pixel leg lit=4 reopened, lit=0 default). Inverted SELFTEST leg:
`✓ Inverted SELFTEST leg` with `FAIL: expected 'output=none' in 'ironfurnaces netherite ...'`
+ `EXIT:1`. First attempt 49578992843 failure kept in evidence (above).

Screenshots: exported `e2e-shots` artifact mirrored to `shots-49581060569/`; read-open
verdict: reopened panel button 4 yellow-lit `sub=3` (sha256 `21c81caf…d461`) and default
panel button 0 yellow-lit `sub=0` (sha256 `70dbde76…559`), both agree with the parsed
pixel assertions; PNGs then deleted locally (hashes retained here and in gate log).

Notes-tail family, gated per part (this slice's Next-slice gate, audit-closed):
silver recipes (5) — a member now exists in the MI source tree
(`modern_industrialization:silver_ingot` under `c:ingots/silver`), but only inside MI's
native package at retired pin `11cd443…`, which is not a content fixture loadable into
this 7ec3f5b game and recutting MI is outside this slice's ownership:
`blocked(no-parent-surface-at-pin)`. Allthemodium recipes (2): tested previously in the
combined-load evidence slice (parent content package at an older pin). Vibranium /
unobtainium recipes (4): no member in any port or the pin SDK:
`blocked(no-parent-surface)`. No fake member was provisioned.

Package: `ironfurnaces.hmod` **306,212 B**, SHA-256
`70be75df9b5fe6127931f0af81de1520cd9fa29b042c38c9156c7b3dba03c032`, 517 entries, no packed
`Cargo.lock`; `cargo horizon-mod check` and `fits --build 7ec3f5b…` green. Gates on final
bytes: `check-slice.py --strict` ok, `check-e2e-logs.py --strict` both forms ok
(13/13 and 18/18), `verify-sdk-package.py` 1/1, `check-skills.py --notes --strict` PASS.
Not published by this job (orchestrator publishes after this report).

### Coverage (updated)

| Family | Result |
|---|---|
| headline legs at pin 7ec3f5b (smelt tiers, upgrades, comparator/GUI, recipes 21/32, pixel highlight) | tested hosted run 49581060569 (`PASS`/`EXIT:0`, SELFTEST `EXIT:1`) |
| silver recipes (5) | `blocked(no-parent-surface-at-pin)` — MI silver member exists only in its native 11cd443 package |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` — no member anywhere |
| allthemodium recipes (2) | tested previously (combined-load evidence slice), inert without parent package |

## Next slice
Family: **the silver recipes once Modern Industrialization is recut at the current pin** —
gap line: the `blocked(no-parent-surface-at-pin)` row above. It fits the same `machines`
shape with no new hook: once MI ships a current-pin package, build one game carrying both
native packages (launcher native-build with both mods, not a `--dev-mod` content fixture)
and craft `silver_furnace` and `upgrade_silver2` in a real table through
`tools/craft_check.py`, asserting exact output id/count and consumed ingredients, with a
lone gold ingot in the silver slots as the wrong-material differential (`result=null`) and
`SELFTEST=parent-materials` ending `EXIT:1`. Gate first: confirm MI's delivered package
names the current pin and `data/c/tags/item/ingots/silver.json` is inside it; if MI is
still at a retired pin, report `blocked(no-parent-surface-at-pin)` again — do not
provision a fake silver item.

## Evidence-only re-gate — silver recipes vs Modern Industrialization pin (2026-12-15)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/none (evidence only, no Rust change)

Brief: `var/migration/brief-slice-ironfurnaces-silver.md` (conditional). Gate log:
`../_shared/evidence/ironfurnaces/gate-silver-20261215.log`. **No product, recipe, tag or
package change**: `ironfurnaces.hmod` stays **0.2.10**, 306,212 B, SHA-256
`70be75df9b5fe6127931f0af81de1520cd9fa29b042c38c9156c7b3dba03c032` (re-measured unchanged
in the gate log); 0.2.10 is live as manual PR #2358 (`Update ironfurnaces 0.2.10`, open;
main head still 0.2.9) — not duplicated here. No version bump (0.2.11 not used), no silver
item provisioned, MI port read-only throughout (the brief's `ports/modernindustrialization`
path does not exist; the port is `ports/modern_industrialization`).

### Gate measurement (MI is the authority)

| Source | Measured |
|---|---|
| MI manifest `ports/modern_industrialization/horizon-mod.toml` | version `0.2.28`, `horizon = "11cd4438f756aa5ed1fb90802dfde0cf7a9e38be"` |
| MI delivered `modern_industrialization.hmod` | 774,428 B, SHA-256 `d8061a7e2fad7c9d718adaed0089d6d07ad51a25f6b58d791e6b86421ffe1740`; inside its `horizon-mod.toml`: version `0.2.28`, horizon `11cd4438…` (same retired pin) |
| `c:ingots/silver` in MI package | present: `data/c/tags/item/ingots/silver.json` = `[modern_industrialization:silver_ingot]`, plus the item declaration/model/texture — but inside the retired-pin native package only |

So the member exists exactly as the 0.2.10 section recorded, and still only at pin
`11cd443…`: it cannot be loaded into this `7ec3f5b` game as a current-pin surface, and
recutting MI is outside this slice's ownership. Verdict, dated 2026-12-15:
silver recipes (5) `blocked(no-parent-surface-at-pin)` — unchanged. The five recipes
(`furnaces/silver_furnace` `#G#`/`GXG`/`#G#` with `#=#c:ingots/silver`; `silver_furnace2`;
`upgrade_silver`; `upgrade_silver2`; `upgrade_gold2` with `X=#c:ingots/silver`) are cited
in full in the gate log. Vibranium/unobtainium (4) stay `blocked(no-parent-surface)`;
allthemodium (2) stays tested-by-combined-load previously, inert without its parent package.

### Proof standing (bytes unchanged, no new hosted run)

Because the package bytes are identical to the 0.2.10 recut, its hosted evidence stands
per leg: run 49581060569 ladder (49 unit tests, clippy/fmt EXIT:0, released-launcher
native-build EXIT:0), default e2e `PASS` + `EXIT:0` (21/32 recipes, comparator/GUI,
reopen wire 2 vs 0, pixel highlight lit=4/lit=0 with vision verdict + hashes in the
0.2.10 section), inverted SELFTEST `EXIT:1`. A new hosted run on identical bytes would
prove nothing new, so none was dispatched; `gh-slice.sh` route was not invoked. Local/
remote fallback legs: none needed and none used (both kept as fallback-only; stubs not
invoked). Artefact cleanup: nothing created this slice (gate log + this section only);
prior slice's deletions stand (shots PNGs 758 KB, `target/` ~1.2 MB); no
`~/.cache/horizon-e2e/7ec3f5b/ironfurnaces` exists to delete.

### Coverage (unchanged rows, re-dated)

| Family | Result |
|---|---|
| silver recipes (5) | `blocked(no-parent-surface-at-pin)` — re-gated 2026-12-15: MI 0.2.28 still names `11cd443…` in manifest and package |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |
| allthemodium recipes (2) | tested previously (combined-load evidence slice), inert without parent package |

## Next slice
Family: **the silver recipes once Modern Industrialization is recut at the current pin** —
gap line: the `blocked(no-parent-surface-at-pin)` row above, re-dated 2026-12-15. It fits
the same `machines` shape and needs no new hook: re-run this gate (MI manifest horizon +
`data/c/tags/item/ingots/silver.json` inside its delivered package); the day MI names
`7ec3f5b46c…` (or a later campaign pin), build one game carrying both native packages and
craft `silver_furnace` and `upgrade_silver2` in a real table through
`tools/craft_check.py`, asserting exact output id/count and consumed ingredients, with a
lone gold ingot in the silver slots as the wrong-material differential (`result=null`)
and `SELFTEST=parent-materials` ending `EXIT:1`, headline legs green in the same hosted
run, bump only then (verify the next version unused against registry main / open PR
#2358's successor state). If MI still names a retired pin, report
`blocked(no-parent-surface-at-pin)` again — do not provision a fake silver item.

## 0.2.11 — silver recipes craft with MI at the current pin (2026-12-15)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** (0.2.11 verified unused: registry main head 0.2.9, open PR #2358 carries 0.2.10;
not duplicated). Gate log: `../_shared/evidence/ironfurnaces/gate-silvercraft-20261215.log`.
MI re-measured from its built package (read-only input, never edited): manifest and
in-package `horizon-mod.toml` both version `0.2.29`, horizon
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`; delivered `modern_industrialization.hmod`
774,456 B, SHA-256 `2530dfa37b6644d863615bb98bd3630db0998a420ba04695ced5b81c53e302ec`
(1,882 entries; a concurrent MI slice advanced the port to 0.2.30 at the same pin
during this slice — re-measured after: 786,345 B, sha `77b9b9fe…`, same
`c:ingots/silver` tag and item; this slice's staging copies and verdicts used the
0.2.29 bytes named here); inside it `data/c/tags/item/ingots/silver.json` =
`[modern_industrialization:silver_ingot]` with the item declaration present; vibranium /
unobtainium hits 0. The five ironfurnaces silver recipes re-verified from the
2026-12-15 gate cites (unchanged files).

### Both-packages route (mechanism, stated honestly)

The hosted template builds one mod (`native-build "$PWD"` in the author repo), so it
cannot load MI beside ironfurnaces. The launcher's `native-build [FOLDER]` accepts "a mod
folder … or a folder of them": the licensed local both-mod leg therefore staged both port
trees (ironfurnaces + read-only MI) under one folder and ran one released-launcher
0.2.110 `native-build` — log: `Compiling ironfurnaces (1 of 2)`,
`Compiling modern_industrialization (2 of 2)`, one selected game carrying both mods'
`horizon-native-mods/` trees. Headline legs were re-proven hosted on the same final
bytes (run 49595322676, below); the craft leg is the local both-mod leg. Local/remote
fallback wording otherwise stands (stubs not invoked; no other local leg used).

### Red then green

Red (ironfurnaces-only game, same harness, `e2e-silver-red.log`):
`give modern_industrialization:silver_ingot -> count 0` +
`FAIL: item did not register: modern_industrialization:silver_ingot` + `EXIT:1`.
Green (both-packages game, `e2e-silver-both-0211.log`, on 0.2.11 bytes):

```
silver parent-surface: give modern_industrialization:silver_ingot -> {"given":1,"ok":true} count=1
craft furnaces/silver_furnace: grid={'modern_industrialization:silver_ingot': 4, 'minecraft:glass': 4, 'ironfurnaces:iron_furnace': 1} result={"count": 1, "item": "ironfurnaces:silver_furnace", "slot": 200}
  consumed furnaces/silver_furnace: {'modern_industrialization:silver_ingot': 0, 'minecraft:glass': 0, 'ironfurnaces:iron_furnace': 0}, output=1
craft upgrades/upgrade_silver2: grid={'modern_industrialization:silver_ingot': 4, 'minecraft:glass': 4, 'minecraft:iron_ingot': 1} result={"count": 1, "item": "ironfurnaces:upgrade_silver2", "slot": 200}
  consumed upgrades/upgrade_silver2: {'modern_industrialization:silver_ingot': 0, 'minecraft:glass': 0, 'minecraft:iron_ingot': 0}, output=1
one gold ingot -> {"count": 9, "item": "minecraft:gold_nugget", "slot": 200}
one stick -> null
recipe PASS: 2/2 silver parent-surface recipes crafted ...
PASS: silver_furnace and upgrade_silver2 crafted in a real table in the both-packages game ...
EXIT:0
```

The lone-gold differential reads vanilla's nugget recipe (9 nuggets), not null — the
same trap as lone copper — so the assertion is "no silver output" with the observed
result quoted. `SELFTEST=parent-materials` inverts the first output:
`FAIL: furnaces/silver_furnace: expected minecraft:stonex1, got {…silver_furnace…}` +
`EXIT:1` (`e2e-silver-selftest-0211.log`). Allthemodium (2) was not re-run here (its
parent content package is unchanged; the combined-load verdict stands).

### Hosted headline (same final bytes)

Run **49595322676** success (`ROUTE_DECISION backend=github kind=full`, GH core 98%,
Circle 29631/30000): unit `49 passed; 0 failed` EXIT:0 (baseline intact), clippy/fmt/
native-build/package EXIT:0, default e2e `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1`.
Exported shots read-opened: reopened panel button 4 yellow-lit `sub=3`
(sha256 `47fa0548…5a29`), default panel button 0 yellow-lit `sub=0`
(sha256 `02dfcc7b…c26d`), agreeing with parsed `lit='4'`/`lit='0'`; PNGs deleted
locally after the verdict.

Package: `ironfurnaces.hmod` **306,212 B**, SHA-256
`39060f2600b94695177a220851093550bdba26ac4319c92b5d14e91dd71fad98`, 517 entries, no packed
`Cargo.lock`; check/fits green. Gates: check-slice strict ok, check-e2e-logs both forms
ok (18/18, 20/20), verify-sdk-package 1/1. Not published by this job.

### Coverage (updated)

| Family | Result |
|---|---|
| silver recipes `silver_furnace`, `upgrade_silver2` | tested in both-packages game (exact outputs/consumed; lone gold → nuggets observed, no silver output; `SELFTEST=parent-materials` EXIT:1) |
| silver recipes `silver_furnace2`, `upgrade_silver`, `upgrade_gold2` | carried, same `#c:ingots/silver` surface now present; not individually crafted this slice (minimal subset per brief) |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` — 0 hits in MI 0.2.29 package |
| allthemodium recipes (2) | tested previously (combined-load evidence slice) |
| headline legs at 0.2.11 | tested hosted run 49595322676 |

## Next slice
Family: **the remaining three silver recipes in the both-packages game** — gap line:
the `silver_furnace2`/`upgrade_silver`/`upgrade_gold2` row above. Same both-mod route
(folder-of-them native-build, MI read-only): extend `tools/craft_silver_check.py` to
`furnaces/silver_furnace2` (copper furnace + 8 silver), `upgrades/upgrade_silver`
(cobblestone tool-materials + copper ingot + 6 silver) and `upgrades/upgrade_gold2`
(gold ingot + silver + gold block), asserting exact output id/count and consumed
ingredients for each, with the lone-gold and lone-stick differentials retained and
`SELFTEST=parent-materials` ending `EXIT:1`; headline legs green hosted on the same
bytes. No product change is expected — this is evidence completion for carried recipes
whose parent surface now exists; if any of the three fails to craft, record the exact
observed result and keep that row blocked with the reason.

## 0.2.12 — the remaining three silver recipes in the both-packages game (2026-12-15)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** (0.2.12 verified unused: registry main head 0.2.9; open PR #2358 retitled
`Update ironfurnaces 0.2.11` — not duplicated). Gate log:
`../_shared/evidence/ironfurnaces/gate-silver3-20261215.log`. MI re-measured from its
built 0.2.30 package (read-only; slice11 gated 0.2.29 precedent recorded there):
manifest + in-package version `0.2.30`, horizon `7ec3f5b46c…`, 786,345 B, SHA-256
`77b9b9fed7f66951566826e856f6e164c13a7617840f05a5f51d2d5d4fa2b77f`;
`c:ingots/silver` = `[modern_industrialization:silver_ingot]`. The three recipe grids
re-verified from their JSONs; `#c:furnaces/copper` member is `ironfurnaces:copper_furnace`.

Route re-verified: hosted template is one-mod-only, so the licensed local both-mod
folder-of-them leg (slice11 form) staged current MI bytes beside ironfurnaces and ran
one released-launcher 0.2.110 `native-build` (`Compiling ironfurnaces (1 of 2)` /
`Compiling modern_industrialization (2 of 2)`). No silver provisioned by the harness
beyond giving MI's own ingot; MI tree read-only.

Red (ironfurnaces-only game, extended harness, `e2e-silver3-red.log`):
`give modern_industrialization:silver_ingot -> count 0` + `FAIL` + `EXIT:1`.
Green (both-packages game on 0.2.12 bytes, `e2e-silver3-both-0212.log`):

```
craft furnaces/silver_furnace2: grid={'modern_industrialization:silver_ingot': 8, 'ironfurnaces:copper_furnace': 1} result={"count": 1, "item": "ironfurnaces:silver_furnace", "slot": 200}
  consumed furnaces/silver_furnace2: {'modern_industrialization:silver_ingot': 0, 'ironfurnaces:copper_furnace': 0}, output=1
craft upgrades/upgrade_silver: grid={'modern_industrialization:silver_ingot': 7, 'minecraft:cobblestone': 1, 'minecraft:copper_ingot': 1} result={"count": 1, "item": "ironfurnaces:upgrade_silver", "slot": 200}
  consumed upgrades/upgrade_silver: {'modern_industrialization:silver_ingot': 0, 'minecraft:cobblestone': 0, 'minecraft:copper_ingot': 0}, output=1
craft upgrades/upgrade_gold2: grid={'minecraft:gold_ingot': 7, 'modern_industrialization:silver_ingot': 1, 'minecraft:gold_block': 1} result={"count": 1, "item": "ironfurnaces:upgrade_gold2", "slot": 200}
  consumed upgrades/upgrade_gold2: {'minecraft:gold_ingot': 0, 'modern_industrialization:silver_ingot': 0, 'minecraft:gold_block': 0}, output=1
one gold ingot -> {"count": 9, "item": "minecraft:gold_nugget", "slot": 200}
one stick -> null
recipe PASS: 5/5 silver parent-surface recipes crafted with exact outputs and consumed inputs ...
PASS: silver_furnace, upgrade_silver2, silver_furnace2, upgrade_silver and upgrade_gold2 crafted ...
EXIT:0
```

`silver_furnace` + `upgrade_silver2` re-crafted in the same run (5/5 total).
`SELFTEST=parent-materials` inverts the first output → `FAIL` + `EXIT:1`
(`e2e-silver3-selftest-0212.log`). Hosted headline on the same final bytes: run
**49601717663** success (`ROUTE_DECISION backend=github kind=full`): 49 unit tests
EXIT:0, default e2e `PASS` + `EXIT:0`, SELFTEST `EXIT:1`; exported shots read-opened
(button 4/`sub=3` sha `5b994c31…fb6`, button 0/`sub=0` sha `215f0cc9…7ea7`, agreeing
with parsed), PNGs deleted locally. Package built twice, `cmp` identical, deployed at
root: **306,212 B**, SHA-256 `d867e45ff8a19dc04802e89a7bcefb7003cca75a6ebe46099d7d13b6e07bf4af`;
check/fits green. Gates: check-slice ok, check-e2e-logs both forms ok,
verify-sdk-package 1/1, check-skills PASS. Not published by this job.

### Coverage (updated)

| Family | Result |
|---|---|
| silver recipes (5): `silver_furnace`, `upgrade_silver2`, `silver_furnace2`, `upgrade_silver`, `upgrade_gold2` | tested in both-packages game (exact outputs/consumed each; lone gold → nuggets observed, no silver output; `SELFTEST=parent-materials` EXIT:1) — silver family complete |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` — 0 hits in MI 0.2.30 |
| allthemodium recipes (2) | tested previously (combined-load evidence slice) |
| headline legs at 0.2.12 | tested hosted run 49601717663 |

## Next slice
Family: **the allthemodium two recipes re-verified in a three-package game** — gap line:
the allthemodium row above (proven only against the older-pin content package in the
evidence slice). Route: folder-of-them staging with ironfurnaces + MI (current pin,
re-measured) + the allthemodium content package loaded read-only beside the built game
(`--dev-mod` form proven for that content package), craft `allthemodium_furnace` and
`upgrade_allthemodium` via `tools/craft_parent_check.py` (exact outputs/consumed,
lone-ingot no-upgrade-output differential, `PARENT_SELFTEST=1` inverting to `EXIT:1`),
headline hosted green on the same bytes; bump only if the package changes. If the
allthemodium content package will not load at the current pin, record
`blocked(parent-package-pin)` for that row with the observed launch error — do not
re-cut the allthemodium port from this slice (read-only input only).

## 0.2.13 — allthemodium two recipes re-verified in the three-package game (2026-12-15)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

**Update** (0.2.13 verified unused: registry main head 0.2.9; open PR #2358 retitled
`Update ironfurnaces 0.2.12` — not duplicated). Gate log:
`../_shared/evidence/ironfurnaces/gate-allthemodium-20261215.log`. Package-pin
measurements (both parents read-only, never edited, allthemodium never re-cut here):
MI at gate `0.2.31`, horizon `7ec3f5b46c…`, 801,243 B, SHA-256
`dcb97aeef2313a5fb6e0f93e03d74819f625a6702e4e0d4a32d156c521d24de0`,
`c:ingots/silver` present. Allthemodium content package: `allthemodium.hmod`
20,823 B, SHA-256 `8845604bfc4be269cf58d3d1e02696b3281174d38353933c795a05bd8f196dee`,
63 entries, content-only (`api = "0.2"`, no `[native]`/pin field, version
`1.21.1-3.2.1`); item/tag declarations for `allthemodium_ingot`/`allthemodium_block`
present. The two recipe grids re-verified from their JSONs (4 ingots + 4 blocks +
netherite furnace / netherite ingot).

Route: hosted template is one-mod-only; the licensed local three-package leg (slice11/12
form) built ironfurnaces+MI by folder-of-them `native-build` and launched with the
allthemodium content package read-only via `--dev-mod`. The content package loads at
this pin (green below; no `blocked(parent-package-pin)`).

Red (same both-mod game, `THREE_NO_PARENT=1`, `e2e-three-red.log`):
`give allthemodium:allthemodium_ingot -> count 0` + `FAIL` + `EXIT:1`.
Green (three-package game, 0.2.13 bytes, `e2e-three-both-0213.log`):

```
craft furnaces/allthemodium_furnace: grid={'allthemodium:allthemodium_block': 4, 'allthemodium:allthemodium_ingot': 4, 'ironfurnaces:netherite_furnace': 1} result={"count": 1, "item": "ironfurnaces:allthemodium_furnace", "slot": 200}
  consumed furnaces/allthemodium_furnace: {'allthemodium:allthemodium_block': 0, 'allthemodium:allthemodium_ingot': 0, 'ironfurnaces:netherite_furnace': 0}, output=1
craft upgrades/upgrade_allthemodium: grid={'allthemodium:allthemodium_block': 4, 'allthemodium:allthemodium_ingot': 4, 'minecraft:netherite_ingot': 1} result={"count": 1, "item": "ironfurnaces:upgrade_allthemodium", "slot": 200}
  consumed upgrades/upgrade_allthemodium: {'allthemodium:allthemodium_block': 0, 'allthemodium:allthemodium_ingot': 0, 'minecraft:netherite_ingot': 0}, output=1
one allthemodium ingot -> {"count": 9, "item": "allthemodium:allthemodium_nugget", "slot": 200}
one stick -> null
recipe PASS: 2/2 parent-surface recipes crafted with exact outputs and consumed inputs ...
```

Silver regression in the same launch: 5/5 silver recipes re-crafted exact (log tail).
`PARENT_SELFTEST=1` inverts the first output → `FAIL` + `EXIT:1`
(`e2e-three-selftest-0213.log`). Hosted headline on the same final bytes: run
**49608705815** success (`ROUTE_DECISION backend=github kind=full`): 49 unit tests
EXIT:0, default e2e `PASS` + `EXIT:0`, SELFTEST `EXIT:1`; exported shots read-opened
(button 4/`sub=3` sha `1f5c744b…8cc5`, button 0/`sub=0` sha `4d5d7acb…8108`, agreeing
with parsed), PNGs deleted locally. Package built twice, `cmp` identical, deployed at
root: **306,212 B**, SHA-256 `4f870e4e4495e7e1971f1d0b2a4ccc5f7dd8ad32b5924abb07e446b978e269b0`;
check/fits green. Gates: check-slice ok, check-e2e-logs both forms ok,
verify-sdk-package 1/1, check-skills PASS. Not published by this job.

### Coverage (updated)

| Family | Result |
|---|---|
| allthemodium recipes (2) | tested in three-package game at pin 7ec3f5b (exact outputs/consumed; lone ingot → nuggets observed, no upgrade/furnace output; `PARENT_SELFTEST=1` EXIT:1) |
| silver recipes (5) | tested (0.2.11/0.2.12) + re-crafted as regression in the same three-package run |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` — still no member in any current package |
| headline legs at 0.2.13 | tested hosted run 49608705815 |

## Next slice
Family: **augments / factory / generator gate** — the last declared `not ported` rows in
this port's gap list (notes.md §Gaps 2). Gate first, per part, before any implementation:
grep the current pin SDK surface (`ports/_shared/sdk/7ec3f5b/surface.json`) and the jar
inventory for each family's required surface (augment slots/effects on the furnace block
entity, factory multi-slot block entity + menu, generator FE buffer + energy capability,
auto-IO hopper/pipe interaction, XP collection hook). For each part report
implementable (named stamped symbol + in-game assertion in the brief) or
`blocked(<symbol>)` with the grep evidence; a stopped gate naming the gaps is a complete
result. Do not provision fake items or register inert blocks for features the pin cannot
express. The silver/allthemodium recipe families are complete; vibranium/unobtainium
stay `blocked(no-parent-surface)` until a parent port ships those ingots at the then
current pin (re-gate then, exactly as silver was).

## 0.2.14 — XP collection: smelt experience saved, awarded on take, dropped on break (2026-12-16)

Skills: superpowers/using-superpowers, writing-plans, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md`. **Update** (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority); this is the machines shape's own block-entity half, no re-tier. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-augments-factory-generator-20261216.log`.

- **Scoped goal:** the notes tail `## Next slice` quoted verbatim in the log — the augments / factory / generator gate, with the parts it names: augment slots/effects, factory multi-slot block entity + menu, generator FE buffer + energy capability, auto-IO hopper/pipe interaction, XP collection hook.
- **Gates:** `licence-gate.py ironfurnaces` → `Apache-2.0 status=ported-partial -> dispatchable`, exit 0; `dispatch-gate.py ironfurnaces` → `OURS on main ... publish an Update, never an Add`, exit 0.
- **No recut:** the manifest was already `0.2.13` at `7ec3f5b46c…` (the campaign pin, not a retired one); delivered package re-measured **306,212 B**, SHA-256 `4f870e4e4495e7e1971f1d0b2a4ccc5f7dd8ad32b5924abb07e446b978e269b0`, exactly the 0.2.13 record.
- **Merge state:** PR **#2358** `Update ironfurnaces 0.2.13` is **MERGED** (2026-12-15T20:25Z); the `main` entry's head version is **0.2.13**, owners `[AdLf0208]`; no open ironfurnaces PR. **0.2.14 is unused.** Author repo: `AdLf0208/iron_furnaces` (PUBLIC, default `main`).

Per part, measured in the gate log:

| Part | Pin surface cited | Verdict |
|---|---|---|
| augments | `ModContainer { slots: usize, … }` (`horizon-mod-vocab/src/item/containers.rs:209-215`), `menu_part` (`parts/menus.rs:35`), `LevelRef::recipe_for(recipe_type, inputs)` (`mod_api_generated_host.rs:1942`), stamped `screen`/`screen_draw`/`screen_click`/`menu_button` | implementable |
| factory | the same multi-slot container + own menu JSON + screen hooks; upstream `FACTORY_INPUT = 7..12`, `factoryCookTime[6]` (`BlockIronFurnaceTileBase.java:84,91`) | implementable |
| generator | `Registrar::block_energy` (`parts/default_capabilities.rs:46`), `ModEnergyBuffer` (`containers.rs:233`), `block_entity_capability` (`parts/block_entities.rs`), `register_recipe_type` (`parts/crafting_recipes.rs:4`), `recipe_for`, `fn:move_energy` | implementable |
| auto IO | `hook:prepare_hopper_transfer` `e30aa449…`, `hook:hopper_inventory_search` `e30aa449…`, `hook:hopper_pickup_item` `236965df…`; container `faces`/`inputs`/`outputs` | implementable |
| XP | `RecipeMatch.experience: f32` (`item/crafting.rs:226-234`), `hook:menu_slot_take` `09b8d3d5…`, `LevelRef::award_experience` (`mod_api_generated_host.rs:2969`), `hook:exp_drop` `114bbd30…` | implementable |

The **minimal complete subset carried is XP**: it is the smallest family with a fail-capable parsed assertion, and it needs no new menu, item or block. Augments, factory, generator and auto IO stay gated for their own slices (each needs a new menu/GUI or energy surface first); nothing inert was provisioned.

### What changed

Upstream: a completed smelt counts its recipe (`setRecipeUsed`, `BlockIronFurnaceTileBase.java:2081-2085`); taking the result awards the stored recipes' experience at the player (`SlotIronFurnace.java:67` -> `unlockRecipes` -> `splitAndSpawnExperience`, `:2095-2128`); breaking the furnace awards it at the furnace (`BlockIronFurnaceBase.java:296`).

This port: the saved key `Experience` holds **hundredths of a point** (an integer, so a 0.7 smelt's fraction survives a save), accumulated from the matched recipe's `experience` on every completed smelt. When the result slot is empty (the output was taken, or a hopper pulled it) the tick releases whole points with `LevelRef::award_experience` at the furnace and keeps the fraction; a broken furnace answers the same stored points through the `exp_drop` Block-part hook. `/ironfurnaces info` now ends `xp=<points>.<hundredths>`. Pure rules `experience_hundredths`, `xp_after_smelt`, `xp_split`, `xp_release`, `xp_text` are unit-tested in `src/support.rs`.

**Measured trap:** the global `menu_slot_take` hook does **not** reach the mod for the integrated player's take in this build (run 49774068003: the take emptied the result slot but left `xp=1.00` stored). The tick observes the emptied slot instead, which also covers a hopper pull. A creative break also drops no experience at the pin (`crates/horizon-client/src/game.rs:4542` wraps the drop path in `if !creative`), so the break leg is a survival break (run 49777769462 failed on exactly that before the fix).

### Red then green

Red (local snippet run; the rest of the ladder is hosted): `sdk-test-red-0.2.14.log` — **49 passed, 3 failed**, each `not yet implemented: 0.2.14: …` from the `todo!()` stubs, so the 49-test baseline was intact.
Green: `sdk-test-0.2.14.log` and the hosted `unit.log` — **53 passed, 0 failed** (49 + 4 new).

### In-game assertion (quoted from the hosted run 49779658178, mirrored `e2e-human.log`)

```
== XP: a take from the result slot awards the stored experience ==
  info(28,64,-8) after the take: ironfurnaces iron 28 64 -8 burn=847/1280 cook=0/160 input=none fuel=none output=none xp=0.00
  xp points after the take: 1
...
== XP: breaking a furnace drops what it still stores ==
  info(32,64,-8): ironfurnaces netherite 32 64 -8 burn=27/40 cook=0/5 input=none fuel=none output=minecraft:diamond:1 xp=1.00
  xp points before the break: 1
  experience orbs still loose after the break: 0; xp points 1 -> 2
```

Diamond ore is exactly 1.0 experience, so both deltas are exact: the take read `xp=0.00` and the player's points rose by 1; the survival break of a furnace holding `xp=1.00` raised them by another point.

### Fail-capability

The assertion failed for real before it passed, twice: run **49774068003** `FAIL: the take awarded 0 points, want 1` (the take hook never reached the mod), and run **49777769462** `FAIL: the broken furnace dropped 0 points, want 1` (creative break). `SELFTEST=xp` additionally inverts the take's expected point delta for a manual leg; the hosted inverted leg is `SELFTEST=1` (the netherite output assertion), which ended `EXIT:1` as required:
`FAIL: expected 'output=none' in 'ironfurnaces netherite 4 64 -8 burn=29/40 cook=0/5 input=none fuel=none output=minecraft:iron_ingot:1 xp=0.70'`.

### Ladder (hosted, `gh-slice.sh`, run 49779658178)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=github kind=full` (Circle token suspended -> GH probe) |
| unit | `test result: ok. 53 passed; 0 failed` `EXIT:0` |
| clippy / fmt | `EXIT:0` / `EXIT:0` |
| package build | `EXIT:0` |
| native-build | `native-7ec3f5b-aaecd7ea1ffb built and selected for its instance.` `EXIT:0` |
| default e2e | `PASS: …` + `EXIT:0` |
| inverted SELFTEST | `FAIL: …` + `EXIT:1` |

Screenshots: `e2e-shots-49779658178` mirrored to `../_shared/evidence/ironfurnaces/shots-49779658178/`; parsed pixel lines were `active=ffd25a lit=4 samples=…4:ffd25a` (reopened panel) and `active=ffd25a lit=0 samples=0:ffd25a,…` (default panel). Frames opened through the read tool, sha256 `919c05f1…c639` (default-panel) and `681e65d8…73a0` (reopened-panel) recorded in `shots-manifest.txt`, then the PNGs were deleted locally. No new visual claim is made by this slice: its XP assertions are parsed, not pixel.

### Package

Built twice with `rm -f Cargo.lock && cargo horizon-mod build`, `cmp` identical, deployed at the port root:
**`ironfurnaces.hmod` 308,422 B, SHA-256 `c7f3ff7af9145589086b3a2e34f3956d70e1df4ad7d088540c75cb4a0f5c8da7`, 517 entries, no packed `Cargo.lock`.**
`cargo horizon-mod check`: `ironfurnaces 0.2.14 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `fits --build 7ec3f5b46c…`: `7ec3f5b  made for` `EXIT:0`.
Gates on the final bytes: `check-slice.py --strict` ok, `check-e2e-logs.py --strict` both forms ok, `verify-sdk-package.py` 1/1, `check-skills.py --notes --strict` PASS. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family | Result |
|---|---|
| XP: stored from a smelt, `xp=` readout, kept fraction | tested hosted (`xp=1.00` before, `xp=0.00` after the take) |
| XP: awarded on result take | tested hosted (player points 0 -> 1, exact for a 1.0 recipe) |
| XP: dropped on break | tested hosted (survival break of `xp=1.00`, points 1 -> 2) |
| augments (slots + effects) | gate: implementable, not carried this slice |
| factory (multi-slot block entity + menu) | gate: implementable, not carried this slice |
| generator (FE buffer + energy capability) | gate: implementable, not carried this slice |
| auto IO (hopper/pipe) | gate: implementable, not carried this slice |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |

## Next slice
Family: **augments: the three augment slots and one proven effect** - gap line: the gate's `augments … implementable` row above (and §Gaps 2). It fits the same `machines` shape: declare the six carried augment items from the jar's own models/recipes, widen the container and menu to the jar's slots 3-5, and read one effect in the tick (the speed augment's cook-time halving) with the jar's `ItemAugmentSpeed` semantics. In-game assertion: an iron furnace with a speed augment in its green slot finishes a raw-iron smelt in half the ticks of the same furnace without it (parsed `cook=` progress at a fixed tick, the no-augment furnace as the differential), `SELFTEST=augments` inverting it to `EXIT:1`; headline hosted green on the same bytes. Gate first: `SlotIronFurnaceAugment{Red,Green,Blue}` acceptance per colour and the augment recipe JSONs at the carried version.

## 0.2.15 - Augments: the six items, the colour slots and the speed augment's halved cook (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md`. **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the container, the menu and the tick are that shape's own block-entity half.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-augments-20261216.log`.

- Scoped goal: the then-notes tail `## Next slice` (the augments row), quoted verbatim in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0 status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2539** `Update ironfurnaces 0.2.14` **MERGED** 2026-12-16T11:38:17Z; no open ironfurnaces PR; the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces`; author repo PUBLIC, default `main`. **0.2.15 is unused.**
- Per part: augment slots + per-colour acceptance **implementable** (`menu_slot_rules`, `ModContainer.slots`), speed effect **implementable** (the tick reads the GREEN slot), augment items/recipes **carryable** (jar data; `c:stones` / `c:dusts/redstone` declared from `minecraft:stone` / `minecraft:redstone`). No `blocked(<symbol>)`.

### What changed

Upstream (`BlockIronFurnaceTileBase.java:80-82,240-258`, `SlotIronFurnaceAugment{Red,Green,Blue}`): three augment slots after input/fuel/output, one item per slot and only its colour family, and `getCookTime()` halving the scaled cook time while `ItemAugmentSpeed` sits in GREEN (the fuel burn divides with it too).

This port:
- the six augment items declared (`data/ironfurnaces/horizon/item/augment_*.json`, the `minecraft:stick` template), their six shaped recipes, the convention tags they need and their creative-tab entries; the models and textures were already carried;
- the container is six slots (0 input, 1 fuel, 2 output, 3 red, 4 green, 5 blue): faces still reach 0-2 only, inputs 0/1, outputs 2, and the menu JSON is `{"slots": 6, "data_slots": 6, "results": [2]}`;
- `menu_slot_rules` on the furnace's own menu type: an augment slot takes only its colour family, one item (`augment_rule`, unit-tested for all six items and a non-augment);
- the tick reads the GREEN slot: `cook_total` halves the cook time after the recipe scaling (at least one tick) and the burn follows it;
- the tier upgrade carries all six slots; `/ironfurnaces info` prints `red=` `green=` `blue=`.

### Red then green

Green: the hosted ladder, **55 passed, 0 failed** (the 0.2.14 baseline 53 plus `the_speed_augment_halves_the_cook_time_and_the_fuel_it_burns` and `the_augment_slots_take_their_own_colour_only_and_one_item`), fmt and clippy `-D warnings` EXIT:0.
Red: not preserved - the slice ran across a provider respawn and only green unit logs survived it; the in-game differential below is the fail-capable proof on the final bytes.

### In-game assertion (hosted run 49934195911, mirrored `e2e-human.log`)

```
  info(8,64,-6): ironfurnaces iron 8 64 -6 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=ironfurnaces:augment_speed:1 blue=none xp=0.00
  info(8,64,-6): ... red=none green=ironfurnaces:augment_speed:1 blue=none ...
  info(8,64,-6): ... red=ironfurnaces:augment_blasting:1 green=ironfurnaces:augment_speed:1 blue=none ...
  info(8,64,-6): ... red=ironfurnaces:augment_blasting:1 green=ironfurnaces:augment_speed:1 blue=ironfurnaces:augment_factory:1 ...
  cook totals with/without the speed augment: 80 / 160 (want 80 / 160)
  augmented: ironfurnaces iron 8 64 -6 burn=528/640 cook=0/80 input=none fuel=none output=minecraft:iron_ingot:1 red=ironfurnaces:augment_blasting:1 green=ironfurnaces:augment_speed:1 blue=ironfurnaces:augment_factory:1 xp=0.70
  plain:     ironfurnaces iron 12 64 -6 burn=1161/1280 cook=120/160 input=minecraft:raw_iron:1 fuel=none output=none red=none green=none blue=none xp=0.00
```

A stack of two speed augments left exactly one in the green slot (`getMaxStackSize()` = 1), the red slot refused the green one and took a blasting one, and the blue slot took a factory one - all through the real menu with `ctl click-slot`.

### Fail-capability

- The differential: the plain iron furnace was still cooking (`cook=120/160`, no output) when the augmented one had finished at 80 ticks; a missing speed effect would read `160` and fail the parsed assertion.
- `SELFTEST=augments` (hosted leg, EXIT:1): `FAIL: SELFTEST augments: the flipped assertion passed, so it proves nothing` - the inverted demand ("the augmented furnace still cooks") is false because it finished. Both branches of that leg exit 1, so the leg re-confirms the finish rather than distinguishing a broken effect; the 80-vs-160 differential is the real fail-capable check.
- `SELFTEST=1` (the netherite assertion inverted, EXIT:1): `FAIL: expected 'output=none' in 'ironfurnaces netherite 4 64 -8 ... output=minecraft:iron_ingot:1 ... xp=0.70'`.

### Ladder (hosted, run 49934195911 on branch f4bfcce)

| Step | Result |
|---|---|
| unit | `test result: ok. 55 passed; 0 failed` EXIT:0 |
| fmt / clippy | EXIT:0 / EXIT:0 |
| package build | EXIT:0 |
| native-build | `native-7ec3f5b-bf3b709653e4 built and selected for its instance.` EXIT:0 |
| default e2e | `PASS: ...` + EXIT:0 |
| inverted SELFTEST=1 | EXIT:1 |
| inverted SELFTEST=augments | EXIT:1 |

Earlier hosted attempts failed only in the harness, and were fixed here: the menu leg still demanded three furnace slots (run 49891309109), the augment row stood on the End exit portal whose win screen refuses every interact (runs 49906328198, 49912476339), and the pocket fill of a y=64 GUI open cleared the y=100 screenshot furnace (run 49923206414).

Visual: screenshots read-open 2 frame(s), sha256 f7bcbb2df6b31e79947beedfe267ea947445606827334392e67d6a9975149b43 1ea3f393900c49d0546abfa12ceda57f53d0ba8dec26879ad576cb1957015a7b, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full, GH core 89%); single backend: no other backend tried

The frames agree with the parsed pixel lines: the reopened panel lights only button 4 (`4:ffd25a`, the rest grey) and the fresh default panel lights only button 0 (`0:ffd25a`); the three augment wells are drawn in the left column. Hashes are in `shots-manifest.txt` and `../_shared/evidence/SCREENSHOT-HASHES.txt`; the PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **315,176 B**, SHA-256 `ead5a77ae3e5be3bbbcc665ffa110f28dce71d3e68ada60528074a70d22dca75`, 531 entries, no packed `Cargo.lock`. Two independent builds were byte-identical (`/tmp/opencode/ironfurnaces-build1.hmod` and `target/horizon-mod/ironfurnaces.hmod`) and `cmp` against the deployed file is empty. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family | Result |
|---|---|
| augment items (6) | tested: all six crafted in the real table with exact outputs (27/38 recipes); speed, blasting and factory placed through the menu |
| augment recipes (6) | tested (shaped, exact output, ingredients consumed) |
| green slot | tested: took speed; a stack of two left exactly one item (max stack 1) |
| red slot | tested: refused speed, took blasting |
| blue slot | tested: took factory |
| speed effect | tested: cook total 80 against a plain 160, finished while the plain furnace still cooked |
| fuel / blasting / smoking / factory / generator effects | gate: implementable, not carried (each needs its own slice) |
| factory / generator / auto IO | gate: implementable, not carried (see the gate table) |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |

## Next slice

Family: **auto IO** - the gate's `auto IO ... implementable` row (and §Gaps 2): the hopper/pipe interaction through `prepare_hopper_transfer`, `hopper_inventory_search` and `hopper_pickup_item` plus the container's `faces`/`inputs`/`outputs`. It needs no new menu, item or energy surface, so it fits the `machines` shape as-is. In-game assertion: a hopper above the furnace pushes raw iron into the input slot and a hopper below pulls the finished ingot out, each read from `/ironfurnaces info` (`input=`, `output=`), with the same hoppers on a plain chest as the control; a `SELFTEST=hopper` leg inverting the pull. Gate first: the three hook ids at the current pin, and that an augment in slots 3-5 is never pulled by automation (`faces` reach 0-2 only).

## 0.2.16 - Auto IO: the jar's per-face automation access, proved with hoppers (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md`. **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the container/capability is that shape's own block-entity half; no re-tier, no client half added.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-hopper-20261217.log`.

- Scoped goal: the then-notes tail `## Next slice` (the auto IO row), quoted verbatim in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0); `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0); `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2704** `Update ironfurnaces 0.2.15` is **OPEN**, not merged; the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces` (PUBLIC, default `main`). **0.2.16 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **315,176 B**, SHA-256 `ead5a77ae3e5be3bbbcc665ffa110f28dce71d3e68ada60528074a70d22dca75` (the 0.2.15 record).
- Per part, measured in the gate log: the three hopper hooks are stamped at the pin (`hook:prepare_hopper_transfer` `e30aa449…`, `hook:hopper_inventory_search` `e30aa449…`, `hook:hopper_pickup_item` `236965df…`); `ModContainer` (`af9ca6ca…`) carries `faces`/`inputs`/`outputs`; `hook:can_place_item` (`af3ca663…`) is stamped but its generated method takes **no Host** -> `blocked(no-host-in-can-place-item)` for the jar's `hasRecipe`/`isItemFuel` admission; no per-item extraction hook exists -> `blocked(no-per-item-extraction-rule)` for the jar's bucket-out-of-fuel rule. The face map itself has no blocked symbol.

### What changed

Upstream: `placeConfig()` (`BlockIronFurnaceTileBase.java:2150-2161`, called on placement at `BlockIronFurnaceBase.java:102` and on upgrade at `ItemUpgrade.java:92`) gives DOWN the output face (mode 2), UP the input+fuel face (mode 1) and the four sides the fuel face (mode 4); `DirectionUtil.getId` is DOWN=0, UP=1, N=2, S=3, W=4, E=5; `IgetSlotsForFace` (`:1926-1955`) maps the modes to `{2}`, `{0,1}`, `{1}` and never lists an augment slot; `IisItemValidForSlot` (`:1988-2017`) refuses OUTPUT and 3/4/5 for insertion.

This port: `support::container()` faces are the jar's map - down `[OUTPUT]`, up `[INPUT, FUEL]`, north/south/west/east `[FUEL]` - with `inputs` `[INPUT, FUEL]` and `outputs` `[OUTPUT]` unchanged. No face, input or output names a slot above 2, so an augment can never be pulled or inserted by automation; the player's own six-slot menu is unaffected. The per-face reconfiguration (the jar's six face modes and the autoInput/autoOutput buttons) is not carried: it needs the face settings GUI.

### Red then green

Red, hosted (run **49942699884**, conclusion failure): `support::tests::the_container_faces_are_the_jars_worldly_container_defaults ... FAILED`, `assertion left == right failed: down: the output face  left: [0, 1, 2]  right: [2]`, `test result: FAILED. 55 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out` + `EXIT:101`. The same run's e2e job passed on the old harness (the baseline is intact). Green, hosted (run **49947465331**): `test result: ok. 56 passed; 0 failed` (`unit.log`), fmt/clippy/package/native-build `EXIT:0`.

### In-game assertion (quoted from the hosted run 49947465331, mirrored `e2e-human.log`)

```
  info(20,64,-10): ironfurnaces iron 20 64 -10 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=none blue=none xp=0.00
  info(20,64,-10): ironfurnaces iron 20 64 -10 burn=0/0 cook=0/160 input=minecraft:raw_iron:1 fuel=none output=none red=none green=none blue=none xp=0.00
  after the hopper's coal: ironfurnaces iron 20 64 -10 burn=1265/1280 cook=16/160 input=minecraft:raw_iron:1 fuel=none output=none red=none green=none blue=none xp=0.00
  before the bottom hopper: ironfurnaces iron 20 64 -10 burn=1077/1280 cook=0/160 input=none fuel=none output=minecraft:iron_ingot:1 red=none green=none blue=none xp=0.70
  after the bottom hopper: ironfurnaces iron 20 64 -10 burn=1042/1280 cook=0/160 input=none fuel=none output=none red=none green=none blue=none xp=0.70; bottom chest: minecraft:iron_ingot:1
  augment furnace after the pull: ironfurnaces iron 16 64 -10 burn=0/0 cook=0/0 input=minecraft:diamond:1 fuel=minecraft:coal:1 output=none red=ironfurnaces:augment_speed:1 green=ironfurnaces:augment_blasting:1 blue=ironfurnaces:augment_factory:1 xp=0.00; chest: minecraft:iron_ingot:1
  control hopper (plain chests): bottom chest 'minecraft:diamond:1', top chest ''
```

What it proves: the hopper above pushed raw iron into slot 0 and coal into slot 1 (the UP face reaches both; the furnace lit on the hopper's coal - `burn=1265/1280`, so the fuel slot is already empty when read); the finished ingot appeared in slot 2 and the hopper below moved it into its chest (the DOWN face reaches the output). An augment in each of slots 3-5 survived the pull, and the same tower between plain chests moved its diamond, so the furnace legs test the furnace's face map and not a dead rig. The first hosted attempt (run 49944845639) failed in this leg on a wrong expectation, not the product: `FAIL: expected 'fuel=minecraft:coal:1' in '... burn=1264/1280 cook=17/160 ... fuel=none ...'` - the coal had been consumed to light the furnace; the assertion now reads the burn. The harness also had to place the pulling hopper after filling slots 3-5 (a first-empty-slot write would otherwise race the pull).

### Fail-capability

The workflow's inverted leg (`SELFTEST=1`) ended `EXIT:1`: `FAIL: expected 'output=none' in 'ironfurnaces netherite 4 64 -8 burn=28/40 cook=0/5 input=none fuel=none output=minecraft:iron_ingot:1 red=none green=none blue=none xp=0.70'`. `tools/e2e.sh` also implements `SELFTEST=hopper` (it inverts the bottom hopper's pull), but the hosted inverted leg is fixed to `SELFTEST=1` by the branch workflow, and this slice does not hand-push workflow edits to the branch, so that leg is recorded as implemented-not-dispatched rather than claimed.

### Ladder (hosted, `gh-slice.sh`; runs 49942699884 red, 49947465331 green)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=github kind=full` (GH core 84%) |
| red unit | 55 passed, 1 failed, `EXIT:101` (run 49942699884) |
| unit | `test result: ok. 56 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package build | `EXIT:0` |
| native-build | `native-7ec3f5b-4630ed82d07c built and selected for its instance.` `EXIT:0` |
| default e2e | `PASS: …` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` |

Visual: screenshots read-open 2 frame(s), sha256 fa1ffde5d44ea66364199bbcc806c9e5d9c8068f90450c0ec5fa00dc3fbc573a c8ed125e65149f1501dcca3c4a2a444dd54188419ee64ecee117ba4df23e8388, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full, GH core 84%); single backend: no other backend tried

The two frames are the run's exported panel captures: each shows the furnace settings panel open with the three augment wells on the left and the button row; the reopened panel lights the mode-4 button yellow while the fresh default panel lights mode 0. That agrees with the parsed pixel lines (`active=ffd25a lit=4` / `lit=0`). Hashes are in `shots-manifest.txt` and `../_shared/evidence/SCREENSHOT-HASHES.txt`; the PNGs were deleted after the verdict.

### Package

`ironfurnaces.hmod` **315,941 B**, SHA-256 `6a941530d01cef2bc3edf476de618f3c828dfd09cc1f430eb3360e68038e71e0`, 531 entries, no packed `Cargo.lock`. Built twice with `rm -f Cargo.lock && cargo horizon-mod build`, `cmp` identical, deployed at the port root. `cargo horizon-mod check`: `ironfurnaces 0.2.16 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `fits --build 7ec3f5b46c…`: `7ec3f5b  made for` `EXIT:0`. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| hopper push into input + fuel (UP face) | tested hosted (`input=minecraft:raw_iron:1`, then `burn=1265/1280`) |
| hopper pull from the output (DOWN face) | tested hosted (`output=minecraft:iron_ingot:1` -> `output=none`, bottom chest `minecraft:iron_ingot:1`) |
| augment slots 3-5 never reached by automation | tested hosted (all three augments survived the pull; no face/input/output lists 3-5) |
| hopper rig control (plain chests) | tested hosted (diamond moved from the top chest to the bottom one) |
| per-item admission (`IisItemValidForSlot`: input needs a recipe, fuel needs a fuel) | `blocked(no-host-in-can-place-item)` - the pin's `can_place_item` event carries no Host, so no recipe or burn-time read |
| bucket extraction from the fuel slot (`IcanExtractItem` mode 4) | `blocked(no-per-item-extraction-rule)` - `outputs` is per slot, not per item |
| per-face settings modes 0-4 and the autoInput/autoOutput toggles | not ported (need the face settings GUI; the port keeps the jar's placement defaults) |
| factory / generator augment modes | not ported (their gate rows stand) |

## Next slice

Family: **the red-slot recipe-type augments (blasting and smoking)** - gap line: the 0.2.15 coverage row "fuel / blasting / smoking / factory / generator effects | gate: implementable, not carried". The jar switches `recipeType` to BLASTING/SMOKING while `ItemAugmentBlasting`/`ItemAugmentSmoking` sits in the red slot (`BlockIronFurnaceTileBase.java:222-235`), so the input matches that recipe family and the cook time follows it. It fits the same `machines` shape (no new menu, item or energy surface) and its assertion is concrete: an iron furnace with the blasting augment smelts raw iron on the pin's blasting recipe (100-tick base -> cook total 80) while a plain furnace reads 160 on the same input, the parsed `cook=` totals and the finished output taken through the existing menu, `SELFTEST=augment-blasting` inverting the total. Gate first: `minecraft:blasting`/`minecraft:smoking` recipes exist at the pin and `LevelRef::recipe_for` resolves them for a furnace's input (the same call the tick already makes for `minecraft:smelting`).

## 0.2.17 - The red augment's cooking recipe family: blasting and smoking (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md` (rewritten for this slice; the file's previous body was the finished 0.2.16 auto-IO brief). **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the tick's recipe lookup is that shape's own block-entity half. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-recipe-types-20261217.log`.

- Scoped goal: the then-notes tail `## Next slice` (the red-slot recipe-type row), quoted verbatim in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2704** `Update ironfurnaces 0.2.16` is **OPEN** (not merged; it carries 0.2.15 and 0.2.16); the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces` (PUBLIC, default `main`). **0.2.17 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **316,001 B**, SHA-256 `ef00a6bb34bf2623b478374cf3682ffeb4067451584e7e073f3297f56e5b13f5` (the 0.2.16 bytes appended to #2704).
- Pin surface: `LevelRef::recipe_for(host, recipe_type, inputs)` (`mod_api_generated_host.rs:1942`) is documented to cover "smelting, **blasting**, **smoking**, campfire_cooking, stonecutting and smithing, including data-pack recipes of those types"; `RecipeInput::Single(ItemStack)`; `RecipeMatch.processing_time`. No `blocked(<symbol>)`.
- **Measured correction to the goal's premise:** every cooking recipe in the 26.3 data is 200 ticks (25 blasting, 9 smoking, 25 smelting files all carry `"cookingtime": 200`; the pin's own `prepare_block_craft_tests.rs:39-46` and `native_recipes.rs:981` agree). So switching the family changes **which recipe matches**, not the cook duration - the brief's "100-tick base -> cook total 80" is a 1.21.1 fact, not a 26.3 one. The assertion is family selection (positive and negative matching), and the totals are read from `/ironfurnaces info`, never asserted as 80.

### What changed

Upstream: `checkRecipeType()` (`BlockIronFurnaceTileBase.java:220-237`), called every server tick at `:844` and `:1029`, reads `AUGMENT_RED` and switches `recipeType` to `RecipeType.BLASTING` for `ItemAugmentBlasting`, `SMOKING` for `ItemAugmentSmoking`, and back to `SMELTING` for anything else; `hasRecipe` (`:177-192`) and `getRecipeNonCached` (`:194-208`) both dispatch on it.

This port:
- `src/runtime.rs`: `Cooking { Smelting, Blasting, Smoking }` with `recipe_id()` and `cooking(red_slot)` - the pure family rule, unit-tested.
- `src/support.rs`: the tick reads the RED slot's item id and `cooking_recipe()` looks the input up in that family through the same `LevelRef::recipe_for` call (one `OnceLock` table of the three `Identifier`s). The matched recipe's `processing_time`, output and experience are the ones used from then on, so the cook total, fuel scaling and stored XP all follow the selected family.

### Red then green

Red, hosted (run **49961195012**, conclusion failure): `unit.log` -> `test result: FAILED. 56 passed; 1 failed; 0 ignored` with `runtime::tests::the_red_augment_selects_the_cooking_recipe_family ... assertion left == right failed: left: Smelting, right: Blasting` + `EXIT:101`; and the same run's `e2e-human.log` failed in game on the new assertion: `FAIL: the blasting-augmented furnace cooked stone, so it still matched smelting: ironfurnaces iron 0 64 -6 burn=1258/1280 cook=23/160 input=minecraft:stone:1 ... red=ironfurnaces:augment_blasting:1 ...` + `EXIT:1`. The red bytes are kept as `unit-red-0.2.17.log` and `e2e-red-0.2.17.log`. (A first red attempt, run 49957147963, went red at `fmt` before `cargo test` - a real red but not the test's; the formatted red was re-pushed.)
Green, hosted (run **49978376872**, conclusion success): `test result: ok. 57 passed; 0 failed` (`unit.log`), fmt/clippy `EXIT:0`, package build `EXIT:0`, native-build `EXIT:0`.

### In-game assertion (quoted from the hosted run 49978376872, mirrored `e2e-0.2.17.log`)

```
  blasting furnace on stone: ironfurnaces iron 0 64 -6 burn=0/0 cook=0/0 input=minecraft:stone:1 fuel=minecraft:coal:1 output=minecraft:smooth_stone:1 red=ironfurnaces:augment_blasting:1 green=none blue=none xp=0.00
  plain furnace on stone: ironfurnaces iron 20 64 -6 burn=1260/1280 cook=21/160 input=minecraft:stone:1 fuel=none output=none red=none green=none blue=none xp=0.00
  smoking furnace on beef: ironfurnaces iron 4 64 -6 burn=1100/1280 cook=0/160 input=none fuel=none output=minecraft:cooked_beef:1 red=ironfurnaces:augment_smoking:1 green=none blue=none xp=0.35
  smoking furnace on raw iron: ironfurnaces iron 4 64 -6 burn=1070/1280 cook=0/160 input=minecraft:raw_iron:1 fuel=minecraft:coal:1 output=minecraft:cooked_beef:1 red=ironfurnaces:augment_smoking:1 green=none blue=none xp=0.35
  blasting matched no stone recipe while plain smelting did; smoking cooked beef and refused raw iron
```

What it proves: with a blasting augment in RED, stone (a smelting-only input) matched nothing - `cook=0/0`, the coal stayed in the fuel slot and the seeded smooth stone stayed in the output - while the plain furnace started the same stone (`cook=21/160`, burning). With a smoking augment in RED, beef cooked on the smoking recipe (`output=minecraft:cooked_beef:1`, `xp=0.35`) and raw iron (no smoking recipe) left `cook=0/160` with its input and coal intact. The 0.2.15 speed leg still reads `cook totals with/without the speed augment: 80 / 160 (want 80 / 160)` - at 26.3 the blasting augment in RED does not change that total, because the blasting recipe is 200 ticks like smelting.

### Fail-capability

`SELFTEST=1` now routes to this slice's inversion (`SELFTEST=augment-blasting` is the named form; the old netherite inversion is `SELFTEST=netherite`). The hosted inverted leg ended `FAIL: SELFTEST augment-blasting: the inverted demand (stone cooks under blasting) is false because the switch works; the leg fails as required (selftest, must fail)` + `EXIT:1`. The inversion is deliberately discriminating: if the switch regressed to smelting, the inverted demand would hold and the leg exits **0**, turning the hosted inverted job red instead of accepting a broken product. The default leg's plain-furnace differential is the other control.

### Ladder (hosted, `gh-slice.sh`; runs 49961195012 red, 49978376872 green)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=github kind=full` (GH core 93%) |
| red unit | 56 passed, 1 failed, `EXIT:101` (run 49961195012) |
| red in game | `FAIL: the blasting-augmented furnace cooked stone, so it still matched smelting` `EXIT:1` (same run) |
| unit | `test result: ok. 57 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package build | `EXIT:0` |
| native-build | `native-7ec3f5b-be9969708ab3 built and selected for its instance.` `EXIT:0` |
| default e2e | `PASS: ...` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` (the augment-blasting inversion) |

Visual: screenshots read-open 2 frame(s), sha256 76fe570ed922aadcab5ffe9d5a7bc45c2b68dd6d86d8d9f09335ded6967b3124 c28333df9299ad155b68785031f7f120752b83f2007bcaed30ded78c488c2b8e, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full, GH core 93%); single backend: no other backend tried

The two frames are the run's exported panel captures: the reopened settings panel lights only mode button 4 (comparator-subtract) warm yellow while the fresh default panel lights only button 0, agreeing with the parsed pixel lines (`active=ffd25a lit=4` / `lit=0`). Hashes and verdicts are in `shots-manifest-49978376872.txt`; the PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **316,873 B**, SHA-256 `c594cbfc732c22b0606ada207533bf18aca0401b2ebf8d6476376a9063ed748e`, 531 entries, no packed `Cargo.lock`. Built twice with `rm -f Cargo.lock && cargo horizon-mod build`, `cmp` identical, deployed at the port root. `cargo horizon-mod check`: `ironfurnaces 0.2.17 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `fits --build 7ec3f5b46c…`: `7ec3f5b  made for` `EXIT:0`. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| red slot blasting: recipe family switched | tested hosted (stone did not cook under blasting while the plain furnace smelted it; coal kept) |
| red slot smoking: recipe family switched | tested hosted (beef cooked, `xp=0.35`; raw iron refused, `cook=0/160`) |
| red slot empty/other: smelting family | tested hosted (every earlier leg still smelts; the speed leg reads 80/160) |
| cook time per family | measured: every 26.3 cooking recipe is 200 ticks, so the family does not change the total; the port scales whatever `processing_time` the matched recipe carries |
| fuel augment (green) | not carried (next slice; gate row stands) |
| factory / generator augment modes | not ported (their gate rows stand) |

## Next slice

Family: **the green-slot fuel augment (`ItemAugmentFuel`)** - gap line: the 0.2.15 coverage row "fuel / blasting / smoking / factory / generator effects | gate: implementable, not carried". The jar's `getCookTime()` multiplies the scaled cook time by 1.25 (ceil, at least one tick) while `ItemAugmentFuel` sits in GREEN (`BlockIronFurnaceTileBase.java:239-254`), and the burn scales with the same value - the jar's fuel-efficiency trade, read exactly before implementing. Same `machines` shape, no new surface. In-game assertion: an iron furnace with the fuel augment reads cook total 200 against a plain 160 on the same raw iron (parsed `cook=` from `/ironfurnaces info`), with speed+fuel at 100, `SELFTEST=fuel-augment` inverting it (routed from `SELFTEST=1`). Gate first: nothing new - the GREEN slot read already exists; re-check `getCookTime()`'s exact rounding and the burn formula against the jar.

## 0.2.18 - The green fuel augment: a quarter slower cook, double burn (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md` (its 0.2.17 body is superseded by the dispatch). **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the tick's cook/burn formula is that shape's own block-entity half. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-fuel-20261217.log`.

- Scoped goal: the dispatch's fuel-augment line, from the then-notes tail `## Next slice`.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2704** `Update ironfurnaces 0.2.17` is **OPEN** (head `submit/ironfurnaces-0.2.15`; it carries 0.2.15/0.2.16/0.2.17); the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces` (PUBLIC, default `main`). **0.2.18 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **316,873 B**, SHA-256 `c594cbfc732c22b0606ada207533bf18aca0401b2ebf8d6476376a9063ed748e` (the 0.2.17 record).
- Jar re-derived (`BlockIronFurnaceTileBase.java`, commit `41fde020`): `getCookTime()` `:239-254` - speed `max(1, speed / 2)`, fuel `max(1, ceil(speed * 1.25))`; burn `:1076-1092` - `(fuel * cook / 200)`, then **x2** for fuel and **/2** for speed, Java int math. Iron on a 200-tick recipe: cook 160 plain / 200 fuel / 80 speed; coal burn 1280 / 3200 / 320.
- **Measured corrections:** the dispatch's "100 with speed" is false for iron - speed reads **80**; 100 is `ceil(80 * 1.25)`, the DIAMOND tier's fuel total, and would need both augments in one GREEN slot, which the jar never does (one item per slot). And the 0.2.15 speed leg's burn total was **640**, twice the jar's **320** (it omitted the `/2`); corrected here as part of the same formula.

### What changed

Upstream: `getCookTime()` reads GREEN and applies its family to the already-scaled speed; the lighting tick computes `furnaceBurnTime` from that value and doubles (fuel) or halves (speed) it after the integer division.

This port:
- `src/runtime.rs`: `Green { None, Speed, Fuel }` with `green(green_slot)` (the pure slot rule); `cook_total` now applies the jar's exact rules - speed `(ticks / 2).max(1)`, fuel `(ticks * 5).div_ceil(4).max(1)` (1.25 = 5/4 exactly, so integer ceil is Java's `Math.ceil`); `augmented_burn` applies the post-division x2 / /2.
- `src/support.rs`: the GREEN slot's item id maps through `runtime::green`; the tick passes the family instead of a speed bool.
- `tools/e2e.sh`: a fuel leg (fresh iron furnaces, fuel through the real menu) asserting cook 200 vs 160 and burn 3200 vs 1280, plus the speed leg's burn-total assertion 320 vs 1280; `SELFTEST=fuel-augment` inverts the fuel total and `SELFTEST=1` now routes to it (the blasting inversion keeps its named form).

### Red then green

Red, hosted (run **49993764172**, conclusion failure): `unit.log` -> `test result: FAILED. 57 passed; 2 failed` with `the_fuel_augment_raises_the_cook_by_a_quarter_and_doubles_the_burn` (`left: 160 right: 200`) and `the_speed_augment_halves_the_cook_time_and_quarters_the_fuel_it_burns` (`left: 640 right: 320`) + `EXIT:101`; that run's e2e stopped earlier on the pre-existing XP take leg (`FAIL: the take awarded 0 points, want 1`) before reaching the new one. A re-dispatch (run **49995619698**) reached it and failed in game as intended: `cook totals with/without the fuel augment: 160 / 160 (want 200 / 160)`, `burn totals ... 1280 / 1280`, `FAIL: the fuel-augmented iron furnace cooks in 160 ticks, want 200`.

Green, hosted (run **50002805922**, conclusion success): `test result: ok. 59 passed; 0 failed` (`unit.log`), fmt/clippy `EXIT:0`, package build `EXIT:0`, native-build `EXIT:0` (`native-7ec3f5b-8e562577a89b`).

### In-game assertion (quoted from the hosted run 50002805922, mirrored `e2e-human.log`)

```
  fuel-augmented: ironfurnaces iron -8 64 -6 burn=3192/3200 cook=9/200 input=minecraft:raw_iron:1 fuel=none output=none red=none green=ironfurnaces:augment_fuel:1 blue=none xp=0.00
  plain:          ironfurnaces iron -4 64 -6 burn=1265/1280 cook=16/160 input=minecraft:raw_iron:1 fuel=none output=none red=none green=none blue=none xp=0.00
  cook totals with/without the fuel augment: 200 / 160 (want 200 / 160)
  burn totals with/without the fuel augment: 3200 / 1280 (want 3200 / 1280)
  the fuel augment raised the cook to 200 (from 160) and the coal's burn to 3200 (from 1280)
```

The fuel augment went into GREEN through the real menu (`green=ironfurnaces:augment_fuel:1`), and the same raw iron reads 200 there against 160 in the plain furnace beside it; the coal's burn total doubles with it. The 0.2.15 speed leg in the same run reads `cook totals with/without the speed augment: 80 / 160` and `burn totals with/without the speed augment: 320 / 1280`.

### Fail-capability

`SELFTEST=1` routes to `SELFTEST=fuel-augment`, which demands the plain 160 from the fuel-augmented furnace. The hosted inverted leg ended
`FAIL: SELFTEST fuel-augment: the inverted demand (160) is false because the fuel rule works; the leg fails as required (selftest, must fail)` + `EXIT:1`.
The inversion is discriminating: if the fuel rule regressed, the demand would hold and the leg would exit 0, turning the hosted inverted job red instead of accepting a broken product. The default leg's plain-furnace 160/1280 is the other control. The red run above is the fail-capable proof of the new leg itself.

### Ladder (hosted, `gh-slice.sh`; runs 49993764172 red, 49995619698 red, 50002805922 green)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=github kind=full` (GH core 96%; the red dispatch 88%) |
| red unit | 57 passed, 2 failed, `EXIT:101` (run 49993764172) |
| red in game | `FAIL: the fuel-augmented iron furnace cooks in 160 ticks, want 200` `EXIT:1` (run 49995619698) |
| unit | `test result: ok. 59 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package build | `EXIT:0` |
| native-build | `native-7ec3f5b-8e562577a89b built and selected for its instance.` `EXIT:0` |
| default e2e | `PASS: ...` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` (the fuel-augment inversion) |

Visual: screenshots read-open 2 frame(s), sha256 bc00c5b03529533147a4a8d6ccb5f2290d01b30a22840f4e8eea3adb93571053 e94fd28df349d4f918f85d6b318a3bdbcd4da3e71bf5a51c7ea1ba4cc1dc18ab, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full, GH core 96%); single backend: no other backend tried

The two frames are the run's exported panel captures: the reopened panel lights only mode button 4 (warm yellow) while the fresh default panel lights only button 0, agreeing with the parsed pixel lines (`lit=4` sample `4:ffd25a` / `lit=0` sample `0:ffd25a`); the three augment wells are drawn in the left column. Hashes are in `shots-manifest.txt` and `../_shared/evidence/SCREENSHOT-HASHES.txt`; the PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **317,974 B**, SHA-256 `33c77cb9714b6b22bf9719f943f751e32093479d3467e5d7070acfd40ad8b345`, no packed `Cargo.lock`. Built twice with `rm -f Cargo.lock && cargo horizon-mod build`, `cmp` identical, deployed at the port root (0.2.18). `cargo horizon-mod check`: `ironfurnaces 0.2.18 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `fits --build 7ec3f5b46c…`: `7ec3f5b  made for` `EXIT:0`. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| green slot fuel: cook x1.25 rounded up | tested hosted (`cook=…/200` against the plain 160; the red run read 160) |
| green slot fuel: burn x2 after the division | tested hosted (`burn=…/3200` against 1280) |
| green slot speed: cook halved, burn halved | tested hosted (`80 / 160`, `320 / 1280`; the burn half corrected from 0.2.15's missing `/2`) |
| green slot other/empty | tested hosted (every earlier leg still smelts at the plain total) |
| factory / generator augment modes | not ported (their gate rows stand) |

## Next slice

Family: **the blue-slot factory augment (`ItemAugmentFactory`)** - gap line: the 0.2.15 coverage row "factory / generator effects | gate: implementable, not carried". The jar's factory mode turns the one-input furnace into six parallel cooking slots with their own totals (`getFactoryCookTime(slot)`, `BlockIronFurnaceTileBase.java:270-290`, `FACTORY_INPUT = 7..12`, `factoryCookTime[6]`) and the blue slot is what enables it. It fits the same `machines` shape (a wider container and its menu are that shape's own), but it is the largest remaining augment: gate first whether the factory's six-slot menu, its `getFactorySpeed` and the jar's `factoryCookTime` bookkeeping can be expressed with the current `ModContainer`/menu Part, and whether the augment swap's `dropContents()` (`:770-776`) has a supported route. In-game assertion: a factory-augmented furnace with six raw iron and one coal finishes six ingots while a plain one finishes one, each `info` slot parsed; `SELFTEST=factory-augment` inverting it. Cheaper alternative: the generator augment (FE buffer + `Registrar::block_energy`) once an energy readout exists in the harness.

## 0.2.19 - The generator augment and the FE buffer (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md` (rewritten for this slice; the dispatch is authoritative over the file's older body, per `AGENTS.md`). **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the energy capability and the block entity's tick are that shape's own block-entity half. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-factory-generator-20261217.log`.

- Scoped goal: the then-notes tail `## Next slice` (the blue-slot factory augment), quoted in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2704** `Update ironfurnaces 0.2.18` is **OPEN** (not merged; it carries 0.2.15-0.2.18, head `submit/ironfurnaces-0.2.15`); the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces` (PUBLIC, default `main`). **0.2.19 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **317,974 B**, SHA-256 `33c77cb9714b6b22bf9719f943f751e32093479d3467e5d7070acfd40ad8b345` (the 0.2.18 record).
- The factory's four gate questions (container/menu, `getFactorySpeed`, `factoryCookTime`, `dropContents`) all measure as fits: `ModContainer.slots` is a `usize`, the menu JSON takes any `slots`/`data_slots`, `LevelRef::recipe_for` resolves a slot's recipe, saved ints hold the per-slot totals (16-bit data slots suffice: totals are <= ~200), and `LevelRef::spawn_item` is the supported drop route. **But** the factory's cook loop consumes FE per slot (`energyRecipe = cookingTime * 20`; `if (getEnergy() >= energy || factoryCookTime[i] > 0)`, `:859-863`) and factory mode is exclusive with the furnace branch (`:835`/`:927`/`:1017`), while this port had no energy buffer and a one-mod game has no FE source but the generator augment. The dispatch's factory assertion is corrected from the artefact: six raw iron + one coal finishes nothing in factory mode (the coal is never used there), and the active factory slot count is 4/5/6 by energy tier - an iron furnace has **two** (start 2, size 4, `:846-847`), not six.
- So this slice carries the dispatch's named cheaper alternative and the factory's prerequisite: the **generator augment** with the energy buffer. No `blocked(<symbol>)` was needed for the factory's four questions; its remaining dependency is the energy surface, landed here.

### What changed

Upstream: `ItemAugmentGenerator` in BLUE selects the generator branch (`isGenerator()` `:2165-2175`): the fuel in `GENERATOR_FUEL` (slot 6) is burned into the energy buffer at `getGeneration()` RF/tick (`:350-388`; GREEN speed doubles it, fuel takes three quarters), the burn is `getGeneratorBurn()` (`:412-436`: the fuel's burn time, speed halving, fuel doubling), generation stops at `getCapacityFromTier()` (`:1180-1186` with Config defaults 80,000 / 200,000 / 1,000,000), and the normal furnace branch does not run.

This port:
- `src/runtime.rs`: `Blue { Furnace, Factory, Generator }` + `blue(blue_slot)` (the pure mode rule), `generation(base_rf, green)`, `generator_burn(fuel_time, green)`, the saved `Generator { burn, energy }` (burn in twentieths of a tick - the jar's `double generatorBurn` made exact in ints, one unit per RF), `generator_tick(..)` (light, burn down, fill, stop at capacity), `generator_fuel_fits(blue, burn_time)`, `Tier::generation()` and `Tier::energy_capacity()` (the jar's Config defaults).
- `src/support.rs`: the container and the menu are **seven** slots (slot 6 is the generator's fuel, `GENERATOR_FUEL`); `Registrar::block_energy` on every tier (`ModEnergyBuffer`: capacity per tier, no insert, everything extractable through all faces - the jar's generator sets maxReceive 0 and maxExtract the maximum); the tick's generator branch writes the saved `GeneratorBurn`, `GeneratorBurnTotal` and the capability's own `energy` int; the slot-6 menu rule takes only a burning item while the generator augment is in BLUE; `consume_fuel` is per slot; `publish_signal` is split so the generator can publish the energy handler's comparator signal (upstream's `:313-343`); `/ironfurnaces info` ends `energy=<n>`.
- `src/screen.rs`: the generator's slot at [56,35] with its drawn well.
- `data/ironfurnaces/horizon/menu/furnace_settings.json`: seven slots, six data slots.
- `tools/e2e.sh`: a generator leg (augment through the real menu into BLUE, coal into slot 306, two parsed `energy=` reads rising while a plain furnace stays 0); `SELFTEST=generator-augment` inverts it and `SELFTEST=1` now routes there (the fuel inversion keeps its named form).

### Red then green

Red, hosted (run **50024165293**, conclusion failure): `unit.log` -> `test result: FAILED. 66 passed; 3 failed` - `one_coal_runs_the_generator_for_its_burn_and_makes_its_total_rf` (`left: (0, 0) right: (32000, 800)`), `the_generator_fuel_slot_takes_a_burning_item_only_in_generator_mode`, `the_generator_stops_at_its_capacity_and_keeps_its_fuel` + `EXIT:101`; the same run's e2e failed in game on the new assertion after every earlier leg passed: `FAIL: the generator-augmented furnace made no energy: ironfurnaces iron 16 64 -6 ... blue=ironfurnaces:augment_generator:1 ... energy=0` + `EXIT:1`. The red bytes are kept as `unit-red-0.2.19.log` and `e2e-red-0.2.19.log`.

Green, hosted (run **50034224127**, conclusion success): `test result: ok. 69 passed; 0 failed`, fmt/clippy `EXIT:0`, package build `EXIT:0`, native-build `EXIT:0`.

### In-game assertion (quoted from the hosted run 50034224127, mirrored `e2e-launcher-0.2.19.log`)

```
  generator: ironfurnaces iron 16 64 -6 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=none blue=ironfurnaces:augment_generator:1 xp=0.00 energy=1000
  generator after 20 more ticks: energy=2560
  plain:     ironfurnaces iron 24 64 -6 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=none blue=none xp=0.00 energy=0
  energy with/without the generator augment: 1000 -> 2560 (plain 0, want rising and 0)
  the generator augment filled the FE buffer (1000 -> 2560) while a plain furnace stayed at 0
```

The generator augment went into BLUE through the real menu, the coal into slot 6 (menu slot 306), and the buffer rises by a multiple of the iron tier's 40 RF/tick; the plain furnace on the same reads stays 0. The 0.2.15-0.2.18 legs in the same run are untouched (speed 80/160, fuel 200/160, blasting family, hopper faces).

### Fail-capability

`SELFTEST=1` routes to `SELFTEST=generator-augment`, which demands no energy from the generator furnace. The hosted inverted leg ended
`FAIL: SELFTEST generator-augment: the inverted demand (no energy) is false because the generator works; the leg fails as required (selftest, must fail)` + `EXIT:1`.
The inversion is discriminating: if the generator rule regressed the demand would hold and the leg would exit 0, turning the hosted inverted job red instead of accepting a broken product. The red run above is the fail-capable proof of the new leg itself.

### Ladder (hosted, `gh-slice.sh`; runs 50024165293 red, 50034224127 green)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=github kind=full` (GH core 93% red, 96% green) |
| red unit | 66 passed, 3 failed, `EXIT:101` (run 50024165293) |
| red in game | `FAIL: the generator-augmented furnace made no energy` `EXIT:1` (run 50024165293) |
| unit | `test result: ok. 69 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package build | `EXIT:0` |
| native-build | `EXIT:0` |
| default e2e | `PASS: ...` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` (the generator-augment inversion) |
| local check / fits | `ironfurnaces 0.2.19 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `7ec3f5b  made for` `EXIT:0` |

Visual: screenshots read-open 2 frame(s), sha256 603b66b5441e58c800c4be19b76a8d84bec36e38806bdb290a03c98ec02f3799 82050179dac7d8fb3d000c2454dfcdd50245fc4efd9f86c6c645c43bb7d3e8f5, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full, GH core 96%); single backend: no other backend tried

The two frames are the run's exported panel captures: the reopened panel lights only mode button 4 (warm yellow) while the fresh default panel lights only button 0, agreeing with the parsed pixel lines (`lit=4` sample `4:ffd25a` / `lit=0` sample `0:ffd25a`); the augment wells and the generator's well are drawn in the left column. Hashes are in `shots-manifest.txt` and `../_shared/evidence/SCREENSHOT-HASHES.txt`; the PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **323,601 B**, SHA-256 `1113bed76511bbbd47effb83f2fde05eeff9294e1f84ca304a9bc84be7c0556b`, 531 entries, no packed `Cargo.lock`. Built twice with `rm -f Cargo.lock && cargo horizon-mod build`, `cmp` identical, deployed at the port root (0.2.19). The hosted run built the same code from the branch bytes; the final local rebuild carries only documentation edits made afterwards (the manifest description, README and one source comment - no behaviour; the 0.2.18 precedent, stated rather than hidden). `cargo horizon-mod check`: `ironfurnaces 0.2.19 (native-mod, format native-1/7ec3f5b46c…/e59da909…)` `EXIT:0`; `fits --build 7ec3f5b46c…`: `7ec3f5b  made for` `EXIT:0`. Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| blue slot generator: fuel in slot 6 becomes FE | tested hosted (`energy=1000` -> `2560` on the iron tier's 40 RF/tick) |
| blue slot generator: stops at capacity | unit-tested (`the_generator_stops_at_its_capacity_and_keeps_its_fuel`); not reached in game (80,000 FE at 40/tick) |
| green speed / fuel on generation and burn | unit-tested (`generation`, `generator_burn` tables); in game the green legs above prove the same slots' furnace effects |
| generator fuel slot admission (generator in BLUE + burning item) | unit-tested (`generator_fuel_fits`); the hosted leg placed coal through that slot |
| red augment on the generator (smoking nutrition / blasting GeneratorRecipe) | not carried: the food component and the mod's own `GeneratorRecipe` type are not ported; the no-red burn branch is |
| energy capability to neighbours | declared (`block_energy`, extract-only); transfer not asserted - a one-mod game has no energy sink |
| blue augment swap dropping the contents (`dropContents`, `:770-776`) | deviation: not carried - every slot stays reachable through this port's always-open seven-slot menu, so dropping would only lose items |
| factory mode | gate: fits container/menu/bookkeeping, but needs this slice's FE; next slice with the corrected premise (FE per slot, 4/5/6 slots by tier) |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |

## Next slice

Family: **the blue-slot factory augment (`ItemAugmentFactory`)** - gap line: the 0.2.15 coverage row "factory / generator effects | gate: implementable, not carried" (the factory half). It is now unblocked: this slice landed the FE buffer and generator it needs, so a factory furnace can be charged from a generator furnace beside it (the energy capability). The jar's factory mode runs 4/5/6 parallel slots by energy tier (`:846-847`), each on its own recipe and total (`getFactoryCookTime`, `getFactorySpeed`, `FACTORY_INPUT = 7..12`), consuming `cookingTime * 20` FE per slot (`:859-863`), with `factoryCookTime[6]`/`factoryTotalCookTime[6]` in data slots and the `split`/`fillEmptySlots` redistribution. In-game assertion: a factory-augmented netherite furnace (tier 2, six slots) with six raw iron, charged from a generator furnace beside it, finishes six ingots while a plain furnace finishes one, each `info` slot parsed; `SELFTEST=factory-augment` inverting it. Gate first: the `menu_slot_rules` event can read the factory input slots (it can), the data-slot count (18) is accepted by the engine, and the energy reaches the factory furnace from the generator through `move_energy`.

## 0.2.20 - The blue-slot factory augment: parallel FE-driven slots (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md`. **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the container, the energy capability and the tick are that shape's own block-entity half. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-factory-20261217b.log`.

- Scoped goal: the 0.2.19 notes tail's `## Next slice` (the blue-slot factory), quoted in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action): PR **#2704** `Update ironfurnaces 0.2.19` is **OPEN** (not merged; head `submit/ironfurnaces-0.2.15`, it carries 0.2.15-0.2.19); the `main` entry's head version is **0.2.14**, owners `["AdLf0208"]`, source `AdLf0208/iron_furnaces` (PUBLIC, default `main`). **0.2.20 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **323,601 B**, SHA-256 `1113bed76511bbbd47effb83f2fde05eeff9294e1f84ca304a9bc84be7c0556b` (the 0.2.19 record).
- Jar re-derived at the gate (`upstream/ironfurnaces-neoforge`, `41fde020`): `FACTORY_INPUT = {7..12}` and `FACTORY_INPUT[j] + 6` outputs (`:84`, `:1722`); `factoryCookTime[6]`/`factoryTotalCookTime[6]` (`:91-92`); `getFactoryCookTime`/`getFactorySpeed` (`:273-305`, the GREEN rule included); the factory tick `:835-925` with `energyRecipe = cookingTime * 20` doubled for speed and halved for fuel (`:859-862`), the `energy >= cost || cook > 0` start rule and the per-tick drain `energy / total` (`:863-866`), the completion correction (`:870-884`); `canFactorySmelt`/`smeltFactoryItem` (`:1721-1755`); `IisItemValidForSlot` (`:2025-2050`); `dropContents` (`:341-348`); `Config` tiers (iron 0, gold/silver 1, netherite 2) and capacities 80k/200k/1M.
- **Measured corrections** to the dispatch's premise: the factory runs **2/4/6** slots by energy tier, not 4/5/6 (`start`/`size` are indexes into the six-slot `FACTORY_INPUT`: tier 0 iterates 2..4); the FE is per item, drained as `(cookingTime*20)/total` per tick; a started slot keeps cooking at 0 FE (the jar clamps energy at 0, `FEnergyStorage.setEnergy`).
- Pin surface measured: the menu JSON's `data_slots` is a plain `usize` (registered by `m.data_slots.into()`, pin `modding/mods/mod.rs:1441`) and the block entity's synced data is capped at **256** (`native_live_holder_tests.rs:202-208`), so 18 data slots is accepted; `fn:move_energy` is stamped and exported (`mod_api::move_energy`, `ENERGY` beside it), with `level_tick_post` stamped and this campaign's own `actuallyadditions` precedent for a cross-block move at that moment (a block entity is out of the world during its own tick); `Registrar::block_energy` is already declared here. No `blocked(<symbol>)`.

### What changed

Upstream: `ItemAugmentFactory` in BLUE selects the factory branch (`isFactory()`, `:2169-2171`), which is exclusive with the furnace and generator branches (`:835`/`:927`/`:1017`). Each active slot (2/4/6 by tier, `:845-846`) looks up its own recipe in the RED family (`:194-208`), keeps its own total (`getFactoryCookTime`, `:273-288`), and while the buffer holds the item's cost (or the slot already started) advances one tick, draining `(cookingTime*20)/total` FE (`:859-866`); at the total it smelts into the slot six on and corrects the buffered FE (`:870-884`).

This port:
- `src/runtime.rs`: `FACTORY_INPUT`/`FACTORY_OUTPUT`/`CONTAINER_SLOTS`, `Tier::energy_tier` (the `Config` tier the capacity already encoded), `factory_range` (the jar's `start..size`), `factory_energy`, `factory_cook_time`, `FactorySlot` and `factory_tick` (the jar's start rule, per-tick drain, completion correction and 0-FE continuation).
- `src/support.rs`: the container is **nineteen** slots and the menu **eighteen** data slots (6 + the factory's 6 cook counters and 6 totals); `block_energy` now declares both directions (the factory takes FE in, `:838-843`, the generator gives it out, `:929-934`; one static declaration cannot switch with the mode - recorded deviation); the tick's factory branch; the per-slot saved `FactoryCookTime<i>`/`FactoryTotalCookTime<i>`/`FactoryUsedRF<i>`; the `level_tick_post` energy pull from the furnace's neighbours through `move_energy`; the factory menu-slot rules (outputs refuse, inputs are the tier's active slots with a cooking item); the readout's `factory_in=`/`factory_out=`/`factory_progress=`.
- `src/screen.rs`: the panel is 176x216 (the vanilla 166 plus the factory grid), the inventory moves to y=140, and the twelve factory wells with the input progress bars are drawn from the new data slots.
- `data/ironfurnaces/horizon/menu/furnace_settings.json`: `{"slots": 19, "data_slots": 18, "results": [2]}`.
- `tools/e2e.sh`: a factory leg (netherite factory furnace charged from a generator furnace beside it, six raw iron one per input through the menu, six ingots each parsed while a plain netherite furnace finishes one), `SELFTEST=factory-augment` inverting it and `SELFTEST=1` routed there; the 0.2.15 augment leg now takes the factory augment back out after proving the blue slot took it (a factory in BLUE switches the branch that leg tests).

### Red then green

Red 1 (run **50044055967**, conclusion failure): the ladder job failed at `cargo fmt --check` on the new runtime lines (a real red but not the test's, the 0.2.17 precedent); the e2e job passed on the old harness (`PASS` + `EXIT:0`, the baseline intact). Re-pushed formatted (branch commit `e3563ed`).

Red 2 (run **50048081382**, conclusion failure): unit `test result: FAILED. 70 passed; 9 failed`, every failure `not yet implemented: 0.2.20: ...` from the `todo!()` stubs (`unit.log`); the e2e job green again on the unchanged product.

Then the implementation runs, all hosted (the ladder green from the first of these, 79 tests):
- run **50057501195** (`ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404`, active 30 >= limit 20): ladder green (79 passed, fmt/clippy EXIT:0) and the package step green (rebuilt and `cmp` identical, `CHECK_EXIT=0`, `FITS_EXIT=0`, 330,647 B `d8dedde0…`); **e2e failed early** at `FAIL: the iron furnace did not start cooking`: the readout field `factory_cook=` ended in `cook=`, so the harness's greedy `.*cook=` parses and `cook=0/` case patterns matched the factory's `0/0` first. Renamed to `factory_progress=`.
- run **50060742908** (backend github): ladder green; **e2e failed** at `FAIL: the factory furnace's energy did not rise: 32000 -> 32000` - one coal is exactly 32,000 burn units, which a netherite generator (1,000 RF/tick) spends in 32 ticks, so it was exhausted before the first read. The leg now gives eight coal.
- run **50066919417** (backend groundbox): ladder green; **e2e failed** at `FAIL: the six factory inputs did not take one raw iron each` - `ctl click-slot SLOT true` is a plain left click (`click-slot SLOT [right] [shift]` flags are words); the first click put the whole stack in one slot. The leg now sends `click-slot SLOT right`, and the intermediate input count is printed rather than asserted (a netherite factory cooks in five ticks, so a slot can already be empty again by the read).

Green, hosted: run **50069699562** (success, `ROUTE_DECISION backend=buildpulse kind=full runner_label=bp-ubuntu-latest-x64-2x`) was green on the ladder and e2e, but `verify-sdk-package.py` refused its package (`FAIL package matches the tree differs: README.md`): `gh-slice.sh prepare` never copies README.md to the branch, so the package embedded the author repo's 0.2.7-era README. The port's README was pushed to the branch (commit `adec3b2`) and the pipeline re-dispatched. **Final green (run 50075570351, conclusion success, `ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-4vcpu-ubuntu-2404`):** unit `test result: ok. 79 passed; 0 failed` `EXIT:0`, fmt `EXIT:0`, clippy `EXIT:0`, package step `EXIT:0` (rebuilt and `cmp` identical, `CHECK_EXIT=0`, `FITS_EXIT=0`), native-build `EXIT:0`, default e2e `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1`.

### In-game assertion (quoted from the final hosted run 50075570351, mirrored `e2e-human.log`)

```
  factory charged from the generator beside it: energy 34000 -> 72000
  factory inputs after the fill: 0/6 raw iron; energy=109000
  factory after 30 ticks: ironfurnaces netherite 0 64 -4 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=none blue=ironfurnaces:augment_factory:1 xp=4.20 energy=151000 factory_in=none,none,none,none,none,none factory_out=minecraft:iron_ingot:1,minecraft:iron_ingot:1,minecraft:iron_ingot:1,minecraft:iron_ingot:1,minecraft:iron_ingot:1,minecraft:iron_ingot:1 factory_progress=0/5,0/5,0/5,0/5,0/5,0/5
  plain furnace beside it: ironfurnaces netherite 8 64 -4 burn=2/40 cook=0/5 input=none fuel=none output=minecraft:iron_ingot:1 red=none green=none blue=none xp=0.70 energy=0 factory_in=none,none,none,none,none,none factory_out=none,none,none,none,none,none factory_progress=0/0,0/0,0/0,0/0,0/0,0/0
  factory ingots: 6/6, inputs left: 6/6 empty
  six parallel factory slots each finished their own ingot while the plain furnace finished one
```

What it proves: the factory augment in BLUE made the furnace pull FE from the generator furnace beside it (34,000 -> 72,000, the energy capability moved at `level_tick_post`), and six raw iron placed one per factory input through the real menu each finished their own ingot in their own output slot (6/6, inputs 6/6 empty, `xp=4.20` = six 0.7 smelts), while the plain netherite furnace beside it finished exactly one. (The printed "factory inputs after the fill: 0/6" is the netherite five-tick cook already consuming them; the final six-ingot row is the assertion.)

### Fail-capability

`SELFTEST=1` routes to `SELFTEST=factory-augment`, which demands that the factory made no six ingots. The hosted inverted leg ended
`FAIL: SELFTEST factory-augment: the inverted demand (not six ingots) is false because the factory works; the leg fails as required (selftest, must fail)` + `EXIT:1` (`e2e-selftest-1.log`).
The inversion is discriminating: if the factory rule regressed the demand would hold and the leg would exit 0, turning the hosted inverted job red instead of accepting a broken product. The default leg's plain-furnace one-ingot differential is the other control, and the five red runs above are the fail-capable history of the new leg itself.

### Ladder (hosted, `gh-slice.sh`)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-4vcpu-ubuntu-2404` (final run; the first green was buildpulse `bp-ubuntu-latest-x64-2x`) |
| red 1 (fmt) | run 50044055967: ladder failure at `fmt --check`; e2e job success |
| red 2 (tests) | run 50048081382: `FAILED. 70 passed; 9 failed` (`todo!()` stubs), `EXIT:101`; e2e job success |
| e2e red 1 | run 50057501195: `FAIL: the iron furnace did not start cooking` `EXIT:1`; ladder success 79 passed |
| e2e red 2 | run 50060742908: `FAIL: the factory furnace's energy did not rise: 32000 -> 32000` `EXIT:1` |
| e2e red 3 | run 50066919417: `FAIL: the six factory inputs did not take one raw iron each` `EXIT:1` |
| unit | `test result: ok. 79 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package | rebuilt and `cmp` identical, `CHECK_EXIT=0`, `FITS_EXIT=0` (`package-manifest.txt`) |
| native-build | `EXIT:0` |
| default e2e | `PASS: …` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` (the factory-augment inversion) |

Visual: screenshots read-open 2 frame(s), sha256 4da35d6ef90240b0d958f88c7c34935f14b2b4aad689e092fc8c7b6c6e487668 a1eab5dd75e828d441a27f33cd540b915f60d11249b512417c89ee12938f7a22, verdict recorded, PNGs deleted
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-4vcpu-ubuntu-2404); single backend: no other backend tried

The two frames are the run's exported panel captures: the reopened panel lights only mode button 4 (comparator-subtract) warm yellow while the fresh default panel lights only button 0, agreeing with the parsed pixel lines (`lit=4` sample `4:ffd25a` / `lit=0` sample `0:ffd25a`); the augment wells, the generator well and the factory grid are drawn. Hashes and verdicts are in `shots-manifest.txt`; the PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **331,213 B**, SHA-256 `680ab750cd7038b45d6c817ec4342f529639ad426d6b32ad53b996dce27ece88`, 531 entries, no packed `Cargo.lock`; built by the hosted workflow (its package step rebuilt it and `cmp` found no difference; `CHECK_EXIT=0`, `FITS_EXIT=0`) and deployed to the port root by `gh-slice.sh mirror` (`package-deployed.txt`). Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| factory: the tier's active slots cook in parallel (2/4/6) | tested hosted on tier 2 (six slots, six ingots); the 2/4 range is unit-tested (`the_factory_runs_two_four_or_six_slots_by_tier`) |
| factory: `cookingTime * 20` FE per item, green modifiers | unit-tested (`a_factory_item_costs_its_cooking_time_times_twenty_fe`, `one_factory_item_drains_exactly_its_cost`); in game the buffer charged and the six items ran |
| factory: starts only at the whole cost, finishes once started at 0 FE | unit-tested (`a_factory_slot_cooks_only_with_energy_or_once_started`, `a_started_factory_slot_finishes_at_zero_energy`) |
| factory: charged from a generator furnace beside it (energy capability) | tested hosted (`energy 34000 -> 72000`) |
| factory: 19-slot menu, 18 data slots | tested hosted (the menu leg counts 19; the panel and readout read the data slots) |
| factory: per-slot progress and totals | tested hosted (`factory_progress=0/5` per slot after each finished; `factory_slots_cook_independently` unit) |
| factory outputs taken by the player only (`autoFactoryIO` not carried) | not carried: needs the settings GUI; the menu is the way out |
| factory-mode comparator slot set (7..18) | not carried: the furnace-slot formula is kept in every mode |
| blue augment swap dropping the contents (`dropContents`) | deviation: not carried (every slot stays reachable in the always-open menu) |
| the per-mode face map (generator sides reach slot 6; factory modes reach 7..18) | not carried: one static face map, the furnace-mode defaults |
| the auto-split toggle (`split`/`fillEmptySlots`) | not carried (default off upstream, `FurnaceSettings.autoSplit = 0`) |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |

`## Upstream defects fixed`: none found in this slice; the jar's factory rules are internally consistent. The dispatch's premise (4/5/6 slots) was the error, corrected from the artefact (2/4/6).

### Build artefact cleanup

No local build ran this slice (hosted only), so no local export cache or version dir was created:
`ports/ironfurnaces/target/` does not exist and `~/.cache/horizon-e2e/7ec3f5b/ironfurnaces` was
never made. The screenshot PNGs mirrored from the runs (50069699562: reopened-panel.png 354,517 B;
50075570351: reopened-panel.png 317,548 B; both default-panel frames) were read-open, hashed and
deleted after the verdict; their hashes are in each run's `shots-manifest.txt`. The delivered
`ironfurnaces.hmod` and the evidence logs are kept.

## Next slice

Family: **the generator's red-slot branches** - gap line: the 0.2.19 coverage row "red augment on the generator (smoking nutrition / blasting GeneratorRecipe) | not carried". The jar burns food for `getSmokingBurn` under `ItemAugmentSmoking` and matches its own `GeneratorRecipe` under `ItemAugmentBlasting` (`BlockIronFurnaceTileBase.java:382-436`, `:2002-2016`), the two branches this port skips. It fits the `machines` shape: the gate table already measured `register_recipe_type` and `recipe_for` as implementable. In-game assertion: a generator-augmented furnace with the smoking augment in RED and beef in slot 6 reads a higher `energy=` per tick than the same beef with no red augment (its nutrition burn), parsed from `/ironfurnaces info`, with `SELFTEST=generator-red` inverting it; gate first the food component read and the mod recipe type's registration at the pin. Cheaper alternative: the factory-mode comparator slot set (7..18 tier-gated, `BlockIronFurnaceBase.java:305-343`), a parsed redstone-wire assertion with no new API.

## 0.2.21 - The generator's red-slot branches: food nutrition under smoking (2026-12-17)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Brief: `var/migration/brief-slice-ironfurnaces-topup.md`. **Update** route (dispatch-gate: OURS on main, publish an Update, never an Add). Pin unchanged: `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, launcher 0.2.110. Class `content`, tier `machines` (ledger authority): the generator's burn source is that shape's own block-entity half. Report: `var/migration/slice-ironfurnaces-topup.md`.

### Gate first

Log: `../_shared/evidence/ironfurnaces/gate-generator-red-20261217.log`.

- Scoped goal: the 0.2.20 notes tail `## Next slice` (the generator's red-slot branches), quoted in the log.
- `licence-gate.py ironfurnaces` -> `Apache-2.0  status=ported-partial -> dispatchable` (exit 0);
  `dispatch-gate.py ironfurnaces` -> `OURS on main (status=ported-partial): publish an Update, never an Add` (exit 0);
  `precheck-mod.py` exit 3 (`already ported-partial: continue, do not scaffold`).
- Merge state (checked before any PR action; this job takes none): PR **#2704** `Update ironfurnaces 0.2.20` is **OPEN** (`state=OPEN`, `mergedAt=null`, head `submit/ironfurnaces-0.2.15`; it carries 0.2.15-0.2.20); the `main` entry's head version is **0.2.14**. **0.2.21 is unused.**
- Delivered package re-measured before the slice: `ironfurnaces.hmod` **331,213 B**, SHA-256 `680ab750cd7038b45d6c817ec4342f529639ad426d6b32ad53b996dce27ece88` (the 0.2.20 record).
- Jar re-derived (`upstream/ironfurnaces-neoforge`, `41fde020`): `getSmokingBurn`/`getSmokingBurnTime` (`:382-410`, food nutrition x 800), `getGeneratorBurn` (`:412-431`, the RED branch then the GREEN rule), `isItemGeneratorFuel` (`:432-445`), and `IisItemValidForSlot`'s generator branch (`:2002-2016`, which asks the selected branch).
- Pin surface: `method:prelude::ItemsHost::item_default_component` (`fn item_default_component(&self, _: ItemKey, _: &str) -> Option<Tag>`), `method:RecipeSerializersRegistrar::register_recipe_type`, `handle:Registrar::register_raw_recipe_serializer`, `method:prelude::RecipesHost::recipes_of_type`, `method:prelude::RecipesHost::recipe_ingredient` - all stamped.
- **Scope (honest subset):** the smoking half is carried: the RED slot selects the burn source and a food burns `nutrition * 800` units. The blasting half (`GeneratorRecipe`) is **not carried** in this slice: the port has no `ironfurnaces:generator` recipe type, no serializer and none of the jar's 8 `generator_blasting/*.json` files, so a blasting augment makes no burn here (`runtime::generator_raw_burn` returns 0 for it, the jar's branch with no recipe). The gate measured the type's registration as expressible at the pin; carrying it with its data and ingredient matching is a follow-up slice. No `blocked(<symbol>)`.

### What changed

Upstream: `getGeneratorBurn()` reads `AUGMENT_RED`: `getSmokingBurn(GENERATOR_FUEL)` for `ItemAugmentSmoking` (the item's `DataComponents.FOOD.nutrition * 800`, cached per item in `SMOKING_BURNS`), the matched `GeneratorRecipe`'s energy / 20 for `ItemAugmentBlasting`, else the fuel's `getBurnTime`. The GREEN rule divides or doubles afterwards; `isItemGeneratorFuel` and the slot rule repeat the same branch.

This port:
- `src/runtime.rs`: `smoking_burn(nutrition)` (`nutrition.max(0) * 800`) and `generator_raw_burn(cooking, fuel_time, nutrition)` - the RED family (the existing `Cooking` rule) picks the source: smoking -> the nutrition burn, blasting -> 0 (its recipe type is not carried), else the fuel's burn time. `generator_tick`'s second parameter is renamed `raw_burn` (it was `fuel_time`) since it is now any branch's units before the GREEN rule, and `GeneratorStep` gains `started` (the burn units the consumed fuel began with) so the flame's denominator is the whole burn, not what the first tick left.
- `src/support.rs`: `food_nutrition(host, item)` reads the item's default `minecraft:food` component through `Host::item_default_component` and takes its `nutrition` (Int/Long/Double); `run_generator` reads the RED slot and computes the raw burn from it (the jar's `getGeneratorBurn`), and the generator fuel-slot rule admits exactly what that branch can burn (`IisItemValidForSlot`). The `GeneratorBurnTotal` key is saved from `step.started`.
- `src/readout` (`/ironfurnaces info`): in generator mode `burn=` is the generator's own saved remaining/total in ticks (`GeneratorBurn`/`GeneratorBurnTotal` / 20), which is the harness's read of the smoking total.

### Red then green

- **Red 1 (fmt), hosted run 50087927140** (`ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404`): `unit.log` -> `test result: FAILED. 79 passed; 3 failed` - `the_smoking_augment_burns_food_by_its_nutrition`, `the_generator_burns_food_by_nutrition_under_smoking_and_fuel_otherwise`, `smoked_beef_runs_the_generator_longer_than_plain_beef`, each `not yet implemented: 0.2.21: ...` + `EXIT:101`. (That run's e2e job failed early on the pre-existing XP take leg, `FAIL: the take awarded 0 points, want 1`, the 0.2.18 red-run flake; not this slice's leg.)
- **Red 2 (fmt), hosted run 50090799603**: the ladder failed at `cargo fmt --check` on the new support lines, and the e2e failed on the first version of the new leg: `FAIL: the smoking-augmented generator refused beef: slot 306 reads {"ok":true,"ticks":5640}` - the leg had captured a `ctl wait` reply instead of the slot. Fixed: the leg asserts the burn total and the energy, never the (already-consumed) slot, and every `ctl wait` is redirected.
- **Red 3 (the total), hosted run 50095428470**: ladder green (fmt/tests/clippy), e2e `FAIL: the smoking burn total is 2398 ticks, want 2400 (beef nutrition 3 * 800 / 20)` - the total was saved after the first tick had drained 2 ticks. Fixed at the source with `GeneratorStep::started`.
- **Green, hosted run 50097850811** (`ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404`): unit `test result: ok. 82 passed; 0 failed` `EXIT:0`, fmt/clippy `EXIT:0`, package step `EXIT:0` (rebuilt and `cmp` identical, `CHECK_EXIT=0`, `FITS_EXIT=0`), native-build `EXIT:0`, default e2e `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1`.

### In-game assertion (quoted from the hosted run 50097850811, mirrored `e2e-human.log`)

```
  generator+smoking on beef: ironfurnaces iron 4 64 -2 burn=2240/2400 cook=0/0 input=none fuel=none output=none red=ironfurnaces:augment_smoking:1 green=none blue=ironfurnaces:augment_generator:1 xp=0.00 energy=3200
  generator only on beef:    ironfurnaces iron 12 64 -2 burn=0/0 cook=0/0 input=none fuel=none output=none red=none green=none blue=ironfurnaces:augment_generator:1 xp=0.00 energy=0
  burn total with smoking: 2400 (want 2400 = beef nutrition 3 * 800); energy 0 -> 3200, no-red 0 -> 0
  the smoking augment burned beef by its nutrition (2400 total) while the same beef was refused without it
```

What it proves: the smoking augment in RED made the generator burn beef for **2400** units - raw beef's nutrition 3 x 800 - and fill the buffer (0 -> 3200 FE at the iron tier's 40 RF/tick), while the same beef in a generator furnace **without** a red augment was refused (burn 0/0, energy 0): the jar's two admission sets are disjoint and the RED slot selects them. **Measured correction to the dispatch's wording:** the RF per tick is the tier's either way; the red branch decides whether the item burns at all and how many burn units it carries, which is what the total reads.

### Fail-capability

`SELFTEST=1` now routes to `SELFTEST=generator-red` (the factory inversion keeps its named form). The hosted inverted leg ended
`FAIL: SELFTEST generator-red: the inverted demand (no food burn) is false because the smoking branch works; the leg fails as required (selftest, must fail)` + `EXIT:1` (`e2e-selftest-1.log`).
The inversion is discriminating: if the smoking branch regressed to no burn, the demand would hold and the leg would exit 0, turning the hosted inverted job red instead of accepting a broken product. The default leg's no-red furnace (energy 0) is the other control, and the red runs above are the fail-capable history of the new leg itself.

### Ladder (hosted, `gh-slice.sh`)

| Step | Result |
|---|---|
| route | `ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404` (green run; the red runs were github after the managed runners filled) |
| red unit | run 50087927140: `FAILED. 79 passed; 3 failed`, `EXIT:101` |
| red fmt | run 50090799603: `fmt --check` `EXIT:1`; run 50095428470: ladder green |
| red in game | run 50090799603: `FAIL: the smoking-augmented generator refused beef: slot 306 reads {"ok":true,"ticks":5640}` `EXIT:1`; run 50095428470: `FAIL: the smoking burn total is 2398 ticks, want 2400` `EXIT:1` |
| unit | `test result: ok. 82 passed; 0 failed` `EXIT:0` |
| fmt / clippy | `EXIT:0` / `EXIT:0` |
| package | rebuilt and `cmp` identical, `CHECK_EXIT=0`, `FITS_EXIT=0` (`package-manifest.txt`) |
| native-build | `EXIT:0` |
| default e2e | `PASS: ...` + `EXIT:0` |
| inverted SELFTEST=1 | `EXIT:1` (the generator-red inversion) |

Visual: screenshots read-open 2 frame(s), sha256 0ce16a0ff0cb4bf353f10bbcd12b7fd596e526f21d29ac3c77041fc94c5b88cb a9c81c10501fdb9dfb856835f0402b174beb66a79a0ae4a30bf59c7f54658f09, verdict recorded, PNGs deleted
CI: backend=sengi (ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404); single backend: no other backend tried

The two frames are the run's exported panel captures: the reopened panel lights only mode button 4 (comparator-subtract) warm yellow while the fresh default panel lights only button 0, agreeing with the parsed pixel lines (`lit=4` sample `4:ffd25a` / `lit=0` sample `0:ffd25a`); the three augment wells, the generator well and the factory grid are drawn. The PNGs were deleted locally after the verdict.

### Package

`ironfurnaces.hmod` **332,988 B**, SHA-256 `a93bdc4744ffb8ea6a9ef18ad4ec0a72971d3643a042457b79113b0edb6f24ab`, no packed `Cargo.lock`; built by the hosted workflow (its package step rebuilt it and `cmp` found no difference; `CHECK_EXIT=0`, `FITS_EXIT=0`) and deployed to the port root by `gh-slice.sh mirror` (`package-deployed.txt`). Not published by this job (the orchestrator publishes).

### Coverage (updated)

| Family (jar) | Result |
|---|---|
| red slot smoking on the generator: food burns nutrition x 800 | tested hosted (`burn total 2400` for beef, energy rose; the no-red furnace refused it) |
| red slot empty/other: the fuel's burn time | tested hosted (every earlier generator leg still burns coal) |
| red slot blasting on the generator: the mod's `GeneratorRecipe` | not carried (no recipe type, serializer or `generator_blasting` data in this port; the branch makes no burn - the gate measured registration as expressible, a follow-up slice) |
| green speed/fuel on the smoking burn | unit-tested (`generator_burn` table; the same rule as every branch) |
| factory / generator augment modes | tested in 0.2.19/0.2.20 (unchanged) |
| vibranium / unobtainium recipes (4) | `blocked(no-parent-surface)` (unchanged) |

`## Upstream defects fixed`: none found in this slice; the jar's smoking branch is internally consistent (its per-item `SMOKING_BURNS` cache is reproduced at item granularity by the pin's item-level component read).

### Build artefact cleanup

No local build ran this slice (hosted only), so no local export cache or version dir was created: `ports/ironfurnaces/target/` does not exist and `~/.cache/horizon-e2e/7ec3f5b/ironfurnaces` was never made. The two screenshot PNGs mirrored from run 50097850811 (reopened-panel.png, default-panel.png) were read-open, hashed and deleted after the verdict. The delivered `ironfurnaces.hmod` and the evidence logs are kept.

## Next slice

Family: **the blasting half of the generator's red slot (`GeneratorRecipe`)** - gap line: this section's coverage row "red slot blasting on the generator: the mod's GeneratorRecipe | not carried". The gate measured it expressible: `Registrar::register_recipe_type` + `Registrar::register_raw_recipe_serializer` declare `ironfurnaces:generator`, `recipes_of_type` publishes each recipe's JSON, and `recipe_ingredient` + an ingredient test match the fuel. It needs the jar's 8 `generator_blasting/*.json` files carried into `data/ironfurnaces/recipe/` (26.3's loader reads a mod type through its registered serializer, so their `{energy, ingredient}` shape is ours to decode). In-game assertion: a generator furnace with the blasting augment in RED and an iron ingot in slot 6 reads a burn total of the recipe's energy / 20 while the same ingot with no red augment reads 0 (it is no fuel), parsed from `/ironfurnaces info`, with `SELFTEST=generator-blasting` inverting it. Cheaper alternative: the factory-mode comparator slot set (7..18 tier-gated, `BlockIronFurnaceBase.java:305-343`), a parsed redstone-wire assertion with no new API.
