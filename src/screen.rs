//! The settings GUI: the panel, its redstone-mode buttons and the writes they make.
//!
//! Upstream (`BlockIronFurnaceScreenBase.java`, commit `41fde020`, tag 4.3.2) draws five
//! redstone-mode buttons — ignored (0), high (1), low (2), comparator (3) and comparator-subtract
//! (4) — plus a `+`/`-` pair for the subtract at settings index 9. A click sends
//! `PacketFurnaceSettings(pos, index, value)` to the server, which writes the saved `Redstone`
//! int array. This port carries the same controls on a mod menu type: [`button_at`] maps a GUI
//! point to a button id, the client sends it through the stamped `screen_click` → `menu_button`
//! path, and [`apply`] is the server-side write. Everything here is pure and unit-tested; the
//! game-side glue lives in `support.rs`.

use mod_api::{ClientHost, DrawContext, Screen, ScreenDrawEvent};

/// The panel is vanilla's furnace panel: 176 wide, 166 high.
pub const WIDTH: f32 = 176.0;
pub const HEIGHT: f32 = 166.0;
/// The player inventory's first row and left column, as vanilla's.
pub const INVENTORY_Y: f32 = 84.0;
pub const INVENTORY_X: f32 = 8.0;

/// A control's top-left and 14×14 square, in panel coordinates. The row at y=20 sits above the
/// output slot and right of the input; the row at y=52 is right of the fuel slot. Both stay above
/// the engine's "Inventory" label at y=68, which is why a taller panel was rejected.
const MODE_RECTS: [[f32; 4]; 5] = [
    [100.0, 20.0, 14.0, 14.0], // ignored -> mode 0
    [118.0, 20.0, 14.0, 14.0], // high -> mode 1
    [136.0, 20.0, 14.0, 14.0], // low -> mode 2
    [154.0, 20.0, 14.0, 14.0], // comparator -> mode 3
    [100.0, 52.0, 14.0, 14.0], // comparator-subtract -> mode 4
];
const SUBTRACT_DOWN: [f32; 4] = [118.0, 52.0, 14.0, 14.0];
const SUBTRACT_UP: [f32; 4] = [136.0, 52.0, 14.0, 14.0];

const BUTTON_FACE: u32 = 0xFF6E6E6E;
const BUTTON_EDGE: u32 = 0xFF2B2B2B;
const BUTTON_ACTIVE: u32 = 0xFFFFD25A;
const TEXT: u32 = 0xFFFFFFFF;

/// One press of a drawn control, as the server applies it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SettingsPress {
    /// A mode button: the jar's `redstoneSettings[0]` (settings index 8).
    Mode(i32),
    /// The jar's `settings[9]` increment.
    SubtractUp,
    /// The jar's `settings[9]` decrement.
    SubtractDown,
}

impl SettingsPress {
    /// The menu button id a press sends, and back: 0..4 are modes, 5/6 the subtract pair.
    #[must_use]
    pub const fn id(self) -> i32 {
        match self {
            Self::Mode(mode) => mode,
            Self::SubtractUp => 5,
            Self::SubtractDown => 6,
        }
    }

    /// The press a menu button id names, or `None` for an id that is not one of ours.
    #[must_use]
    pub const fn of(id: i32) -> Option<Self> {
        match id {
            0..=4 => Some(Self::Mode(id)),
            5 => Some(Self::SubtractUp),
            6 => Some(Self::SubtractDown),
            _ => None,
        }
    }
}

/// Which control a press at `at` (panel-relative GUI pixels) hit.
#[must_use]
pub fn button_at(at: [f32; 2]) -> Option<SettingsPress> {
    MODE_RECTS
        .iter()
        .enumerate()
        .find(|(_, rect)| inside(**rect, at))
        .map(|(index, _)| SettingsPress::Mode(i32::try_from(index).unwrap_or(0)))
        .or_else(|| inside(SUBTRACT_DOWN, at).then_some(SettingsPress::SubtractDown))
        .or_else(|| inside(SUBTRACT_UP, at).then_some(SettingsPress::SubtractUp))
}

