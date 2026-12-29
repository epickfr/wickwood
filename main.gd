extends Node2D
## Wickwood - a tiny top-down survival roguelike.
## You are a candle in a haunted house. Stay lit, grab wicks, outrun the ghosts.

const ARENA := Rect2(48, 48, 864, 444)
const WICK_DRAIN := 3.5
const WICK_PICKUP := 28.0
const PLAYER_SPEED := 230.0
const PLAYER_RADIUS := 14.0
const FLARE_COST := 25.0
const FLARE_RADIUS := 125.0
const FLARE_COOLDOWN := 0.8
const SHADE_UNLOCK := 25.0
const SHADE_CHANCE := 0.35
const SHADE_CHASE_MULT := 0.5
const SHADE_DASH_MULT := 2.6
const SHADE_DASH_TIME := 0.3
const SHADE_DASH_CD := 1.5
const SHADE_WINDUP := 0.35
const DRAFT_EVERY := 150
const DRAFT_STEP := 75

# Throwable clutter
const OBJECT_REACH := 80.0
const OBJECT_CLICK_RADIUS := 34.0
const OBJECT_SPEED := 760.0
const OBJECT_MAX := 4
const OBJECT_HIT_RADIUS := 24.0
# Rare temporary powerups
const POWERUP_MAX := 2
const POWERUP_LIFETIME := 14.0
const POWERUP_MIN_GAP := 14.0
const POWERUP_MAX_GAP := 22.0
const HASTE_TIME := 6.0
const HASTE_MULT := 1.5
const BLAZE_TIME := 6.0
const CHILL_TIME := 4.0
const CHILL_MULT := 0.25
const POWERUP_NAMES := {"haste": "HASTE", "blaze": "BLAZE", "chill": "CHILL"}
const OBJECT_KINDS := ["bottle", "book", "chalice"]
const POWERUP_KINDS := ["haste", "blaze", "chill"]
# Mite: tiny clinger that latches on and drains wick until flared off
const MITE_UNLOCK := 15.0
const MITE_CHANCE := 0.28
const MITE_SPEED_MULT := 1.15
const MITE_DRAIN := 8.0
const MITE_ORBIT_RADIUS := 17.0
# Caltrops item: 3 charges per pickup, C drops a temporary patch
const CALTROP_CHARGES_PER_PICKUP := 3
const CALTROP_MAX_CHARGES := 9
const CALTROP_RADIUS := 54.0
const CALTROP_LIFETIME := 7.0
const CALTROP_SLOW := 0.35
const CALTROP_KILL_TIME := 0.8
const CALTROP_ITEM_MIN_GAP := 16.0
const CALTROP_ITEM_MAX_GAP := 26.0
const CALTROP_ITEM_LIFETIME := 18.0
# Spawn warning: danger zone marker sits for this long before the enemy appears
const SPAWN_WARN_TIME := 3.0
const SPAWN_WARN_RADIUS := 34.0
const SPAWN_WARN_COLORS := {
	"ghost": Color(0.82, 0.88, 1.0),
	"shade": Color(0.95, 0.38, 0.45),
	"mite": Color(0.74, 0.46, 0.95),
}

const CARD_POOL := ["brighter", "deep", "quick", "steady", "cheap", "magnet", "hotash"]

const SAVE_PATH := "user://wickwood_save.json"

# Shop candle variants. Bought with ash banked from finished runs.
const CANDLES := [
	{"id": "ember", "name": "EMBER", "price": 0, "desc": "The classic. Nothing fancy.",
		"drain": 1.0, "speed": 1.0, "flare": 1.0, "cost_mult": 1.0, "score": 1.0, "pickup": 1.0, "wick_bonus": 0.0, "cooldown": 1.0},
	{"id": "tallow", "name": "TALLOW", "price": 600, "desc": "Slow burn: wick drains 20% slower, move 8% slower.",
		"drain": 0.8, "speed": 0.92, "flare": 1.0, "cost_mult": 1.0, "score": 1.0, "pickup": 1.0, "wick_bonus": 0.0, "cooldown": 1.0},
	{"id": "beeswax", "name": "BEESWAX", "price": 1400, "desc": "Bright & cheap: flare radius +25%, flare costs 15% less.",
		"drain": 1.0, "speed": 1.0, "flare": 1.25, "cost_mult": 0.85, "score": 1.0, "pickup": 1.0, "wick_bonus": 0.0, "cooldown": 1.0},
	{"id": "vigil", "name": "VIGIL", "price": 2600, "desc": "Greedy: all score +25%, but wick drains 10% faster.",
		"drain": 1.1, "speed": 1.0, "flare": 1.0, "cost_mult": 1.0, "score": 1.25, "pickup": 1.0, "wick_bonus": 0.0, "cooldown": 1.0},
	{"id": "hollow", "name": "HOLLOW", "price": 4200, "desc": "Fast hands: move +20%, pickup reach x1.7, flare costs 15% more.",
		"drain": 1.0, "speed": 1.2, "flare": 1.0, "cost_mult": 1.15, "score": 1.0, "pickup": 1.7, "wick_bonus": 0.0, "cooldown": 1.0},
	{"id": "blacklight", "name": "BLACKLIGHT", "price": 6500, "desc": "Endgame flame: flare +35%, cooldown 30% faster, drain 20% slower.",
		"drain": 0.8, "speed": 1.0, "flare": 1.35, "cost_mult": 1.0, "score": 1.0, "pickup": 1.0, "wick_bonus": 0.0, "cooldown": 0.7},
]

var rng := RandomNumberGenerator.new()
var state := "playing"
var elapsed := 0.0
var score := 0
var light := 100.0
var player := Vector2(480, 270)
var flicker := 0.0
var ghosts: Array = []
var wicks: Array = []
var spawn_ghost_timer := 2.0
var spawn_wick_timer := 1.0
var ghost_speed := 95.0
var restart_lock := 0.0
var flare_timer := 0.0
var flare_fx := 0.0
var flare_pos := Vector2.ZERO

# upgrade multipliers - reset every run
var up_flare_mult := 1.0
var up_max_wick := 100.0
var up_speed_mult := 1.0
var up_drain_mult := 1.0
var up_cost_mult := 1.0
var up_pickup_mult := 1.0
var up_wick_bonus := 0.0
var up_cooldown_mult := 1.0

var next_draft_score := DRAFT_EVERY
var draft_count := 0
var draft_cards: Array = []
var draft_lock := 0.0

var objects: Array = []
var projectiles: Array = []
var powerups: Array = []
var held_obj: Dictionary = {}
var spawn_object_timer := 5.0
var spawn_powerup_timer := 16.0
var power_timers := {"haste": 0.0, "blaze": 0.0, "chill": 0.0}

var caltrops: Array = []
var caltrop_item: Dictionary = {}
var caltrop_charges := 0
var spawn_caltrop_timer := 14.0

var pending_spawns: Array = []

# Shop levels: bought with ash, repaint the arena and change a rule.
const STAGES := [
	{"id": "parlour", "name": "DUSTY PARLOUR", "price": 0, "desc": "The house as you know it. No tricks.",
		"bg": Color(0.043, 0.043, 0.071), "grid": Color(0.22, 0.22, 0.32, 0.18), "border": Color(0.55, 0.5, 0.7, 0.8),
		"glow": Color(1.0, 0.72, 0.3), "wick": Color(0.55, 0.95, 0.85),
		"drain": 1.0, "ghost_speed": 1.0, "score": 1.0, "wick_bonus": 0.0, "flare": 1.0, "spawn_rate": 1.0},
	{"id": "cellar", "name": "CANDLELIT CELLAR", "price": 800, "desc": "Warm amber dark: wick pickups give +10 more.",
		"bg": Color(0.08, 0.055, 0.03), "grid": Color(0.35, 0.25, 0.14, 0.2), "border": Color(0.85, 0.6, 0.3, 0.8),
		"glow": Color(1.0, 0.62, 0.25), "wick": Color(0.95, 0.8, 0.4),
		"drain": 1.0, "ghost_speed": 1.0, "score": 1.0, "wick_bonus": 10.0, "flare": 1.0, "spawn_rate": 1.0},
	{"id": "garden", "name": "MOONLIT GARDEN", "price": 1600, "desc": "Cold green night: enemies 12% slower, wick drains 10% faster.",
		"bg": Color(0.03, 0.07, 0.08), "grid": Color(0.16, 0.3, 0.34, 0.2), "border": Color(0.4, 0.75, 0.85, 0.8),
		"glow": Color(0.55, 0.85, 1.0), "wick": Color(0.5, 0.95, 0.7),
		"drain": 1.1, "ghost_speed": 0.88, "score": 1.0, "wick_bonus": 0.0, "flare": 1.0, "spawn_rate": 1.0},
	{"id": "attic", "name": "EMBER ATTIC", "price": 3000, "desc": "Burning red: enemies 15% faster, all score +30%.",
		"bg": Color(0.09, 0.03, 0.03), "grid": Color(0.35, 0.15, 0.13, 0.2), "border": Color(0.9, 0.4, 0.3, 0.8),
		"glow": Color(1.0, 0.48, 0.22), "wick": Color(1.0, 0.7, 0.4),
		"drain": 1.0, "ghost_speed": 1.15, "score": 1.3, "wick_bonus": 0.0, "flare": 1.0, "spawn_rate": 1.0},
	{"id": "frozen", "name": "FROZEN HALL", "price": 4500, "desc": "Icy blue: flare radius +25%, wick drains 15% faster.",
		"bg": Color(0.04, 0.06, 0.1), "grid": Color(0.3, 0.42, 0.55, 0.2), "border": Color(0.7, 0.88, 1.0, 0.85),
		"glow": Color(0.7, 0.9, 1.0), "wick": Color(0.85, 0.97, 1.0),
		"drain": 1.15, "ghost_speed": 1.0, "score": 1.0, "wick_bonus": 0.0, "flare": 1.25, "spawn_rate": 1.0},
	{"id": "void", "name": "THE VOID", "price": 7000, "desc": "Violet black: ghosts spawn 25% faster, all score +50%.",
		"bg": Color(0.01, 0.005, 0.02), "grid": Color(0.3, 0.12, 0.5, 0.22), "border": Color(0.7, 0.35, 1.0, 0.85),
		"glow": Color(0.8, 0.45, 1.0), "wick": Color(0.9, 0.6, 1.0),
		"drain": 1.0, "ghost_speed": 1.0, "score": 1.5, "wick_bonus": 0.0, "flare": 1.0, "spawn_rate": 1.25},
]

