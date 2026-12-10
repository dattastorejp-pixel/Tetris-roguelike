extends Control

const COLS := 10
const ROWS := 20
const CELL := 26
const BOARD_X := 140.0
const BOARD_Y := 238.0
const BOARD_W := COLS * CELL
const BOARD_H := ROWS * CELL
const PLAYER_FALL := 0.62
const ENEMY_INTERVAL := 10.0
const WARNING_TIME := 3.0

const SHAPES: Array = [
    [[1, 1, 1, 1]],
    [[1, 0, 0], [1, 1, 1]],
    [[0, 0, 1], [1, 1, 1]],
    [[1, 1], [1, 1]],
    [[0, 1, 1], [1, 1, 0]],
    [[0, 1, 0], [1, 1, 1]],
    [[1, 1, 0], [0, 1, 1]]
]
const PIECE_COLORS: Array[Color] = [
    Color("#48d9e8"), Color("#6686ff"), Color("#f4a34d"),
    Color("#f4dc65"), Color("#68d99a"), Color("#ba82ff"),
    Color("#ef7092")
]
const HAZARD_DATA := {
    "fire": {"name": "FIRE", "color": Color("#ff654d")},
    "goo": {"name": "GOO", "color": Color("#71d45b")},
    "bomb": {"name": "BOMB", "color": Color("#ffd34e")},
    "iron": {"name": "IRON", "color": Color("#aab6c9")},
    "frost": {"name": "FROST", "color": Color("#70cfff")},
    "curse": {"name": "CURSE", "color": Color("#c17bff")}
}
const RELIC_POOL: Array = [
    {"name": "Iron Wall", "desc": "Every line cleared grants 3 Shield.", "id": "iron_wall"},
    {"name": "Overcharge", "desc": "Tetrises deal double damage.", "id": "overcharge"},
    {"name": "Time Distortion", "desc": "Enemy attacks arrive 20% slower.", "id": "time_distortion"},
    {"name": "Hazard Magnet", "desc": "Enemy hazards move 25% slower.", "id": "hazard_magnet"},
    {"name": "Purification", "desc": "25% chance to cleanse a hazard on landing.", "id": "purification"},
    {"name": "Counterstrike", "desc": "Clearing a hazard deals 8 bonus damage.", "id": "counterstrike"},
    {"name": "Volatile Defense", "desc": "Every third enemy hazard becomes a Bomb.", "id": "volatile_defense"}
]
const ENCOUNTERS: Array = [
    {"name": "SLIME", "title": "The Ooze", "hp": 120, "armor": 5, "interval": 10.0, "pool": ["goo", "goo", "fire", "bomb"]},
    {"name": "NECROMANCER", "title": "Keeper of Rot", "hp": 155, "armor": 10, "interval": 8.0, "pool": ["curse", "curse", "iron", "goo"]},
    {"name": "FROST GIANT", "title": "The Frozen One", "hp": 190, "armor": 15, "interval": 7.0, "pool": ["frost", "frost", "iron", "fire"]},
    {"name": "MIRROR KNIGHT", "title": "The Reflecting Doom", "hp": 250, "armor": 20, "interval": 5.0, "pool": ["bomb", "iron", "fire", "frost"]}
]

var rng := RandomNumberGenerator.new()
var board: Array = []
var bag: Array[int] = []
var current: Dictionary = {}
var next_index := -1

var player_hp := 100
var enemy_hp := 120
var enemy_max_hp := 120
var enemy_armor := 5
var encounter_index := 0
var enemy_name := "SLIME"
var enemy_title := "The Ooze"
var enemy_attack_interval := ENEMY_INTERVAL
var hazard_count := 0
var force_iron_hazard := false
var animation_time := 0.0
var shield := 0
var score := 0
var total_lines := 0
var combo := 0
var back_to_back := false

var enemy_timer := ENEMY_INTERVAL
var enemy_warning := false
var airborne_hazard: Dictionary = {}
var player_fall_timer := 0.0
var hazard_fall_timer := 0.0
var goo_timer := 0.0
var soft_drop := false
var state := "playing"
var selected_relics: Array[String] = []
var draft_options: Array = []

var touch_action := ""
var touch_repeat_timer := 0.0
var touch_repeat_started := false
var touch_start := Vector2.ZERO
var touch_active := false

func _ready() -> void:
    rng.randomize()
    mouse_filter = Control.MOUSE_FILTER_STOP
    _reset_run()
    queue_redraw()