/// The panel-space pixel centre of a control by its menu-button id: 0..4 are the five mode
/// buttons (the value they write to settings index 8), 5 the subtract `+` and 6 its `-`. The
/// harness derives its `click-at` coordinates from this so the in-game presses hit the same
/// squares the unit tests do. Returns `None` for an id that is not one of ours.
#[must_use]
pub fn control_center(id: i32) -> Option<[f32; 2]> {
    let [x, y, w, h] = match id {
        0..=4 => MODE_RECTS[usize::try_from(id).ok()?],
        5 => SUBTRACT_UP,
        6 => SUBTRACT_DOWN,
        _ => return None,
    };
    Some([x + w / 2.0, y + h / 2.0])
}

/// Apply one press to the jar's two saved redstone settings, clamping the subtract to 0..15 as
/// the artefact's `addButton`/`subButton` conditions do.
#[must_use]
pub fn apply(press: SettingsPress, mode: i32, subtract: i32) -> (i32, i32) {
    match press {
        SettingsPress::Mode(next) => (next, subtract),
        SettingsPress::SubtractUp => (mode, (subtract + 1).clamp(0, 15)),
        SettingsPress::SubtractDown => (mode, (subtract - 1).clamp(0, 15)),
    }
}

/// The wire power a furnace answers once a reopened panel re-reads its saved settings. This is
/// the jar's `calculateOutput` gate on the container's fullness — the same pure rule the block
/// entity mirrors for the comparator: modes 0/1/2 stay dark, mode 3 answers the fullness, and
/// mode 4 subtracts the saved subtract. The in-game close/reopen leg derives its expected parsed
/// wire power from this rule: a full slot in mode 4 with subtract 3 reads 2; a freshly opened
/// default furnace (mode 0) reads 0.
#[must_use]
pub fn saved_wire_power(fullness: i32, mode: i32, subtract: i32) -> i32 {
    crate::support::gated_signal(fullness, mode, subtract)
}

/// The furnace panel: the engine's three slots in vanilla's places, six data slots (the four
/// flame/arrow slots plus the mode and subtract the screen highlights), and vanilla's inventory.
#[must_use]
pub fn settings_layout() -> Screen {
    Screen {
        width: WIDTH,
        height: HEIGHT,
        slots: vec![Some([56.0, 17.0]), Some([56.0, 53.0]), Some([116.0, 35.0])],
        inventory_y: INVENTORY_Y,
        inventory_x: INVENTORY_X,
        own_labels: false,
        own_background: false,
        ..Screen::default()
    }
}

/// Draw the seven controls over the engine's furnace panel. The active mode is lit from data
/// slot 4 and the subtract's value shown from data slot 5, so a reopened screen agrees with the
/// saved settings without the client reading the block entity.
pub fn draw(_host: &dyn ClientHost, event: &mut ScreenDrawEvent<'_>) {
    let [ox, oy] = event.origin;
    let mode = event.data.get(4).copied().unwrap_or(0);
    let subtract = event.data.get(5).copied().unwrap_or(0);
    let draw: &mut dyn DrawContext = &mut *event.draw;
    for (index, rect) in MODE_RECTS.iter().enumerate() {
        let [x, y, w, h] = *rect;
        let at = [ox + x, oy + y, w, h];
        draw.fill(at, BUTTON_EDGE);
        draw.fill(
            inner(at),
            button_fill(i32::try_from(index).unwrap_or(-1), mode),
        );
        draw.text(&index.to_string(), [at[0] + 4.0, at[1] + 2.0], TEXT, false);
    }
    for (rect, label) in [(SUBTRACT_DOWN, "-"), (SUBTRACT_UP, "+")] {
        let [x, y, w, h] = rect;
        let at = [ox + x, oy + y, w, h];
        draw.fill(at, BUTTON_EDGE);
        draw.fill([at[0] + 1.0, at[1] + 1.0, w - 2.0, h - 2.0], BUTTON_FACE);
        draw.text(label, [at[0] + 4.0, at[1] + 2.0], TEXT, false);
    }
    draw.text(
        &format!("sub={subtract}"),
        [ox + 118.0, oy + 70.0],
        TEXT,
        false,
    );
}