# Per-candle in-game look: body size/colour, wax trim, flame colours and flame scale.
const CANDLE_LOOKS := {
	"ember": {"body": Color(0.96, 0.93, 0.85), "w": 18.0, "h": 26.0, "trim": Color(0.96, 0.93, 0.85),
		"outer": Color(1.0, 0.55, 0.12, 0.95), "inner": Color(1.0, 0.92, 0.55, 0.98), "wick": Color(0.2, 0.15, 0.1), "fscale": 1.0},
	"tallow": {"body": Color(0.9, 0.82, 0.58), "w": 25.0, "h": 17.0, "trim": Color(0.72, 0.58, 0.32),
		"outer": Color(1.0, 0.58, 0.16, 0.95), "inner": Color(1.0, 0.88, 0.58, 0.98), "wick": Color(0.25, 0.18, 0.1), "fscale": 0.8},
	"beeswax": {"body": Color(0.98, 0.76, 0.25), "w": 20.0, "h": 26.0, "trim": Color(0.72, 0.46, 0.08),
		"outer": Color(1.0, 0.7, 0.1, 0.95), "inner": Color(1.0, 0.96, 0.6, 0.98), "wick": Color(0.3, 0.18, 0.05), "fscale": 1.1},
	"vigil": {"body": Color(0.52, 0.12, 0.16), "w": 14.0, "h": 34.0, "trim": Color(0.95, 0.78, 0.4),
		"outer": Color(1.0, 0.32, 0.2, 0.95), "inner": Color(1.0, 0.82, 0.5, 0.98), "wick": Color(0.15, 0.05, 0.08), "fscale": 1.15},
	"hollow": {"body": Color(0.3, 0.31, 0.38), "w": 12.0, "h": 30.0, "trim": Color(0.8, 0.85, 0.95),
		"outer": Color(0.3, 0.85, 0.95, 0.95), "inner": Color(0.8, 1.0, 1.0, 0.98), "wick": Color(0.08, 0.1, 0.12), "fscale": 0.9},
	"blacklight": {"body": Color(0.1, 0.07, 0.16), "w": 18.0, "h": 28.0, "trim": Color(0.72, 0.45, 1.0),
		"outer": Color(0.65, 0.25, 1.0, 0.95), "inner": Color(0.95, 0.6, 1.0, 0.98), "wick": Color(0.5, 0.35, 0.9), "fscale": 1.05},
}

# Rebirth: burn everything for a permanent ash multiplier, cost doubles each time.
const REBIRTH_BASE_COST := 10000
const REBIRTH_ASH_STEP := 0.25

var owned_stages: Array = ["parlour"]
var stage_id := "parlour"
var shop_tab := 0
var rebirths := 0
# Active stage multipliers + palette, loaded in _apply_stage()
var stage_drain := 1.0
var stage_ghost_speed := 1.0
var stage_score := 1.0
var stage_wick_bonus := 0.0
var stage_flare := 1.0
var stage_spawn_rate := 1.0
var pal_bg := Color(0.043, 0.043, 0.071)
var pal_grid := Color(0.22, 0.22, 0.32, 0.18)
var pal_border := Color(0.55, 0.5, 0.7, 0.8)
var pal_glow := Color(1.0, 0.72, 0.3)
var pal_wick := Color(0.55, 0.95, 0.85)

# Persistent meta progress (saved to SAVE_PATH)
var meta_total := 0
var owned_candles: Array = ["ember"]
var candle_id := "ember"
var last_bank := 0
var menu_lock := 0.0

# Active candle variant multipliers, loaded from CANDLES in _apply_candle()
var base_drain := 1.0
var base_speed := 1.0
var base_flare := 1.0
var base_cost := 1.0
var base_score := 1.0
var base_pickup := 1.0
var base_wick_bonus := 0.0
var base_cooldown := 1.0


func _ready() -> void:
	rng.randomize()
	_load_save()
	_reset()
	state = "menu"


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	meta_total = maxi(0, int(data.get("meta_total", 0)))
	var saved_owned: Array = data.get("owned_candles", ["ember"])
	owned_candles = ["ember"]
	for cid in saved_owned:
		if _candle_by_id(str(cid))["id"] == str(cid) and not owned_candles.has(str(cid)):
			owned_candles.append(str(cid))
	var saved_id := str(data.get("candle_id", "ember"))
	candle_id = saved_id if owned_candles.has(saved_id) else "ember"
	var saved_stages: Array = data.get("owned_stages", ["parlour"])
	owned_stages = ["parlour"]
	for sid in saved_stages:
		if _stage_by_id(str(sid))["id"] == str(sid) and not owned_stages.has(str(sid)):
			owned_stages.append(str(sid))
	var saved_stage_id := str(data.get("stage_id", "parlour"))
	stage_id = saved_stage_id if owned_stages.has(saved_stage_id) else "parlour"
	rebirths = maxi(0, int(data.get("rebirths", 0)))


func _save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"meta_total": meta_total, "owned_candles": owned_candles, "candle_id": candle_id, "owned_stages": owned_stages, "stage_id": stage_id, "rebirths": rebirths}))
	f.close()


func _candle_by_id(id: String) -> Dictionary:
	for c in CANDLES:
		if c["id"] == id:
			return c
	return CANDLES[0]


func _stage_by_id(id: String) -> Dictionary:
	for s in STAGES:
		if s["id"] == id:
			return s
	return STAGES[0]


func _apply_stage() -> void:
	var s := _stage_by_id(stage_id)
	stage_drain = float(s["drain"])
	stage_ghost_speed = float(s["ghost_speed"])
	stage_score = float(s["score"])
	stage_wick_bonus = float(s["wick_bonus"])
	stage_flare = float(s["flare"])
	stage_spawn_rate = float(s["spawn_rate"])
	pal_bg = s["bg"]
	pal_grid = s["grid"]
	pal_border = s["border"]
	pal_glow = s["glow"]
	pal_wick = s["wick"]


func _apply_candle() -> void:
	var c := _candle_by_id(candle_id)
	base_drain = float(c["drain"])
	base_speed = float(c["speed"])
	base_flare = float(c["flare"])
	base_cost = float(c["cost_mult"])
	base_score = float(c["score"])
	base_pickup = float(c["pickup"])
	base_wick_bonus = float(c["wick_bonus"])
	base_cooldown = float(c["cooldown"])


func _add_score(points: int) -> void:
	score += int(round(points * base_score * stage_score))


func _ash_mult() -> float:
	return 1.0 + REBIRTH_ASH_STEP * rebirths


func _rebirth_cost() -> int:
	return REBIRTH_BASE_COST * int(pow(2.0, rebirths))


func _do_rebirth() -> void:
	if meta_total < _rebirth_cost():
		return
	meta_total = 0
	owned_candles = ["ember"]
	candle_id = "ember"
	owned_stages = ["parlour"]
	stage_id = "parlour"
	rebirths += 1
	_save_game()