func _start_encounter(index: int) -> void:
    encounter_index = index
    var encounter: Dictionary = ENCOUNTERS[index]
    enemy_name = encounter.name
    enemy_title = encounter.title
    enemy_max_hp = encounter.hp
    enemy_hp = enemy_max_hp
    enemy_armor = encounter.armor
    enemy_attack_interval = encounter.interval
    enemy_timer = enemy_attack_interval
    enemy_warning = false
    airborne_hazard.clear()
    hazard_count = 0
    force_iron_hazard = false
    board.clear()
    for y in range(ROWS):
        var row: Array = []
        for x in range(COLS):
            row.append(null)
        board.append(row)
    current.clear()
    bag.clear()
    next_index = -1
    _spawn_piece()

func _reset_run() -> void:
    board.clear()
    for y in range(ROWS):
        var row: Array = []
        for x in range(COLS):
            row.append(null)
        board.append(row)
    bag.clear()
    current.clear()
    next_index = -1
    player_hp = 100
    enemy_hp = enemy_max_hp
    enemy_armor = 5
    shield = 0
    score = 0
    total_lines = 0
    combo = 0
    back_to_back = false
    enemy_timer = ENEMY_INTERVAL
    enemy_warning = false
    airborne_hazard.clear()
    player_fall_timer = 0.0
    hazard_fall_timer = 0.0
    goo_timer = 0.0
    selected_relics.clear()
    encounter_index = 0
    force_iron_hazard = false
    state = "playing"
    _start_encounter(0)

func _process(delta: float) -> void:
    animation_time += delta
    if state != "playing":
        queue_redraw()
        return

    if touch_action in ["left", "right", "down"]:
        touch_repeat_timer += delta
        if not touch_repeat_started and touch_repeat_timer >= 0.28:
            touch_repeat_started = true
            touch_repeat_timer = 0.0
            _perform_action(touch_action)
        elif touch_repeat_started and touch_repeat_timer >= 0.12:
            touch_repeat_timer = 0.0
            _perform_action(touch_action)

    var interval := enemy_attack_interval
    if "time_distortion" in selected_relics:
        interval *= 1.2
    enemy_timer -= delta
    enemy_warning = enemy_timer <= WARNING_TIME
    if enemy_timer <= 0.0:
        _spawn_enemy_hazard()
        enemy_timer = interval
        enemy_warning = false

    player_fall_timer += delta
    var fall_rate := 0.045 if soft_drop else PLAYER_FALL
    if player_fall_timer >= fall_rate:
        player_fall_timer = 0.0
        if _move_piece(Vector2i(0, 1)):
            if soft_drop:
                score += 1
        else:
            _lock_piece()

    if not airborne_hazard.is_empty():
        hazard_fall_timer += delta
        var hazard_speed := 0.42 * (1.33 if "hazard_magnet" in selected_relics else 1.0)
        if hazard_fall_timer >= hazard_speed:
            hazard_fall_timer = 0.0
            _advance_hazard()

    goo_timer += delta
    if goo_timer >= 5.0:
        goo_timer = 0.0
        _spread_one_goo()

    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventKey:
        if event.pressed and not event.echo:
            if state == "relic_draft":
                if event.keycode == KEY_1: _choose_relic(0)
                elif event.keycode == KEY_2: _choose_relic(1)
                elif event.keycode == KEY_3: _choose_relic(2)
                return
            if state != "playing":
                if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
                    _reset_run()
                return
            match event.keycode:
                KEY_LEFT, KEY_A:
                    _move_piece(Vector2i(-1, 0))
                KEY_RIGHT, KEY_D:
                    _move_piece(Vector2i(1, 0))
                KEY_DOWN, KEY_S:
                    soft_drop = true
                KEY_UP, KEY_X:
                    _rotate_piece(1)
                KEY_Z:
                    _rotate_piece(-1)
                KEY_SPACE:
                    _hard_drop()
        elif not event.pressed and event.keycode in [KEY_DOWN, KEY_S]:
            soft_drop = false

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if state == "relic_draft":
                _choose_relic_at(event.position)
                accept_event()
                return
            if state == "run_complete" or state == "game_over":
                if Rect2(90, 520, 360, 70).has_point(event.position):
                    _reset_run()
                accept_event()
                return
            touch_active = true
            touch_start = event.position
            touch_action = _action_at(event.position)
            touch_repeat_timer = 0.0
            touch_repeat_started = false
            if touch_action != "":
                _perform_action(touch_action)
                accept_event()
        else:
            if touch_active and touch_action == "" and state == "playing":
                _handle_swipe(touch_start, event.position)
            touch_active = false
            touch_action = ""
            touch_repeat_started = false
            soft_drop = false
            accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
        if event.pressed:
            if state == "relic_draft":
                _choose_relic_at(event.position)
                accept_event()
                return
            if state == "run_complete" or state == "game_over":
                if Rect2(90, 520, 360, 70).has_point(event.position):
                    _reset_run()
                accept_event()
                return
            var action := _action_at(event.position)
            if action != "":
                _perform_action(action)
                accept_event()

