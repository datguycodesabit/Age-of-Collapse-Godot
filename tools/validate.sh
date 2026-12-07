#!/bin/sh
set -eu
PROJECT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ -z "${GODOT_BIN:-}" ]; then
    if command -v godot >/dev/null 2>&1; then
        GODOT_BIN=$(command -v godot)
    else
        GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot
    fi
fi
if [ ! -x "$GODOT_BIN" ]; then
    echo "Godot executable not found; set GODOT_BIN." >&2
    exit 1
fi
EXPECTED_VERSION=$(cat "$PROJECT_ROOT/.godot-version")
ACTUAL_VERSION=$("$GODOT_BIN" --version)
case "$ACTUAL_VERSION" in
    "$EXPECTED_VERSION".stable.*) ;;
    *) echo "Expected Godot $EXPECTED_VERSION stable; got $ACTUAL_VERSION" >&2; exit 1 ;;
esac
echo "PASS: pinned Godot version ($ACTUAL_VERSION)."
VALIDATION_DIR=$(mktemp -d "${TMPDIR:-/tmp}/aoc-validation.XXXXXX")
trap 'rm -rf "$VALIDATION_DIR"' EXIT HUP INT TERM
run_check() {
    CHECK_NAME=$1
    EXPECTED_RESULT=$2
    shift 2
    "$GODOT_BIN" --headless --path "$PROJECT_ROOT" --log-file "$VALIDATION_DIR/engine.log" "$@" >"$VALIDATION_DIR/output.log" 2>&1 &
    engine_pid=$!
    (
        sleep 30 &
        timer_pid=$!
        trap 'kill "$timer_pid" 2>/dev/null || true; exit 0' TERM
        wait "$timer_pid"
        echo "FAIL: $CHECK_NAME exceeded 30 seconds." >&2
        kill -KILL "$engine_pid" 2>/dev/null || true
    ) &
    watchdog_pid=$!
    result=0
    wait "$engine_pid" || result=$?
    kill "$watchdog_pid" 2>/dev/null || true
    wait "$watchdog_pid" 2>/dev/null || true

    cat "$VALIDATION_DIR/output.log"
    if [ "$result" -ne 0 ] ||
        grep -E 'SCRIPT ERROR:|ERROR:|Parse Error' "$VALIDATION_DIR/output.log" >/dev/null ||
        { [ -n "$EXPECTED_RESULT" ] && ! grep -Fx "$EXPECTED_RESULT" "$VALIDATION_DIR/output.log" >/dev/null; }; then
        echo "FAIL: $CHECK_NAME." >&2
        return 1
    fi
    echo "PASS: $CHECK_NAME."
}
run_check "Godot project import" "" --import
run_check "headless scene startup" "" --quit-after 2
run_check "deterministic map suite" "PASS: map generation" --script res://tests/test_map.gd
run_check "cave map suite" "PASS: cave map" --script res://tests/test_cave_map.gd
run_check "sandbox integration suite" "PASS: sandbox integration" --script res://tests/test_sandbox.gd
run_check "cave sandbox integration suite" "PASS: cave sandbox" --script res://tests/test_cave_sandbox.gd
run_check "solo civilization rules" "PASS: solo civilization rules" --script res://tests/test_game_session.gd
run_check "playable solo sandbox" "PASS: playable sandbox" --script res://tests/test_solo_sandbox.gd
run_check "economy rules" "PASS: economy rules" --script res://tests/test_economy.gd
run_check "playable economy sandbox" "PASS: economy sandbox" --script res://tests/test_economy_sandbox.gd
run_check "Remnant sites and combat" "PASS: remnants" --script res://tests/test_remnants.gd
run_check "solo expedition and cards" "PASS: expedition" --script res://tests/test_expedition.gd
run_check "dice expedition rules" "PASS: dice expedition rules" --script res://tests/test_dice_expedition.gd
run_check "reference monster stats, rewards and historical saves" "PASS: reference monster defaults, rewards and save compatibility" --script res://tests/test_monster_reference_stats.gd
run_check "dice expedition screen" "PASS: dice expedition screen" --script res://tests/test_dice_expedition_screen.gd
run_check "monster identities, art and unchanged attributes" "PASS: monster presentation" --script res://tests/test_monster_presentation.gd
run_check "dice expedition setup and bots" "PASS: dice expedition setup and bots" --script res://tests/test_dice_expedition_setup.gd

run_check "online rooms" "PASS: online rooms" --script res://tests/test_online_rooms.gd

run_check "online server compilation" "" --script res://game/network/server.gd --check-only

run_check "online menu layout and controls" "PASS: online menu" --script res://tests/test_online_menu.gd

run_check "equipment bar ownership and use" "PASS: equipment bar" --script res://tests/test_equipment_bar.gd

run_check "online combat roll controls and queued playback" "PASS: online combat controls" --script res://tests/test_online_combat.gd

run_check "stationary rendering work and resource reuse" "PASS: render work" --script res://tests/test_render_work.gd
python3 "$PROJECT_ROOT/tests/test_web_package.py"

if command -v node >/dev/null 2>&1; then
    node "$PROJECT_ROOT/tests/test_web_startup.cjs"
else
    echo "UNAVAILABLE: web startup controller tests require Node.js." >&2
    exit 1
fi