/// The colour the inner square of mode button `id` is drawn with when the panel shows `mode`.
/// The active button is [`BUTTON_ACTIVE`], every other one [`BUTTON_FACE`]; a `mode` with no
/// button (a hand-edited save) lights nothing. [`draw`] paints exactly this, so the in-game
/// screenshot leg can decide a reopened panel's mode from its pixels alone.
#[must_use]
pub fn button_fill(id: i32, mode: i32) -> u32 {
    if id == mode {
        BUTTON_ACTIVE
    } else {
        BUTTON_FACE
    }
}

/// Whether the panel-relative point `(x, y)` falls inside a mode button's painted inner square
/// (the 12×12 fill at `rect + (1, 1)`). A pixel reader samples here rather than on the edge.
#[must_use]
pub fn inner_fill(x: f32, y: f32) -> bool {
    MODE_RECTS.iter().any(|rect| inside(inner(*rect), [x, y]))
}

fn inner([x, y, w, h]: [f32; 4]) -> [f32; 4] {
    [x + 1.0, y + 1.0, w - 2.0, h - 2.0]
}

fn inside(rect: [f32; 4], at: [f32; 2]) -> bool {
    let [x, y, w, h] = rect;
    (x..x + w).contains(&at[0]) && (y..y + h).contains(&at[1])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_five_mode_buttons_map_to_the_artefact_s_settings_indexes() {
        for (index, rect) in MODE_RECTS.iter().enumerate() {
            let at = [rect[0] + 6.0, rect[1] + 6.0];
            let want = SettingsPress::Mode(i32::try_from(index).unwrap());
            assert_eq!(button_at(at), Some(want), "mode button {index} at {at:?}");
            assert_eq!(SettingsPress::of(want.id()), Some(want));
        }
    }

    #[test]
    fn every_drawn_control_centre_maps_back_to_the_artefact_button_value() {
        // Artefact 41fde020 writes settings index 8 = 0/2/1/3/4 in declaration order
        // (ignored, low, high, comparator, comparator-subtract) and index 9 for the
        // +/- pair. A menu-button id is the value its control writes, so clicking the
        // centre of button `id` must hit the square that writes exactly `id`.
        for id in [0, 2, 1, 3, 4] {
            let center = control_center(id).expect("mode button centre");
            assert_eq!(
                button_at(center),
                Some(SettingsPress::Mode(id)),
                "settings button {id} at {center:?}"
            );
        }
        let up = control_center(5).expect("+ button centre");
        assert_eq!(
            button_at(up),
            Some(SettingsPress::SubtractUp),
            "+ at {up:?}"
        );
        let down = control_center(6).expect("- button centre");
        assert_eq!(
            button_at(down),
            Some(SettingsPress::SubtractDown),
            "- at {down:?}"
        );
        assert_eq!(control_center(7), None);
    }

    #[test]
    fn the_subtract_pair_steps_and_clamps_at_zero_and_fifteen() {
        assert_eq!(
            button_at([SUBTRACT_UP[0] + 6.0, SUBTRACT_UP[1] + 6.0]),
            Some(SettingsPress::SubtractUp)
        );
        assert_eq!(
            button_at([SUBTRACT_DOWN[0] + 6.0, SUBTRACT_DOWN[1] + 6.0]),
            Some(SettingsPress::SubtractDown)
        );
        assert_eq!(apply(SettingsPress::SubtractUp, 4, 14), (4, 15));
        assert_eq!(apply(SettingsPress::SubtractUp, 4, 15), (4, 15));
        assert_eq!(apply(SettingsPress::SubtractDown, 4, 2), (4, 1));
        assert_eq!(apply(SettingsPress::SubtractDown, 4, 0), (4, 0));
    }

    #[test]
    fn a_reopened_panel_reads_the_saved_settings_from_the_wire() {
        // A full slot reads 5. After a close/reopen, mode 4 with the '+' click's subtract 3
        // must still read 2 (and subtract 2 reads 3); a freshly opened default furnace in
        // mode 0 reads 0. These are the parsed wire values the in-game leg asserts.
        assert_eq!(saved_wire_power(5, 4, 3), 2);
        assert_eq!(saved_wire_power(5, 4, 2), 3);
        assert_eq!(saved_wire_power(5, 0, 0), 0);
        assert_eq!(saved_wire_power(5, 3, 0), 5);
    }

    #[test]
    fn a_press_outside_the_controls_does_not_write_a_setting() {
        assert_eq!(button_at([8.0, 10.0]), None);
        assert_eq!(button_at([60.0, 20.0]), None);
        assert_eq!(SettingsPress::of(7), None);
        assert_eq!(apply(SettingsPress::Mode(3), 0, 2), (3, 2));
    }

    #[test]
    fn the_panel_keeps_the_three_furnace_slots_and_six_data_slots() {
        let screen = settings_layout();
        assert_eq!([screen.width, screen.height], [WIDTH, HEIGHT]);
        assert_eq!(
            screen.slots,
            vec![Some([56.0, 17.0]), Some([56.0, 53.0]), Some([116.0, 35.0])]
        );
        assert_eq!([screen.inventory_x, screen.inventory_y], [8.0, 84.0]);
        assert!(!screen.own_labels && !screen.own_background);
    }

    #[test]
    fn the_drawn_fill_says_which_mode_button_is_active() {
        // Every mode button draws the same 12x12 inner square; only the colour differs. The
        // active one is BUTTON_ACTIVE (0xFFFFD25A) and the rest BUTTON_FACE, so a reopened
        // panel's picture is decidable from its pixels alone: exactly one button is lit and
        // it is the one the saved mode names. This is the rule the in-game screenshot leg
        // asserts, so it must agree with the colours `draw` actually passes.
        for mode in [0, 1, 2, 3, 4] {
            let lit: Vec<i32> = [0, 1, 2, 3, 4]
                .into_iter()
                .filter(|id| button_fill(*id, mode) == BUTTON_ACTIVE)
                .collect();
            assert_eq!(lit, vec![mode], "mode {mode} lights exactly button {mode}");
            for id in [0, 1, 2, 3, 4] {
                if id != mode {
                    assert_eq!(
                        button_fill(id, mode),
                        BUTTON_FACE,
                        "button {id} in mode {mode}"
                    );
                }
            }
        }
        // A mode the panel has no button for (a hand-edited save) lights nothing, so the
        // picture is "no button active" rather than an arbitrary one lit.
        let lit: Vec<i32> = [0, 1, 2, 3, 4]
            .into_iter()
            .filter(|id| button_fill(*id, 7) == BUTTON_ACTIVE)
            .collect();
        assert!(lit.is_empty(), "mode 7 lights no button, got {lit:?}");
    }

    #[test]
    fn the_pixel_readers_address_the_button_squares_the_draw_fills() {
        // The draw paints a 14x14 edge square and a 12x12 inner square per control, so a
        // reader at a button centre lands inside its inner fill and reads the colour the
        // highlight decision chose — at every panel origin, because the centre is derived in
        // panel space and offset by the origin the game reports. [inner_fill] answers for the
        // five mode buttons only (the +/- pair has no highlight to read), so the check is
        // scoped to them and asserts the pair is *not* reported as a mode fill.
        for id in 0..=4 {
            let [px, py] = control_center(id).expect("mode button centre");
            let [x, y] = [px.floor(), py.floor()];
            assert!(
                inner_fill(x, y),
                "control {id} centre ({x},{y}) is inside its inner fill"
            );
            for origin in [[0.0, 0.0], [125.0, 37.0], [201.0, 66.0]] {
                let [ox, oy] = origin;
                let gx = (ox + x).floor();
                let gy = (oy + y).floor();
                let rx = (gx - ox).floor();
                let ry = (gy - oy).floor();
                assert!(
                    inner_fill(rx, ry),
                    "control {id} at origin {origin:?} still reads its fill"
                );
            }
        }
        for id in [5, 6] {
            let [px, py] = control_center(id).expect("subtract pair centre");
            assert!(
                !inner_fill(px.floor(), py.floor()),
                "control {id} is not a mode button and has no mode fill"
            );
        }
    }
}