func _handle_swipe(from: Vector2, to: Vector2) -> void:
    var delta := to - from
    if delta.length() < 28.0:
        return
    if absf(delta.x) > absf(delta.y):
        _move_piece(Vector2i(-1 if delta.x < 0 else 1, 0))
    elif delta.y > 0:
        _move_piece(Vector2i(0, 1))
    else:
        _rotate_piece(1)

func _action_at(pos: Vector2) -> String:
    if _button_rect("left").has_point(pos): return "left"
    if _button_rect("right").has_point(pos): return "right"
    if _button_rect("down").has_point(pos): return "down"
    if _button_rect("rotate_left").has_point(pos): return "rotate_left"
    if _button_rect("rotate_right").has_point(pos): return "rotate_right"
    if _button_rect("drop").has_point(pos): return "drop"
    return ""

func _button_rect(action: String) -> Rect2:
    match action:
        "left": return Rect2(34, 800, 142, 62)
        "down": return Rect2(199, 800, 142, 62)
        "right": return Rect2(364, 800, 142, 62)
        "rotate_left": return Rect2(34, 878, 142, 62)
        "rotate_right": return Rect2(199, 878, 142, 62)
        "drop": return Rect2(364, 878, 142, 62)
    return Rect2()

func _perform_action(action: String) -> void:
    if state != "playing":
        if action == "drop" or action == "rotate_left":
            _reset_run()
        return
    match action:
        "left": _move_piece(Vector2i(-1, 0))
        "right": _move_piece(Vector2i(1, 0))
        "down":
            if _move_piece(Vector2i(0, 1)):
                score += 1
        "rotate_left": _rotate_piece(-1)
        "rotate_right": _rotate_piece(1)
        "drop": _hard_drop()

func _refill_bag() -> void:
    bag.clear()
    for i in range(7):
        bag.append(i)
    bag.shuffle()

func _make_piece(index: int) -> Dictionary:
    var shape: Array = []
    for row in SHAPES[index]:
        shape.append(row.duplicate())
    return {"shape": shape, "color": index, "pos": Vector2i(3, 0)}

func _spawn_piece() -> void:
    if bag.is_empty():
        _refill_bag()
    if next_index < 0:
        next_index = bag.pop_back()
    current = _make_piece(next_index)
    if bag.is_empty():
        _refill_bag()
    next_index = bag.pop_back()
    # A falling enemy hazard must not cause an immediate top-out when a new piece spawns.
    if not _piece_valid(current.shape, current.pos, false):
        state = "game_over"

func _piece_valid(shape: Array, pos: Vector2i, check_airborne_hazard: bool = true) -> bool:
    for y in range(shape.size()):
        for x in range(shape[y].size()):
            if shape[y][x] == 1:
                var bx := pos.x + x
                var by := pos.y + y
                if bx < 0 or bx >= COLS or by >= ROWS:
                    return false
                if by >= 0 and board[by][bx] != null:
                    return false
                if check_airborne_hazard and not airborne_hazard.is_empty() and airborne_hazard.x == bx and airborne_hazard.y == by:
                    return false
    return true

func _move_piece(offset: Vector2i) -> bool:
    if state != "playing" or current.is_empty():
        return false
    var target: Vector2i = current.pos + offset
    if _piece_valid(current.shape, target):
        current.pos = target
        return true
    return false

func _rotate_piece(direction: int) -> void:
    if state != "playing" or current.is_empty():
        return
    var old_shape: Array = current.shape
    var height := old_shape.size()
    var width: int = old_shape[0].size()
    var rotated: Array = []
    for x in range(width):
        var row: Array = []
        for y in range(height):
            if direction > 0:
                row.append(old_shape[height - 1 - y][x])
            else:
                row.append(old_shape[y][width - 1 - x])
        rotated.append(row)
    for kick in [0, -1, 1, -2, 2]:
        var candidate: Vector2i = current.pos + Vector2i(kick, 0)
        if _piece_valid(rotated, candidate):
            current.shape = rotated
            current.pos = candidate
            return