func _reset() -> void:
	state = "playing"
	elapsed = 0.0
	score = 0
	light = 100.0
	player = Vector2(480, 270)
	ghosts.clear()
	wicks.clear()
	spawn_ghost_timer = 2.0
	spawn_wick_timer = 1.0
	ghost_speed = 95.0
	flare_timer = 0.0
	flare_fx = 0.0
	flare_pos = Vector2.ZERO
	up_flare_mult = 1.0
	up_max_wick = 100.0
	up_speed_mult = 1.0
	up_drain_mult = 1.0
	up_cost_mult = 1.0
	up_pickup_mult = 1.0
	up_wick_bonus = 0.0
	up_cooldown_mult = 1.0
	_apply_candle()
	_apply_stage()
	next_draft_score = DRAFT_EVERY
	draft_count = 0
	draft_cards.clear()
	draft_lock = 0.0
	objects.clear()
	projectiles.clear()
	powerups.clear()
	held_obj = {}
	spawn_object_timer = 5.0
	spawn_powerup_timer = rng.randf_range(POWERUP_MIN_GAP, POWERUP_MAX_GAP)
	power_timers = {"haste": 0.0, "blaze": 0.0, "chill": 0.0}
	caltrops.clear()
	caltrop_item = {}
	caltrop_charges = 0
	spawn_caltrop_timer = rng.randf_range(12.0, 20.0)
	pending_spawns.clear()
	for i in 3:
		wicks.append(_random_arena_pos(40.0))
	for i in 2:
		objects.append({"pos": _random_arena_pos_far(40.0, 70.0), "kind": OBJECT_KINDS[rng.randi_range(0, OBJECT_KINDS.size() - 1)], "phase": rng.randf_range(0.0, TAU)})
	queue_redraw()


func _random_arena_pos(pad: float) -> Vector2:
	return Vector2(
		rng.randf_range(ARENA.position.x + pad, ARENA.end.x - pad),
		rng.randf_range(ARENA.position.y + pad, ARENA.end.y - pad)
	)


func _random_arena_pos_far(pad: float, min_dist_from_player: float) -> Vector2:
	var pos := _random_arena_pos(pad)
	for attempt in 8:
		if pos.distance_to(player) >= min_dist_from_player:
			break
		pos = _random_arena_pos(pad)
	return pos


func _in_caltrops(pos: Vector2) -> bool:
	for c in caltrops:
		if pos.distance_to(c["pos"]) <= CALTROP_RADIUS:
			return true
	return false


func _place_caltrop() -> void:
	if caltrop_charges <= 0 or caltrops.size() >= 6:
		return
	caltrop_charges -= 1
	caltrops.append({"pos": player, "life": CALTROP_LIFETIME, "phase": rng.randf_range(0.0, TAU)})


func _unhandled_input(event: InputEvent) -> void:
	if state != "playing":
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		_place_caltrop()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_pos: Vector2 = event.position
		if not held_obj.is_empty():
			var dirv := click_pos - player
			if dirv.length() < 1.0:
				dirv = Vector2.RIGHT
			dirv = dirv.normalized()
			projectiles.append({"pos": player + dirv * 22.0, "vel": dirv * OBJECT_SPEED, "kind": held_obj["kind"]})
			held_obj = {}
			return
		var best := -1
		var best_d := OBJECT_CLICK_RADIUS
		for i in objects.size():
			var op: Vector2 = objects[i]["pos"]
			if player.distance_to(op) > OBJECT_REACH:
				continue
			var d := op.distance_to(click_pos)
			if d <= best_d:
				best = i
				best_d = d
		if best >= 0:
			held_obj = objects[best]
			objects.remove_at(best)


func _process(delta: float) -> void:
	flicker += delta * 18.0
	if state == "menu":
		menu_lock = maxf(0.0, menu_lock - delta)
		if menu_lock <= 0.0:
			if Input.is_key_pressed(KEY_S):
				state = "shop"
				menu_lock = 0.2
			elif Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE):
				_reset()
	elif state == "shop":
		menu_lock = maxf(0.0, menu_lock - delta)
		if Input.is_key_pressed(KEY_ESCAPE):
			state = "menu"
			menu_lock = 0.2
		elif Input.is_key_pressed(KEY_TAB) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_LEFT):
			if menu_lock <= 0.0:
				shop_tab = (shop_tab + 1) % 3
				menu_lock = 0.2
		elif menu_lock <= 0.0:
			if shop_tab == 2:
				if Input.is_key_pressed(KEY_1):
					_do_rebirth()
					menu_lock = 0.2
			else:
				var list: Array = CANDLES if shop_tab == 0 else STAGES
				for i in list.size():
					if Input.is_key_pressed(KEY_1 + i):
						if shop_tab == 0:
							_shop_pick(i)
						else:
							_shop_pick_stage(i)
						menu_lock = 0.15
						break
	elif state == "playing":
		_update_playing(delta)
	elif state == "draft":
		draft_lock -= delta
		if draft_lock <= 0.0:
			for i in 3:
				if Input.is_key_pressed(KEY_1 + i):
					_pick_draft(i)
					break
	else:
		restart_lock -= delta
		if restart_lock <= 0.0:
			if Input.is_key_pressed(KEY_R):
				_reset()
			elif Input.is_key_pressed(KEY_M):
				state = "menu"
				menu_lock = 0.3
	queue_redraw()


func _shop_pick(index: int) -> void:
	if index < 0 or index >= CANDLES.size():
		return
	var c: Dictionary = CANDLES[index]
	var cid := str(c["id"])
	if owned_candles.has(cid):
		if candle_id != cid:
			candle_id = cid
			_save_game()
		return
	var price := int(c["price"])
	if meta_total >= price:
		meta_total -= price
		owned_candles.append(cid)
		candle_id = cid
		_save_game()


func _shop_pick_stage(index: int) -> void:
	if index < 0 or index >= STAGES.size():
		return
	var s: Dictionary = STAGES[index]
	var sid := str(s["id"])
	if owned_stages.has(sid):
		if stage_id != sid:
			stage_id = sid
			_save_game()
		return
	var price := int(s["price"])
	if meta_total >= price:
		meta_total -= price
		owned_stages.append(sid)
		stage_id = sid
		_save_game()


func _roll_cards() -> Array:
	var pool: Array = CARD_POOL.duplicate()
	pool.shuffle()
	return pool.slice(0, 3)


func _pick_draft(index: int) -> void:
	if index < 0 or index >= draft_cards.size():
		return
	_apply_card(str(draft_cards[index]))
	draft_cards.clear()
	state = "playing"


func _apply_card(id: String) -> void:
	match id:
		"brighter":
			up_flare_mult *= 1.3
		"deep":
			up_max_wick += 25.0
			light = minf(up_max_wick, light + 25.0)
		"quick":
			up_speed_mult *= 1.12
		"steady":
			up_drain_mult *= 0.82
		"cheap":
			up_cost_mult *= 0.8
		"magnet":
			up_pickup_mult *= 1.8
			up_wick_bonus += 10.0
		"hotash":
			up_cooldown_mult *= 0.75


func _card_info(id: String) -> Dictionary:
	match id:
		"brighter":
			return {"name": "BRIGHTER WICK", "desc": "Flare radius\n+30%"}
		"deep":
			return {"name": "DEEP WAX", "desc": "Max wick +25\nand refill 25"}
		"quick":
			return {"name": "QUICK HANDS", "desc": "Move speed\n+12%"}
		"steady":
			return {"name": "STEADY FLAME", "desc": "Wick drains\n18% slower"}
		"cheap":
			return {"name": "CHEAP FLARE", "desc": "Flare costs\n20% less wick"}
		"magnet":
			return {"name": "WICK MAGNET", "desc": "Pickup reach x1.8\nwick gain +10"}
		"hotash":
			return {"name": "HOT ASH", "desc": "Flare cooldown\n25% faster"}
	return {"name": "?", "desc": ""}