func _hard_drop() -> void:
    if state != "playing":
        return
    var distance := 0
    while _move_piece(Vector2i(0, 1)):
        distance += 1
    score += distance * 2
    _lock_piece()

func _lock_piece() -> void:
    if current.is_empty():
        return
    for y in range(current.shape.size()):
        for x in range(current.shape[y].size()):
            if current.shape[y][x] == 1:
                var bx: int = current.pos.x + x
                var by: int = current.pos.y + y
                if by >= 0 and by < ROWS:
                    board[by][bx] = {"kind": "normal", "color": current.color, "hp": 1, "frozen": 0}
    _clear_lines()
    _tick_frozen_cells()
    if enemy_hp <= 0:
        current.clear()
        airborne_hazard.clear()
        if encounter_index >= ENCOUNTERS.size() - 1:
            state = "run_complete"
        else:
            _begin_relic_draft()
        return
    _spawn_piece()
    player_fall_timer = 0.0

func _clear_lines() -> void:
    var cleared := 0
    var y := ROWS - 1
    while y >= 0:
        var full := true
        for x in range(COLS):
            if board[y][x] == null:
                full = false
                break
        if not full:
            y -= 1
            continue

        var blocked_by_iron := false
        var blocked_by_curse := false
        var blocked_by_frost := false
        for x in range(COLS):
            var cell: Dictionary = board[y][x]
            if cell.kind == "iron" and int(cell.get("hp", 1)) > 1:
                cell.hp = int(cell.hp) - 1
                blocked_by_iron = true
            if cell.kind == "curse" and not bool(cell.get("awakened", false)):
                cell.awakened = true
                blocked_by_curse = true
            if int(cell.get("frozen", 0)) > 0:
                blocked_by_frost = true
        if blocked_by_iron or blocked_by_curse or blocked_by_frost:
            y -= 1
            continue

        var cleared_hazards := 0
        var bomb_positions: Array[Vector2i] = []
        for x in range(COLS):
            var cell: Dictionary = board[y][x]
            if cell.kind != "normal": cleared_hazards += 1
            if cell.kind == "bomb": bomb_positions.append(Vector2i(x, y))
        for bomb_pos in bomb_positions:
            _explode_at(bomb_pos)
        for x in range(COLS):
            if board[y][x] != null and board[y][x].kind == "fire":
                _damage_enemy(5, true)
        board.remove_at(y)
        var empty_row: Array = []
        for x in range(COLS):
            empty_row.append(null)
        board.push_front(empty_row)
        if cleared_hazards > 0 and "counterstrike" in selected_relics:
            _damage_enemy(cleared_hazards * 8, true)
        cleared += 1

    if cleared > 0:
        total_lines += cleared
        combo = mini(combo + 1, 6)
        var base_damage: int = [0, 8, 20, 36, 60][mini(cleared, 4)]
        var multiplier := 1.0 + 0.25 * float(combo - 1)
        if cleared == 4 and "overcharge" in selected_relics:
            multiplier *= 2.0
        if cleared == 4 and back_to_back:
            multiplier *= 1.5
        _damage_enemy(int(round(base_damage * multiplier)), cleared >= 4)
        if cleared == 1:
            shield += 2
            if enemy_name == "MIRROR KNIGHT":
                _queue_mirror_reflection(maxi(1, int(round(float(base_damage) * 0.5))))
        if "iron_wall" in selected_relics:
            shield += 3 * cleared
        if cleared == 2:
            enemy_armor = maxi(0, enemy_armor - 5)
        if cleared == 3:
            enemy_timer += 2.0
        if cleared == 4:
            _clear_bottom_hazard()
            back_to_back = true
        else:
            back_to_back = false
        score += [0, 100, 300, 500, 800][mini(cleared, 4)] * combo
    else:
        combo = 0
        back_to_back = false

func _damage_enemy(amount: int, pierce: bool = false) -> void:
    var damage := maxi(0, amount)
    if not pierce and enemy_armor > 0:
        var absorbed := mini(enemy_armor, damage)
        enemy_armor -= absorbed
        damage -= absorbed
    enemy_hp = maxi(0, enemy_hp - damage)

func _clear_bottom_hazard() -> void:
    for x in range(COLS):
        if board[ROWS - 1][x] != null and board[ROWS - 1][x].kind != "normal":
            board[ROWS - 1][x] = null

func _explode_at(center: Vector2i) -> void:
    var destroyed := 0
    for y in range(maxi(0, center.y - 1), mini(ROWS, center.y + 2)):
        for x in range(maxi(0, center.x - 1), mini(COLS, center.x + 2)):
            if board[y][x] != null and Vector2i(x, y) != center:
                board[y][x] = null
                destroyed += 1
    _damage_enemy(destroyed * 2, true)

func _tick_frozen_cells() -> void:
    for y in range(ROWS):
        for x in range(COLS):
            if board[y][x] != null and int(board[y][x].get("frozen", 0)) > 0:
                board[y][x].frozen = int(board[y][x].frozen) - 1

func _spawn_enemy_hazard() -> void:
    if not airborne_hazard.is_empty() or enemy_hp <= 0:
        return
    var available: Array[int] = []
    for x in range(COLS):
        if board[0][x] == null and not _active_piece_occupies(x, 0):
            available.append(x)
    if available.is_empty():
        state = "game_over"
        return
    var encounter: Dictionary = ENCOUNTERS[encounter_index]
    var kinds: Array = encounter.pool
    var kind: String = "iron" if force_iron_hazard else str(kinds[rng.randi_range(0, kinds.size() - 1)])
    force_iron_hazard = false
    hazard_count += 1
    if "volatile_defense" in selected_relics and hazard_count % 3 == 0:
        kind = "bomb"
    if "purification" in selected_relics and rng.randf() < 0.25:
        return
    var spawn_x: int = available[rng.randi_range(0, available.size() - 1)]
    airborne_hazard = {"x": spawn_x, "y": 0, "kind": kind, "hp": 2 if kind == "iron" else 1}
    hazard_fall_timer = 0.0

func _advance_hazard() -> void:
    if airborne_hazard.is_empty():
        return
    var x: int = airborne_hazard.x
    var y: int = airborne_hazard.y
    var next_y := y + 1
    var blocked := next_y >= ROWS or board[next_y][x] != null
    if not blocked and _active_piece_occupies(x, next_y):
        return
    if blocked:
        if _active_piece_occupies(x, y):
            return
        var landed_y := y
        if landed_y >= 0 and board[landed_y][x] == null:
            var kind: String = airborne_hazard.kind
            board[landed_y][x] = {"kind": kind, "color": -1, "hp": airborne_hazard.hp, "frozen": 0, "awakened": false}
            if kind == "frost":
                _freeze_neighbors(x, landed_y)
                _damage_player(3)
            elif kind == "fire":
                _damage_player(5)
            elif kind == "curse":
                _damage_player(8)
            if kind == "bomb":
                # Bomb waits in the stack until a line containing it is cleared.
                pass
        airborne_hazard.clear()
    else:
        airborne_hazard.y = next_y

func _active_piece_occupies(x: int, y: int) -> bool:
    if current.is_empty():
        return false
    for py in range(current.shape.size()):
        for px in range(current.shape[py].size()):
            if current.shape[py][px] == 1 and current.pos.x + px == x and current.pos.y + py == y:
                return true
    return false

func _queue_mirror_reflection(_damage: int) -> void:
    force_iron_hazard = true
    enemy_timer = minf(enemy_timer, 1.0)

func _damage_player(amount: int) -> void:
    var absorbed := mini(shield, amount)
    shield -= absorbed
    player_hp = maxi(0, player_hp - (amount - absorbed))
    if player_hp <= 0:
        state = "game_over"

func _freeze_neighbors(x: int, y: int) -> void:
    for yy in range(maxi(0, y - 1), mini(ROWS, y + 2)):
        for xx in range(maxi(0, x - 1), mini(COLS, x + 2)):
            if board[yy][xx] != null:
                board[yy][xx].frozen = 3

func _spread_one_goo() -> void:
    var goo_cells: Array[Vector2i] = []
    for y in range(ROWS):
        for x in range(COLS):
            if board[y][x] != null and board[y][x].kind == "goo":
                goo_cells.append(Vector2i(x, y))
    if goo_cells.is_empty():
        return
    goo_cells.shuffle()
    var directions := [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]
    directions.shuffle()
    var source: Vector2i = goo_cells[0]
    for direction in directions:
        var target: Vector2i = source + direction
        if target.x >= 0 and target.x < COLS and target.y >= 0 and target.y < ROWS:
            if board[target.y][target.x] == null and not _active_piece_occupies(target.x, target.y):
                board[target.y][target.x] = {"kind": "goo", "color": -1, "hp": 1, "frozen": 0}
                return