func _update_playing(delta: float) -> void:
	if score >= next_draft_score:
		draft_count += 1
		next_draft_score += DRAFT_EVERY + DRAFT_STEP * draft_count
		draft_cards = _roll_cards()
		draft_lock = 0.35
		state = "draft"
		return

	elapsed += delta
	for pk in power_timers.keys():
		power_timers[pk] = maxf(0.0, float(power_timers[pk]) - delta)

	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if dir.length() > 0.0:
		dir = dir.normalized()
	var speed_mult := base_speed * up_speed_mult * (HASTE_MULT if float(power_timers["haste"]) > 0.0 else 1.0)
	player += dir * PLAYER_SPEED * speed_mult * delta
	player.x = clampf(player.x, ARENA.position.x + PLAYER_RADIUS, ARENA.end.x - PLAYER_RADIUS)
	player.y = clampf(player.y, ARENA.position.y + PLAYER_RADIUS, ARENA.end.y - PLAYER_RADIUS)

	var flare_cost := FLARE_COST * base_cost * up_cost_mult
	if float(power_timers["blaze"]) > 0.0:
		flare_cost = 0.0
	flare_timer = maxf(0.0, flare_timer - delta)
	flare_fx = maxf(0.0, flare_fx - delta)
	if Input.is_key_pressed(KEY_SPACE) and flare_timer <= 0.0 and light > flare_cost:
		flare_timer = FLARE_COOLDOWN * base_cooldown * up_cooldown_mult
		flare_fx = 0.3
		flare_pos = player
		light -= flare_cost
		var kept_ghosts: Array = []
		for g in ghosts:
			if g["pos"].distance_to(player) <= FLARE_RADIUS * base_flare * stage_flare * up_flare_mult:
				_add_score(75 if g["kind"] == "shade" else 50)
			else:
				kept_ghosts.append(g)
		ghosts = kept_ghosts

	light = maxf(0.0, light - WICK_DRAIN * base_drain * stage_drain * up_drain_mult * delta)
	if light <= 0.0:
		_end_game()
		return

	spawn_wick_timer -= delta
	if spawn_wick_timer <= 0.0:
		spawn_wick_timer = rng.randf_range(1.2, 2.2)
		if wicks.size() < 6:
			wicks.append(_random_arena_pos(40.0))
	var kept_wicks: Array = []
	for w in wicks:
		if player.distance_to(w) < PLAYER_RADIUS + 10.0 * base_pickup * up_pickup_mult:
			light = minf(up_max_wick, light + WICK_PICKUP + base_wick_bonus + stage_wick_bonus + up_wick_bonus)
			_add_score(25)
		else:
			kept_wicks.append(w)
	wicks = kept_wicks

	# Throwable clutter spawns on the floor around the room.
	spawn_object_timer -= delta
	if spawn_object_timer <= 0.0:
		spawn_object_timer = rng.randf_range(6.0, 11.0)
		if objects.size() < OBJECT_MAX:
			objects.append({
				"pos": _random_arena_pos_far(40.0, 70.0),
				"kind": OBJECT_KINDS[rng.randi_range(0, OBJECT_KINDS.size() - 1)],
				"phase": rng.randf_range(0.0, TAU),
			})

	# Rare temporary powerups: spawn, tick lifetime, pick up on touch.
	spawn_powerup_timer -= delta
	if spawn_powerup_timer <= 0.0:
		spawn_powerup_timer = rng.randf_range(POWERUP_MIN_GAP, POWERUP_MAX_GAP)
		if powerups.size() < POWERUP_MAX:
			powerups.append({
				"pos": _random_arena_pos_far(60.0, 110.0),
				"kind": POWERUP_KINDS[rng.randi_range(0, POWERUP_KINDS.size() - 1)],
				"life": POWERUP_LIFETIME,
				"phase": rng.randf_range(0.0, TAU),
			})
	var kept_powerups: Array = []
	for pu in powerups:
		pu["life"] = float(pu["life"]) - delta
		if pu["pos"].distance_to(player) <= PLAYER_RADIUS + 16.0:
			match str(pu["kind"]):
				"haste":
					power_timers["haste"] = HASTE_TIME
				"blaze":
					power_timers["blaze"] = BLAZE_TIME
				"chill":
					power_timers["chill"] = CHILL_TIME
			_add_score(20)
		elif float(pu["life"]) > 0.0:
			kept_powerups.append(pu)
	powerups = kept_powerups

	# Caltrops: temporary patches on the floor, plus the charge pickup that spawns.
	var kept_caltrops: Array = []
	for c in caltrops:
		c["life"] = float(c["life"]) - delta
		if float(c["life"]) > 0.0:
			kept_caltrops.append(c)
	caltrops = kept_caltrops
	spawn_caltrop_timer -= delta
	if spawn_caltrop_timer <= 0.0:
		spawn_caltrop_timer = rng.randf_range(CALTROP_ITEM_MIN_GAP, CALTROP_ITEM_MAX_GAP)
		if caltrop_item.is_empty():
			caltrop_item = {"pos": _random_arena_pos_far(50.0, 90.0), "life": CALTROP_ITEM_LIFETIME, "phase": rng.randf_range(0.0, TAU)}
	if not caltrop_item.is_empty():
		caltrop_item["life"] = float(caltrop_item["life"]) - delta
		if caltrop_item["pos"].distance_to(player) <= PLAYER_RADIUS + 18.0:
			caltrop_charges = mini(CALTROP_MAX_CHARGES, caltrop_charges + CALTROP_CHARGES_PER_PICKUP)
			_add_score(10)
			caltrop_item = {}
		elif float(caltrop_item["life"]) <= 0.0:
			caltrop_item = {}

	# Thrown clutter flies straight and shatters on the first enemy it touches.
	var kept_proj: Array = []
	for pr in projectiles:
		pr["pos"] = pr["pos"] + pr["vel"] * delta
		var hit := false
		var kept_ghosts_hit: Array = []
		for g in ghosts:
			if not hit and pr["pos"].distance_to(g["pos"]) <= OBJECT_HIT_RADIUS:
				hit = true
				_add_score(50)
			else:
				kept_ghosts_hit.append(g)
		if hit:
			ghosts = kept_ghosts_hit
		elif ARENA.grow(16.0).has_point(pr["pos"]):
			kept_proj.append(pr)
	projectiles = kept_proj

	spawn_ghost_timer -= delta
	if spawn_ghost_timer <= 0.0:
		spawn_ghost_timer = maxf(0.9, 2.6 - elapsed * 0.02) / stage_spawn_rate
		ghost_speed = minf(190.0, (95.0 + elapsed * 1.1) * stage_ghost_speed)
		var pos := _random_arena_pos(0.0)
		match rng.randi_range(0, 3):
			0:
				pos = Vector2(ARENA.position.x, rng.randf_range(ARENA.position.y, ARENA.end.y))
			1:
				pos = Vector2(ARENA.end.x, rng.randf_range(ARENA.position.y, ARENA.end.y))
			2:
				pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.position.y)
			_:
				pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.end.y)
		var spawn_kind := "ghost"
		if elapsed >= SHADE_UNLOCK and rng.randf() < SHADE_CHANCE:
			spawn_kind = "shade"
		if elapsed >= MITE_UNLOCK and rng.randf() < MITE_CHANCE:
			spawn_kind = "mite"
		# Queue it behind a 3s danger-zone warning instead of dropping it in instantly.
		pending_spawns.append({
			"pos": pos, "kind": spawn_kind, "speed": ghost_speed,
			"t": SPAWN_WARN_TIME, "phase": rng.randf_range(0.0, TAU),
		})

	# Tick warning zones; when one expires the enemy actually spawns.
	var kept_pending: Array = []
	for ps in pending_spawns:
		ps["t"] = float(ps["t"]) - delta
		if float(ps["t"]) <= 0.0:
			_spawn_enemy(ps["pos"], str(ps["kind"]), float(ps["speed"]))
		else:
			kept_pending.append(ps)
	pending_spawns = kept_pending

	var chill_mult := CHILL_MULT if float(power_timers["chill"]) > 0.0 else 1.0
	var kept_enemies: Array = []
	var mite_drain := 0.0
	for g in ghosts:
		if g["kind"] == "mite" and bool(g.get("attached", false)):
			g["orbit"] = float(g.get("orbit", 0.0)) + delta * 2.5
			g["phase"] = float(g["phase"]) + delta * 4.0
			# Keep the stored position on the orbit so flare, clutter and caltrops see it where it is drawn.
			g["pos"] = player + Vector2(cos(float(g["orbit"])), sin(float(g["orbit"]))) * MITE_ORBIT_RADIUS
			mite_drain += MITE_DRAIN
			kept_enemies.append(g)
			continue
		var slow := chill_mult
		if _in_caltrops(g["pos"]):
			slow *= CALTROP_SLOW
		var to_player: Vector2 = player - g["pos"]
		var to_player_norm := to_player.normalized() if to_player.length() > 0.001 else Vector2.ZERO
		if g["kind"] == "shade":
			if float(g["dash_left"]) > 0.0:
				g["pos"] = g["pos"] + g["dash_dir"] * float(g["speed"]) * SHADE_DASH_MULT * slow * delta
				g["dash_left"] = float(g["dash_left"]) - delta
				if float(g["dash_left"]) <= 0.0:
					g["dash_cd"] = SHADE_DASH_CD
			else:
				g["pos"] = g["pos"] + to_player_norm * float(g["speed"]) * SHADE_CHASE_MULT * slow * delta
				g["dash_cd"] = float(g["dash_cd"]) - delta
				if float(g["dash_cd"]) <= 0.0:
					g["dash_dir"] = to_player_norm
					g["dash_left"] = SHADE_DASH_TIME
			g["pos"] = Vector2(
				clampf(g["pos"].x, ARENA.position.x, ARENA.end.x),
				clampf(g["pos"].y, ARENA.position.y, ARENA.end.y)
			)
		elif g["kind"] == "mite":
			g["pos"] = g["pos"] + to_player_norm * float(g["speed"]) * MITE_SPEED_MULT * slow * delta
			g["pos"] = Vector2(
				clampf(g["pos"].x, ARENA.position.x, ARENA.end.x),
				clampf(g["pos"].y, ARENA.position.y, ARENA.end.y)
			)
		elif to_player.length() > 0.001:
			g["pos"] = g["pos"] + to_player_norm * float(g["speed"]) * slow * delta
		g["phase"] = float(g["phase"]) + delta * 4.0

		if _in_caltrops(g["pos"]):
			g["caltrop_t"] = float(g.get("caltrop_t", 0.0)) + delta
			if float(g["caltrop_t"]) >= CALTROP_KILL_TIME:
				_add_score(50)
				continue
		else:
			g["caltrop_t"] = 0.0

		if g["pos"].distance_to(player) < PLAYER_RADIUS + 12.0:
			if g["kind"] == "mite":
				g["attached"] = true
				g["orbit"] = rng.randf_range(0.0, TAU)
				kept_enemies.append(g)
			else:
				_end_game()
				return
			continue
		kept_enemies.append(g)
	ghosts = kept_enemies
	if mite_drain > 0.0:
		light = maxf(0.0, light - mite_drain * delta)
		if light <= 0.0:
			_end_game()
			return