func _draw() -> void:
    var screen := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, screen), Color("#080f20"))
    draw_string(ThemeDB.fallback_font, Vector2(28, 52), "BLOCKBOUND", HORIZONTAL_ALIGNMENT_LEFT, 300, 27, Color("#f3f5ff"))
    draw_string(ThemeDB.fallback_font, Vector2(30, 76), "A TETRIS ROGUELIKE", HORIZONTAL_ALIGNMENT_LEFT, 300, 11, Color("#8191b3"))

    _draw_enemy_hud()
    _draw_board()
    _draw_controls()

    draw_string(ThemeDB.fallback_font, Vector2(30, 775), "SWIPE TO MOVE  •  TAP BUTTONS TO CONTROL", HORIZONTAL_ALIGNMENT_CENTER, 480, 10, Color("#7183a8"))
    draw_string(ThemeDB.fallback_font, Vector2(30, 795), "SCORE " + str(score) + "     LINES " + str(total_lines) + "     COMBO x" + str(combo), HORIZONTAL_ALIGNMENT_CENTER, 480, 11, Color("#a6b8d9"))
    if state == "game_over":
        _draw_overlay("BOARD OVERLOADED", "Your run has ended")
        _draw_restart_button()
    elif state == "relic_draft":
        _draw_relic_draft()
    elif state == "run_complete":
        _draw_overlay("DUNGEON CONQUERED!", "All four enemies defeated")
        _draw_restart_button()

func _draw_enemy_hud() -> void:
    draw_rect(Rect2(24, 96, 492, 134), Color("#121d34"), true)
    draw_rect(Rect2(24, 96, 492, 134), Color("#2a3b5b"), false, 1.0)
    var enemy_color := _enemy_color()
    _draw_enemy_portrait(Vector2(450, 151), enemy_color)
    draw_string(ThemeDB.fallback_font, Vector2(42, 124), enemy_name + "  •  FLOOR " + str(encounter_index + 1).pad_zeros(2), HORIZONTAL_ALIGNMENT_LEFT, 340, 13, enemy_color)
    draw_string(ThemeDB.fallback_font, Vector2(42, 139), enemy_title, HORIZONTAL_ALIGNMENT_LEFT, 300, 10, Color("#8c9bb9"))
    draw_string(ThemeDB.fallback_font, Vector2(42, 151), "ENEMY HP", HORIZONTAL_ALIGNMENT_LEFT, 100, 10, Color("#8292b1"))
    draw_rect(Rect2(42, 160, 300, 12), Color("#26334b"), true)
    draw_rect(Rect2(42, 160, 300.0 * float(enemy_hp) / float(enemy_max_hp), 12), Color("#e66d75"), true)
    draw_string(ThemeDB.fallback_font, Vector2(352, 171), str(enemy_hp) + " / " + str(enemy_max_hp), HORIZONTAL_ALIGNMENT_LEFT, 140, 12, Color("#f2f4fa"))
    draw_string(ThemeDB.fallback_font, Vector2(42, 187), "PLAYER HP", HORIZONTAL_ALIGNMENT_LEFT, 100, 10, Color("#8292b1"))
    draw_rect(Rect2(42, 194, 300, 9), Color("#26334b"), true)
    draw_rect(Rect2(42, 194, 300.0 * float(player_hp) / 100.0, 9), Color("#64d69b"), true)
    draw_string(ThemeDB.fallback_font, Vector2(352, 203), str(player_hp) + " / 100", HORIZONTAL_ALIGNMENT_LEFT, 140, 11, Color("#f2f4fa"))
    draw_string(ThemeDB.fallback_font, Vector2(42, 222), "ARMOR " + str(enemy_armor) + "     SHIELD " + str(shield), HORIZONTAL_ALIGNMENT_LEFT, 250, 10, Color("#8da2c6"))
    var timer_color := Color("#ff8d69") if enemy_warning else Color("#f3d36c")
    var timer_label := "INCOMING " if enemy_warning else "NEXT HAZARD "
    draw_string(ThemeDB.fallback_font, Vector2(330, 222), timer_label + str(snappedf(maxf(enemy_timer, 0.0), 0.1)), HORIZONTAL_ALIGNMENT_LEFT, 175, 10, timer_color)