func _spawn_enemy(pos: Vector2, kind: String, speed: float) -> void:
	if kind == "shade":
		ghosts.append({
			"kind": "shade", "pos": pos, "phase": rng.randf_range(0.0, TAU), "speed": speed,
			"dash_cd": rng.randf_range(0.8, 1.6), "dash_left": 0.0, "dash_dir": Vector2.ZERO,
		})
	elif kind == "mite":
		ghosts.append({
			"kind": "mite", "pos": pos, "phase": rng.randf_range(0.0, TAU), "speed": speed,
			"attached": false, "orbit": 0.0, "caltrop_t": 0.0,
		})
	else:
		ghosts.append({"kind": "ghost", "pos": pos, "phase": rng.randf_range(0.0, TAU), "speed": speed})


func _end_game() -> void:
	state = "over"
	restart_lock = 0.3
	last_bank = int(round(score * _ash_mult()))
	meta_total += last_bank
	_save_game()
	queue_redraw()


func _candle_look() -> Dictionary:
	return CANDLE_LOOKS.get(candle_id, CANDLE_LOOKS["ember"])


func _draw_player(fh: float) -> void:
	var look := _candle_look()
	var bw := float(look["w"])
	var bh := float(look["h"])
	var top_y := 20.0 - bh
	var body: Color = look["body"]
	var trim: Color = look["trim"]
	var outer: Color = look["outer"]
	var inner: Color = look["inner"]
	draw_rect(Rect2(player + Vector2(-bw * 0.5, top_y), Vector2(bw, bh)), body)
	match candle_id:
		"tallow":
			# squat candle with wax drips down the sides
			draw_circle(player + Vector2(-bw * 0.5 + 2.0, top_y + 3.0), 4.0, body)
			draw_circle(player + Vector2(bw * 0.5 - 2.0, top_y + 5.0), 3.0, body)
			draw_circle(player + Vector2(bw * 0.5 - 6.0, top_y + 1.0), 3.5, body)
		"beeswax":
			# gold body with a bright stripe and band
			draw_rect(Rect2(player + Vector2(-bw * 0.5 + 2.0, top_y + 2.0), Vector2(3.0, bh - 4.0)), trim)
			draw_line(player + Vector2(-bw * 0.5, top_y + bh * 0.5), player + Vector2(bw * 0.5, top_y + bh * 0.5), trim, 1.5)
		"vigil":
			# tall crimson candle with two gold bands
			draw_rect(Rect2(player + Vector2(-bw * 0.5, top_y + 5.0), Vector2(bw, 3.0)), trim)
			draw_rect(Rect2(player + Vector2(-bw * 0.5, top_y + bh - 7.0), Vector2(bw, 3.0)), trim)
		"hollow":
			# narrow grey candle with a dark hollow slot and pale outline
			draw_rect(Rect2(player + Vector2(-1.5, top_y + 4.0), Vector2(3.0, bh - 8.0)), Color(0.05, 0.05, 0.08))
			draw_rect(Rect2(player + Vector2(-bw * 0.5, top_y), Vector2(bw, bh)), trim, false, 1.0)
		"blacklight":
			# dark violet candle with a shimmering halo and sparkles
			draw_circle(player + Vector2(0, top_y - 10.0), 22.0 + 3.0 * sin(flicker * 1.3), Color(outer.r, outer.g, outer.b, 0.18))
			draw_circle(player + Vector2(-bw * 0.5 + 4.0, top_y + 8.0), 1.5, trim)
			draw_circle(player + Vector2(bw * 0.5 - 4.0, top_y + 16.0), 1.5, trim)
		_:
			pass
	draw_line(player + Vector2(0, top_y), player + Vector2(0, top_y - 6.0), look["wick"], 3.0)
	var fscale := float(look["fscale"])
	draw_circle(player + Vector2(0, top_y - 10.0), fh * 0.55 * fscale, outer)
	draw_circle(player + Vector2(0, top_y - 12.0), fh * 0.32 * fscale, inner)


func _draw_clutter(pos: Vector2, kind: String, bob: float) -> void:
	match kind:
		"bottle":
			draw_rect(Rect2(pos + Vector2(-5, -8 + bob), Vector2(10, 18)), Color(0.45, 0.85, 0.6, 0.95))
			draw_rect(Rect2(pos + Vector2(-2, -14 + bob), Vector2(4, 7)), Color(0.45, 0.85, 0.6, 0.95))
			draw_rect(Rect2(pos + Vector2(-2, -17 + bob), Vector2(4, 4)), Color(0.85, 0.7, 0.4, 0.95))
		"book":
			draw_rect(Rect2(pos + Vector2(-9, -7 + bob), Vector2(18, 14)), Color(0.7, 0.4, 0.28, 0.95))
			draw_line(pos + Vector2(-6, -7 + bob), pos + Vector2(-6, 7 + bob), Color(0.95, 0.85, 0.6, 0.8), 2.0)
		_:
			draw_circle(pos + Vector2(0, -2 + bob), 8.0, Color(0.95, 0.82, 0.4, 0.95))
			draw_rect(Rect2(pos + Vector2(-2, 4 + bob), Vector2(4, 8)), Color(0.95, 0.82, 0.4, 0.95))
			draw_line(pos + Vector2(-7, 13 + bob), pos + Vector2(7, 13 + bob), Color(0.95, 0.82, 0.4, 0.95), 3.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 540)), pal_bg)

	var grid_col := pal_grid
	var gx := ARENA.position.x
	while gx <= ARENA.end.x:
		draw_line(Vector2(gx, ARENA.position.y), Vector2(gx, ARENA.end.y), grid_col, 1.0)
		gx += 36.0
	var gy := ARENA.position.y
	while gy <= ARENA.end.y:
		draw_line(Vector2(ARENA.position.x, gy), Vector2(ARENA.end.x, gy), grid_col, 1.0)
		gy += 36.0
	draw_rect(ARENA, pal_border, false, 3.0)

	# Caltrop patches sit on the floor under everything else and fade as they expire.
	for c in caltrops:
		var cp: Vector2 = c["pos"]
		var c_life := clampf(float(c["life"]) / CALTROP_LIFETIME, 0.0, 1.0)
		var c_fade := 0.3 + 0.7 * c_life
		var c_phase := float(c["phase"])
		draw_circle(cp, CALTROP_RADIUS, Color(0.55, 0.5, 0.62, 0.16 * c_fade))
		draw_arc(cp, CALTROP_RADIUS, 0.0, TAU, 36, Color(0.8, 0.76, 0.95, 0.55 * c_fade), 2.0)
		for si in 10:
			var sang := float(si) * TAU / 10.0 + c_phase
			var sr := CALTROP_RADIUS * (0.3 + 0.55 * fposmod(float(si) * 0.618 + c_phase, 1.0))
			var sp := cp + Vector2(cos(sang), sin(sang)) * sr
			draw_line(sp + Vector2(-4, 4), sp + Vector2(0, -5), Color(0.86, 0.84, 0.98, 0.85 * c_fade), 2.0)
			draw_line(sp + Vector2(0, -5), sp + Vector2(4, 4), Color(0.86, 0.84, 0.98, 0.85 * c_fade), 2.0)

	# Danger zones: transparent marker + arrow pointing at where an enemy is about to spawn.
	var arena_center := ARENA.get_center()
	for ps in pending_spawns:
		var spp: Vector2 = ps["pos"]
		var sk := str(ps["kind"])
		var sp_col: Color = SPAWN_WARN_COLORS.get(sk, Color(1.0, 0.5, 0.5))
		var sp_frac := clampf(float(ps["t"]) / SPAWN_WARN_TIME, 0.0, 1.0)
		var sp_grow := 1.0 - sp_frac
		var sp_pulse := 0.45 + 0.3 * sin(flicker * 0.9 + float(ps["phase"]))
		draw_circle(spp, SPAWN_WARN_RADIUS, Color(sp_col.r, sp_col.g, sp_col.b, 0.10 + 0.12 * sp_grow))
		draw_arc(spp, SPAWN_WARN_RADIUS, 0.0, TAU, 28, Color(sp_col.r, sp_col.g, sp_col.b, sp_pulse), 2.0)
		draw_arc(spp, SPAWN_WARN_RADIUS * (1.05 - 0.75 * sp_grow), 0.0, TAU, 24, Color(sp_col.r, sp_col.g, sp_col.b, 0.6 * sp_pulse), 1.5)
		draw_line(spp + Vector2(-7, 0), spp + Vector2(7, 0), Color(sp_col.r, sp_col.g, sp_col.b, 0.7 * sp_pulse), 2.0)
		draw_line(spp + Vector2(0, -7), spp + Vector2(0, 7), Color(sp_col.r, sp_col.g, sp_col.b, 0.7 * sp_pulse), 2.0)
		var out_v := spp - arena_center
		var out_dir := out_v.normalized() if out_v.length() > 0.001 else Vector2.RIGHT
		var out_perp := Vector2(-out_dir.y, out_dir.x)
		var arrow_tip := spp - out_dir * 8.0
		var arrow_base := spp - out_dir * 46.0
		var arrow_col := Color(sp_col.r, sp_col.g, sp_col.b, 0.4 + 0.35 * sp_pulse)
		draw_line(arrow_base, arrow_tip, arrow_col, 4.0)
		draw_colored_polygon(PackedVector2Array([
			arrow_tip,
			arrow_base + out_perp * 10.0,
			arrow_base - out_perp * 10.0,
		]), arrow_col)

	if flare_fx > 0.0:
		var ft := 1.0 - flare_fx / 0.3
		draw_arc(flare_pos, 20.0 + ft * FLARE_RADIUS * base_flare * stage_flare * up_flare_mult, 0.0, TAU, 64, Color(1.0, 0.85, 0.45, 0.7 * (1.0 - ft)), 5.0)

	var breathe := 0.22 + 0.08 * sin(flicker)
	# Candle light takes the equipped candle's flame colour so each variant reads at a glance.
	var glow_col: Color = _candle_look()["outer"]
	draw_circle(player, 130.0 + 10.0 * sin(flicker * 0.7), Color(glow_col.r, glow_col.g, glow_col.b, 0.06))
	draw_circle(player, 90.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.08 + breathe * 0.2))

	for w in wicks:
		var p: Vector2 = w
		var pulse := 2.0 * sin(elapsed * 5.0 + p.x * 0.05)
		draw_circle(p, 7.0 + pulse * 0.4, Color(1.0, 0.85, 0.35, 0.95))
		draw_line(p + Vector2(0, -6), p + Vector2(0, 6), Color(pal_wick.r, pal_wick.g, pal_wick.b, 0.9), 2.0)

	for pu in powerups:
		var pp: Vector2 = pu["pos"]
		var pphase := float(pu["phase"])
		var pfloat := sin(flicker * 0.3 + pphase) * 2.0
		var pk := str(pu["kind"])
		var pcol := Color(0.95, 0.45, 0.75)
		if pk == "blaze":
			pcol = Color(1.0, 0.6, 0.2)
		elif pk == "chill":
			pcol = Color(0.45, 0.85, 1.0)
		var blink := 0.55 + 0.45 * sin(elapsed * 6.0 + pphase)
		draw_circle(pp + Vector2(0, pfloat), 16.0 + 2.0 * sin(elapsed * 4.0 + pphase), Color(pcol.r, pcol.g, pcol.b, 0.22))
		draw_circle(pp + Vector2(0, pfloat), 9.0, Color(pcol.r, pcol.g, pcol.b, 0.95 * blink))
		draw_arc(pp + Vector2(0, pfloat), 14.0, 0.0, TAU, 20, Color(pcol.r, pcol.g, pcol.b, 0.7), 2.0)
		var life_frac := clampf(float(pu["life"]) / POWERUP_LIFETIME, 0.0, 1.0)
		draw_line(pp + Vector2(-12, 22 + pfloat), pp + Vector2(-12 + 24.0 * life_frac, 22 + pfloat), Color(pcol.r, pcol.g, pcol.b, 0.85), 2.0)

	if not caltrop_item.is_empty():
		var cip: Vector2 = caltrop_item["pos"]
		var cifloat := sin(flicker * 0.25 + float(caltrop_item["phase"])) * 2.0
		var ci_life := clampf(float(caltrop_item["life"]) / CALTROP_ITEM_LIFETIME, 0.0, 1.0)
		var ci_blink := 0.6 + 0.4 * sin(elapsed * 5.0 + float(caltrop_item["phase"]))
		draw_circle(cip + Vector2(0, cifloat), 17.0, Color(0.72, 0.68, 0.95, 0.18))
		draw_arc(cip + Vector2(0, cifloat), 15.0, 0.0, TAU, 20, Color(0.82, 0.8, 1.0, 0.75 * ci_blink), 2.0)
		# three little spikes = three charges in the pickup
		for si in 3:
			var sang := -PI * 0.5 + float(si - 1) * 0.9
			var tip := cip + Vector2(cos(sang), sin(sang)) * 8.0 + Vector2(0, cifloat)
			draw_line(tip + Vector2(-4, 4), tip, Color(0.9, 0.88, 1.0, 0.95), 2.5)
			draw_line(tip + Vector2(4, 4), tip, Color(0.9, 0.88, 1.0, 0.95), 2.5)
		draw_line(cip + Vector2(-12, 24 + cifloat), cip + Vector2(-12 + 24.0 * ci_life, 24 + cifloat), Color(0.82, 0.8, 1.0, 0.85), 2.0)

	for o in objects:
		var op: Vector2 = o["pos"]
		var obob := sin(elapsed * 2.0 + float(o["phase"])) * 1.5
		if player.distance_to(op) <= OBJECT_REACH:
			draw_arc(op + Vector2(0, obob), 21.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.6, 0.55), 1.5)
		_draw_clutter(op, str(o["kind"]), obob)

	for pr in projectiles:
		var prp: Vector2 = pr["pos"]
		draw_line(prp, prp - pr["vel"].normalized() * 16.0, Color(1.0, 0.95, 0.8, 0.45), 4.0)
		draw_circle(prp, 8.0, Color(0.98, 0.9, 0.7, 0.98))

	for g in ghosts:
		if g["kind"] == "mite":
			var mite_bob := sin(float(g["phase"])) * 1.5
			if bool(g.get("attached", false)):
				var mpos := player + Vector2(cos(float(g["orbit"])), sin(float(g["orbit"]))) * MITE_ORBIT_RADIUS
				var mpulse := 0.5 + 0.5 * sin(flicker * 1.4)
				draw_line(player, mpos, Color(0.72, 0.3, 0.85, 0.35 + 0.35 * mpulse), 2.0)
				draw_circle(mpos, 5.0 + 2.0 * mpulse, Color(0.9, 0.4, 0.62, 0.22))
				draw_circle(mpos, 4.6, Color(0.5, 0.2, 0.62, 0.95))
				draw_circle(mpos + Vector2(-1.5, -1.0), 1.1, Color(1.0, 0.9, 0.6))
				draw_circle(mpos + Vector2(1.5, -1.0), 1.1, Color(1.0, 0.9, 0.6))
				for li in 4:
					var la := float(li) * PI * 0.5 + sin(flicker * 1.2) * 0.3
					draw_line(mpos, mpos + Vector2(cos(la), sin(la)) * 6.5, Color(0.42, 0.18, 0.5, 0.85), 1.5)
			else:
				var mp: Vector2 = g["pos"]
				var mwig := sin(flicker * 0.9 + float(g["phase"])) * 0.4
				for li in 4:
					var la := float(li) * PI * 0.5 + PI * 0.25 + mwig
					draw_line(mp, mp + Vector2(cos(la), sin(la)) * 8.0, Color(0.38, 0.16, 0.46, 0.9), 2.0)
				draw_circle(mp + Vector2(0, mite_bob), 6.5, Color(0.48, 0.22, 0.6, 0.96))
				draw_circle(mp + Vector2(-2.0, -1.5 + mite_bob), 1.5, Color(1.0, 0.88, 0.55))
				draw_circle(mp + Vector2(2.0, -1.5 + mite_bob), 1.5, Color(1.0, 0.88, 0.55))
			continue
		var gp: Vector2 = g["pos"]
		var bob := sin(float(g["phase"])) * 3.0
		if g["kind"] == "shade":
			var winding := float(g["dash_left"]) <= 0.0 and float(g["dash_cd"]) <= SHADE_WINDUP
			var body_col := Color(0.78, 0.22, 0.36, 0.92)
			var eye_col := Color(1.0, 0.85, 0.45)
			if winding:
				body_col = Color(1.0, 0.45, 0.45, 0.95 + 0.05 * sin(flicker * 6.0))
			if float(g["dash_left"]) > 0.0:
				draw_line(gp, gp - g["dash_dir"] * 36.0, Color(0.9, 0.3, 0.4, 0.55), 14.0)
			if winding:
				draw_arc(gp, 26.0, 0.0, TAU, 24, Color(1.0, 0.5, 0.45, 0.8), 2.0)
			draw_circle(gp + Vector2(0, bob + 4), 15.0, body_col)
			draw_circle(gp + Vector2(0, -16 + bob), 12.0, body_col)
			draw_circle(gp + Vector2(-5, -16 + bob), 3.0, eye_col)
			draw_circle(gp + Vector2(5, -16 + bob), 3.0, eye_col)
		else:
			draw_circle(gp + Vector2(0, bob), 17.0, Color(0.82, 0.88, 1.0, 0.85))
			draw_circle(gp + Vector2(0, -14 + bob), 12.0, Color(0.82, 0.88, 1.0, 0.85))
			draw_circle(gp + Vector2(-5, -12 + bob), 2.5, Color(0.1, 0.05, 0.2))
			draw_circle(gp + Vector2(5, -12 + bob), 2.5, Color(0.1, 0.05, 0.2))

	var fh := 14.0 + 3.0 * sin(flicker) + randf_range(-1.0, 1.0)
	_draw_player(fh)
	if not held_obj.is_empty():
		_draw_clutter(player + Vector2(20, -26), str(held_obj["kind"]), 0.0)

	var font := ThemeDB.fallback_font
	# In-game HUD tints from the active level's palette; menu/shop/game over keep their own colours.
	var ui_primary := pal_glow
	var ui_secondary := pal_wick
	var ui_dim := pal_border.lerp(Color(0.55, 0.57, 0.72), 0.5)
	# Readout is against the base 100 so DEEP WAX visibly pushes it past 100%.
	var pct := int(round(light))
	draw_string(font, Vector2(48, 34), "WICK  %d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ui_primary)
	draw_string(font, Vector2(560, 34), "ASH  %d" % meta_total, HORIZONTAL_ALIGNMENT_RIGHT, 100, 20, Color(ui_primary.r, ui_primary.g, ui_primary.b, 0.92))
	draw_string(font, Vector2(700, 34), "SCORE  %d   TIME  %.1f" % [score, elapsed], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ui_secondary)
	var shown_flare_cost := int(round(FLARE_COST * base_cost * up_cost_mult))
	if float(power_timers["blaze"]) > 0.0:
		shown_flare_cost = 0
	draw_string(font, Vector2(48, 522), "WASD move   SPACE flare (costs %d%% wick)" % shown_flare_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ui_dim)
	draw_string(font, Vector2(48, 506), "walk near clutter, click to grab, click again to fling", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ui_dim.r, ui_dim.g, ui_dim.b, 0.8))
	if caltrop_charges > 0:
		draw_string(font, Vector2(560, 506), "CALTROPS x%d  [C] place" % caltrop_charges, HORIZONTAL_ALIGNMENT_RIGHT, 352, 15, ui_secondary)
	var hud_parts: Array = []
	for pk in ["haste", "blaze", "chill"]:
		if float(power_timers[pk]) > 0.0:
			hud_parts.append("%s %.1fs" % [POWERUP_NAMES[pk], float(power_timers[pk])])
	if hud_parts.size() > 0:
		draw_string(font, Vector2(560, 522), "   ".join(hud_parts), HORIZONTAL_ALIGNMENT_RIGHT, 352, 16, ui_primary)

	if state == "menu":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.82))
		# A little candle mascot sitting above the title.
		draw_rect(Rect2(462, 86, 36, 54), Color(0.96, 0.93, 0.85))
		var mfh := 18.0 + 3.0 * sin(flicker * 0.5) + randf_range(-1.0, 1.0)
		draw_circle(Vector2(480, 78), mfh * 0.6, Color(1.0, 0.55, 0.12, 0.95))
		draw_circle(Vector2(480, 74), mfh * 0.34, Color(1.0, 0.92, 0.55, 0.98))
		draw_string(font, Vector2(0, 190), "WICKWOOD", HORIZONTAL_ALIGNMENT_CENTER, 960, 64, Color(1.0, 0.85, 0.5))
		draw_string(font, Vector2(0, 228), "a little candle in a haunted house", HORIZONTAL_ALIGNMENT_CENTER, 960, 20, Color(0.78, 0.74, 0.9))
		var menu_line := "candle: %s      level: %s" % [str(_candle_by_id(candle_id)["name"]), str(_stage_by_id(stage_id)["name"])]
		if rebirths > 0:
			menu_line += "      rebirths: %d  (ash x%.2f)" % [rebirths, _ash_mult()]
		draw_string(font, Vector2(0, 256), menu_line, HORIZONTAL_ALIGNMENT_CENTER, 960, 17, Color(0.9, 0.72, 0.45))
		# TOTAL ASH badge, top-right of the menu. Shows the rebirth multiplier once you have one.
		draw_rect(Rect2(744, 28, 184, 52), Color(0.12, 0.1, 0.16, 0.92))
		draw_rect(Rect2(744, 28, 184, 52), Color(0.95, 0.78, 0.4, 0.75), false, 1.5)
		var badge_label := "TOTAL ASH" if rebirths <= 0 else "TOTAL ASH  x%.2f" % _ash_mult()
		draw_string(font, Vector2(744, 47), badge_label, HORIZONTAL_ALIGNMENT_CENTER, 184, 13, Color(0.75, 0.68, 0.55))
		draw_string(font, Vector2(744, 70), "%d" % meta_total, HORIZONTAL_ALIGNMENT_CENTER, 184, 22, Color(1.0, 0.85, 0.5))
		var rows := [
			["WASD / ARROWS", "move"],
			["SPACE", "flare - burns wick, clears nearby ghosts"],
			["MOUSE", "click clutter near you, click again to fling it"],
			["C", "drop a caltrop patch - 3 charges per pickup"],
			["1  2  3", "pick an upgrade card when the draft opens"],
			["S", "shop - spend ash on candles and levels"],
			["R", "restart after your flame goes out"],
		]
		var ry := 288.0
		for row in rows:
			draw_string(font, Vector2(250, ry), row[0], HORIZONTAL_ALIGNMENT_RIGHT, 200, 17, Color(1.0, 0.85, 0.55))
			draw_string(font, Vector2(476, ry), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.85, 0.85, 0.95))
			ry += 27.0
		var pulse := 0.65 + 0.35 * sin(flicker * 0.6)
		draw_string(font, Vector2(0, 495), "press ENTER to light the candle   /   S to open the shop", HORIZONTAL_ALIGNMENT_CENTER, 960, 22, Color(1.0, 0.88, 0.55, pulse))

	if state == "shop":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.92))
		draw_string(font, Vector2(0, 46), "SHOP", HORIZONTAL_ALIGNMENT_CENTER, 960, 34, Color(1.0, 0.85, 0.5))
		draw_string(font, Vector2(40, 44), "ASH  %d" % meta_total, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.78, 0.4))
		var tab_col_0 := Color(1.0, 0.9, 0.6) if shop_tab == 0 else Color(0.5, 0.5, 0.62)
		var tab_col_1 := Color(1.0, 0.9, 0.6) if shop_tab == 1 else Color(0.5, 0.5, 0.62)
		var tab_col_2 := Color(1.0, 0.9, 0.6) if shop_tab == 2 else Color(0.5, 0.5, 0.62)
		draw_string(font, Vector2(145, 80), "CANDLES", HORIZONTAL_ALIGNMENT_CENTER, 170, 19, tab_col_0)
		draw_string(font, Vector2(395, 80), "LEVELS", HORIZONTAL_ALIGNMENT_CENTER, 170, 19, tab_col_1)
		draw_string(font, Vector2(645, 80), "REBIRTH", HORIZONTAL_ALIGNMENT_CENTER, 170, 19, tab_col_2)
		if shop_tab == 0:
			draw_line(Vector2(180, 87), Vector2(280, 87), tab_col_0, 2.0)
		elif shop_tab == 1:
			draw_line(Vector2(430, 87), Vector2(530, 87), tab_col_1, 2.0)
		else:
			draw_line(Vector2(680, 87), Vector2(780, 87), tab_col_2, 2.0)
		draw_string(font, Vector2(700, 44), "TAB / arrows to switch", HORIZONTAL_ALIGNMENT_RIGHT, 212, 13, Color(0.5, 0.5, 0.62))
		if shop_tab == 2:
			# Rebirth panel: one big button, the price, and what gets wiped / kept.
			var rcost := _rebirth_cost()
			var rmult := _ash_mult()
			var next_mult := 1.0 + REBIRTH_ASH_STEP * (rebirths + 1)
			var rready := meta_total >= rcost
			var rpanel := Rect2(110, 104, 740, 344)
			draw_rect(rpanel, Color(0.12, 0.06, 0.08, 0.92))
			draw_rect(rpanel, Color(1.0, 0.45, 0.35, 0.85 if rready else 0.4), false, 2.0 if rready else 1.0)
			draw_string(font, Vector2(110, 148), "REBIRTH  #%d" % rebirths, HORIZONTAL_ALIGNMENT_CENTER, 740, 30, Color(1.0, 0.55, 0.42))
			draw_string(font, Vector2(110, 188), "current ash bonus from runs:  x%.2f" % rmult, HORIZONTAL_ALIGNMENT_CENTER, 740, 20, Color(1.0, 0.85, 0.55))
			draw_string(font, Vector2(110, 220), "burning it all gives you x%.2f ash from then on" % next_mult, HORIZONTAL_ALIGNMENT_CENTER, 740, 18, Color(0.8, 0.78, 0.9))
			draw_string(font, Vector2(110, 274), "cost:  %d ash" % rcost, HORIZONTAL_ALIGNMENT_CENTER, 740, 28, Color(1.0, 0.9, 0.6))
			draw_string(font, Vector2(110, 306), "resets: ash, candles, levels and what's equipped (back to EMBER / DUSTY PARLOUR)", HORIZONTAL_ALIGNMENT_CENTER, 740, 15, Color(0.78, 0.62, 0.62))
			draw_string(font, Vector2(110, 330), "keeps: your ash multiplier, and each rebirth costs twice as much as the last", HORIZONTAL_ALIGNMENT_CENTER, 740, 15, Color(0.78, 0.62, 0.62))
			if rready:
				var rpulse := 0.7 + 0.3 * sin(flicker * 0.7)
				draw_rect(Rect2(330, 360, 300, 52), Color(0.6, 0.18, 0.12, 0.9))
				draw_rect(Rect2(330, 360, 300, 52), Color(1.0, 0.65, 0.45, rpulse), false, 2.0)
				draw_string(font, Vector2(330, 394), "press 1 to REBIRTH", HORIZONTAL_ALIGNMENT_CENTER, 300, 22, Color(1.0, 0.92, 0.8))
			else:
				draw_rect(Rect2(330, 360, 300, 52), Color(0.1, 0.08, 0.12, 0.9))
				draw_rect(Rect2(330, 360, 300, 52), Color(0.5, 0.42, 0.42, 0.7), false, 1.5)
				draw_string(font, Vector2(330, 392), "need %d more ash" % (rcost - meta_total), HORIZONTAL_ALIGNMENT_CENTER, 300, 18, Color(0.7, 0.66, 0.72))
			draw_string(font, Vector2(0, 505), "press 1 to REBIRTH      TAB switches tab      ESC to go back", HORIZONTAL_ALIGNMENT_CENTER, 960, 18, Color(0.65, 0.65, 0.8))
		else:
			var list: Array = CANDLES if shop_tab == 0 else STAGES
			var owned_list: Array = owned_candles if shop_tab == 0 else owned_stages
			var equipped_id: String = candle_id if shop_tab == 0 else stage_id
			for i in list.size():
				var c: Dictionary = list[i]
				var cid := str(c["id"])
				var owned := owned_list.has(cid)
				var equipped := equipped_id == cid
				var row_y := 98.0 + i * 60.0
				var row_rect := Rect2(90, row_y, 780, 54)
				if equipped:
					draw_rect(row_rect, Color(0.22, 0.18, 0.12, 0.9))
				else:
					draw_rect(row_rect, Color(0.1, 0.09, 0.15, 0.9))
				draw_rect(row_rect, Color(0.95, 0.78, 0.4, 0.9 if equipped else 0.35), false, 2.0 if equipped else 1.0)
				# Level rows show a palette swatch strip so the colour change reads before buying.
				if shop_tab == 1:
					draw_rect(Rect2(96, row_y + 7, 12, 40), c["bg"])
					draw_rect(Rect2(96, row_y + 7, 12, 40), c["border"], false, 1.5)
					draw_rect(Rect2(110, row_y + 7, 6, 40), c["glow"])
				var status := ""
				var status_col := Color(1.0, 0.85, 0.5)
				if equipped:
					status = "EQUIPPED"
					status_col = Color(0.55, 0.95, 0.7)
				elif owned:
					status = "OWNED - press %d" % (i + 1)
				elif meta_total >= int(c["price"]):
					status = "%d ash - press %d to buy" % [int(c["price"]), i + 1]
				else:
					status = "%d ash" % int(c["price"])
					status_col = Color(0.6, 0.6, 0.72)
				var text_x := 104.0 if shop_tab == 0 else 124.0
				draw_string(font, Vector2(text_x, row_y + 23), "[%d] %s" % [i + 1, str(c["name"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.92, 0.75))
				draw_string(font, Vector2(text_x, row_y + 44), str(c["desc"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.75, 0.88))
				draw_string(font, Vector2(520, row_y + 32), status, HORIZONTAL_ALIGNMENT_RIGHT, 336, 16, status_col)
			draw_string(font, Vector2(0, 505), "press 1-%d to buy or equip      TAB switches tab      ESC to go back" % list.size(), HORIZONTAL_ALIGNMENT_CENTER, 960, 18, Color(0.65, 0.65, 0.8))

	if state == "draft":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.78))
		draw_string(font, Vector2(0, 120), "PICK A CARD", HORIZONTAL_ALIGNMENT_CENTER, 960, 40, ui_primary)
		for i in draft_cards.size():
			var x := 130.0 + i * 240.0
			var card_rect := Rect2(x, 170, 220, 220)
			draw_rect(card_rect, Color(0.12, 0.11, 0.19, 0.96))
			draw_rect(card_rect, Color(0.95, 0.78, 0.4, 0.9), false, 2.0)
			var info := _card_info(str(draft_cards[i]))
			draw_string(font, Vector2(x, 212), "[%d]" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, 220, 24, ui_primary)
			draw_string(font, Vector2(x, 258), str(info["name"]), HORIZONTAL_ALIGNMENT_CENTER, 220, 20, Color(1.0, 0.92, 0.75))
			var ly := 310.0
			for ln in str(info["desc"]).split("\n"):
				draw_string(font, Vector2(x, ly), ln, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, Color(0.82, 0.82, 0.92))
				ly += 26.0
		draw_string(font, Vector2(0, 430), "press 1, 2 or 3", HORIZONTAL_ALIGNMENT_CENTER, 960, 18, ui_dim)

	if state == "over":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.72))
		draw_string(font, Vector2(0, 240), "YOUR FLAME WENT OUT", HORIZONTAL_ALIGNMENT_CENTER, 960, 44, Color(1.0, 0.8, 0.45))
		draw_string(font, Vector2(0, 292), "score %d   survived %.1f s" % [score, elapsed], HORIZONTAL_ALIGNMENT_CENTER, 960, 24, Color(0.85, 0.85, 0.95))
		var bank_line := "banked %d ash   -   total ash %d" % [last_bank, meta_total]
		if rebirths > 0:
			bank_line = "banked %d ash (x%.2f)   -   total ash %d" % [last_bank, _ash_mult(), meta_total]
		draw_string(font, Vector2(0, 330), bank_line, HORIZONTAL_ALIGNMENT_CENTER, 960, 20, Color(0.95, 0.78, 0.4))
		draw_string(font, Vector2(0, 384), "press R to light it again   /   M for main menu", HORIZONTAL_ALIGNMENT_CENTER, 960, 22, Color(0.7, 0.7, 0.85))