func _draw_board() -> void:
    draw_rect(Rect2(BOARD_X - 7, BOARD_Y - 7, BOARD_W + 14, BOARD_H + 14), Color("#182640"), true)
    draw_rect(Rect2(BOARD_X - 3, BOARD_Y - 3, BOARD_W + 6, BOARD_H + 6), Color("#0d172b"), true)
    for y in range(ROWS):
        for x in range(COLS):
            var cell_rect := Rect2(BOARD_X + x * CELL, BOARD_Y + y * CELL, CELL - 1, CELL - 1)
            draw_rect(cell_rect, Color("#121f35"))
            if board[y][x] != null:
                _draw_cell(Vector2(BOARD_X + x * CELL, BOARD_Y + y * CELL), board[y][x])
    if not current.is_empty() and state == "playing":
        var ghost_y: int = current.pos.y
        while _piece_valid(current.shape, Vector2i(current.pos.x, ghost_y + 1)):
            ghost_y += 1
        _draw_piece(current.shape, Vector2i(current.pos.x, ghost_y), current.color, true)
        _draw_piece(current.shape, current.pos, current.color, false)
    if not airborne_hazard.is_empty():
        var hazard_color: Color = HAZARD_DATA[airborne_hazard.kind].color
        var p := Vector2(BOARD_X + int(airborne_hazard.x) * CELL, BOARD_Y + int(airborne_hazard.y) * CELL)
        draw_rect(Rect2(p + Vector2(2,2), Vector2(CELL-4,CELL-4)), hazard_color, true)
        draw_rect(Rect2(p + Vector2(4,4), Vector2(CELL-8,CELL-8)), hazard_color.lightened(0.25), false, 2.0)
        draw_string(ThemeDB.fallback_font, p + Vector2(7,18), _hazard_letter(airborne_hazard.kind), HORIZONTAL_ALIGNMENT_LEFT, 20, 12, Color("#10182a"))

func _draw_cell(pos: Vector2, cell: Dictionary) -> void:
    var kind: String = cell.kind
    var color := Color("#8795ad")
    if kind == "normal":
        color = PIECE_COLORS[int(cell.color)]
    elif HAZARD_DATA.has(kind):
        color = HAZARD_DATA[kind].color
    draw_rect(Rect2(pos + Vector2(1,1), Vector2(CELL-2,CELL-2)), color, true)
    draw_rect(Rect2(pos + Vector2(2,2), Vector2(CELL-4,4)), color.lightened(0.25), true)
    if int(cell.get("frozen", 0)) > 0:
        draw_rect(Rect2(pos + Vector2(1,1), Vector2(CELL-2,CELL-2)), Color(0.45,0.82,1.0,0.42), true)
    draw_rect(Rect2(pos + Vector2(1,1), Vector2(CELL-2,CELL-2)), color.darkened(0.28), false, 1.0)
    if kind != "normal":
        draw_string(ThemeDB.fallback_font, pos + Vector2(7,18), _hazard_letter(kind), HORIZONTAL_ALIGNMENT_LEFT, 20, 12, Color("#111a2a"))
    if kind == "iron" and int(cell.get("hp", 1)) > 1:
        draw_string(ThemeDB.fallback_font, pos + Vector2(17,10), "2", HORIZONTAL_ALIGNMENT_LEFT, 10, 9, Color("#101827"))

func _draw_piece(shape: Array, pos: Vector2i, color_id: int, ghost: bool) -> void:
    var color: Color = PIECE_COLORS[color_id]
    if ghost:
        color.a = 0.22
    for y in range(shape.size()):
        for x in range(shape[y].size()):
            if shape[y][x] == 1:
                var p := Vector2(BOARD_X + (pos.x+x)*CELL, BOARD_Y + (pos.y+y)*CELL)
                draw_rect(Rect2(p + Vector2(1,1), Vector2(CELL-2,CELL-2)), color, true)
                if not ghost:
                    draw_rect(Rect2(p + Vector2(2,2), Vector2(CELL-4,4)), color.lightened(0.25), true)
                    draw_rect(Rect2(p + Vector2(1,1), Vector2(CELL-2,CELL-2)), color.darkened(0.25), false, 1.0)

func _draw_controls() -> void:
    for action in ["left", "down", "right", "rotate_left", "rotate_right", "drop"]:
        var rect := _button_rect(action)
        var fill := Color("#1b2a46")
        if touch_action == action:
            fill = Color("#36547b")
        if action == "drop":
            fill = Color("#714d28")
        draw_rect(rect, fill, true)
        draw_rect(rect, Color("#435b7d"), false, 1.0)
        var label := ""
        match action:
            "left": label = "◀"
            "right": label = "▶"
            "down": label = "▼"
            "rotate_left": label = "↶"
            "rotate_right": label = "↷"
            "drop": label = "HARD DROP"
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 39), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20 if action != "drop" else 14, Color("#f0f4ff"))

func _enemy_color() -> Color:
    match enemy_name:
        "SLIME": return Color("#9be36e")
        "NECROMANCER": return Color("#bd83f4")
        "FROST GIANT": return Color("#79d9ff")
        "MIRROR KNIGHT": return Color("#e0e7f5")
    return Color.WHITE

func _draw_enemy_portrait(center: Vector2, tint: Color) -> void:
    var pulse := 1.0 + sin(animation_time * 3.0) * 0.035
    var radius := 25.0 * pulse
    draw_circle(center, radius + 5.0, Color(tint.r, tint.g, tint.b, 0.12))
    draw_circle(center, radius, tint.darkened(0.28))
    draw_circle(center + Vector2(-8, -3), 3.0, Color("#101827"))
    draw_circle(center + Vector2(8, -3), 3.0, Color("#101827"))
    draw_arc(center, 9.0, 0.2, PI - 0.2, 16, Color("#101827"), 2.0)
    if enemy_warning:
        var flash := 0.35 + absf(sin(animation_time * 8.0)) * 0.45
        draw_arc(center, 34.0, 0.0, TAU, 48, Color(1.0, 0.35, 0.25, flash), 3.0)

func _begin_relic_draft() -> void:
    state = "relic_draft"
    draft_options.clear()
    var available: Array = []
    for relic in RELIC_POOL:
        if relic.id not in selected_relics:
            available.append(relic)
    available.shuffle()
    for i in range(mini(3, available.size())):
        draft_options.append(available[i])
    if draft_options.is_empty():
        _start_next_encounter()

func _choose_relic_at(pos: Vector2) -> void:
    for i in range(draft_options.size()):
        if _relic_rect(i).has_point(pos):
            _choose_relic(i)
            return

func _choose_relic(index: int) -> void:
    if index < 0 or index >= draft_options.size():
        return
    var relic: Dictionary = draft_options[index]
    selected_relics.append(relic.id)
    shield += 5
    player_hp = mini(100, player_hp + 15)
    _start_next_encounter()

func _relic_rect(index: int) -> Rect2:
    return Rect2(34, 355 + index * 125, 472, 108)

func _start_next_encounter() -> void:
    encounter_index += 1
    _start_encounter(encounter_index)
    player_fall_timer = 0.0
    state = "playing"

func _draw_relic_draft() -> void:
    draw_rect(Rect2(0, 0, 540, 960), Color(0.015, 0.025, 0.05, 0.94), true)
    draw_string(ThemeDB.fallback_font, Vector2(0, 245), "VICTORY", HORIZONTAL_ALIGNMENT_CENTER, 540, 30, Color("#f3d36c"))
    draw_string(ThemeDB.fallback_font, Vector2(0, 282), "Choose one relic for the next fight", HORIZONTAL_ALIGNMENT_CENTER, 540, 14, Color("#cbd5ea"))
    for i in range(draft_options.size()):
        var relic: Dictionary = draft_options[i]
        var rect := _relic_rect(i)
        draw_rect(rect, Color("#172744"), true)
        draw_rect(rect, Color("#526b91"), false, 2.0)
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 34), relic.name, HORIZONTAL_ALIGNMENT_LEFT, 430, 19, Color("#f3d36c"))
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 68), relic.desc, HORIZONTAL_ALIGNMENT_LEFT, 430, 12, Color("#d0daed"))
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 91), "SELECT RELIC", HORIZONTAL_ALIGNMENT_LEFT, 430, 10, Color("#8fa7ce"))

func _draw_restart_button() -> void:
    var rect := Rect2(90, 520, 360, 70)
    draw_rect(rect, Color("#31547a"), true)
    draw_rect(rect, Color("#8ba8d0"), false, 2.0)
    draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 43), "START NEW RUN", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color.WHITE)

func _draw_overlay(title: String, subtitle: String) -> void:
    draw_rect(Rect2(0, 0, 540, 960), Color(0.015, 0.025, 0.05, 0.86), true)
    draw_string(ThemeDB.fallback_font, Vector2(0, 435), title, HORIZONTAL_ALIGNMENT_CENTER, 540, 27, Color("#f3d36c"))
    draw_string(ThemeDB.fallback_font, Vector2(0, 475), subtitle, HORIZONTAL_ALIGNMENT_CENTER, 540, 13, Color("#d4dcef"))

func _hazard_letter(kind: String) -> String:
    match kind:
        "fire": return "F"
        "goo": return "G"
        "bomb": return "B"
        "iron": return "I"
        "frost": return "❄"
        "curse": return "C"
    return "?"

