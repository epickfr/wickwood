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

const CARD_POOL := ["brighter", "deep", "quick", "steady", "cheap", "magnet", "hotash"]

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


func _ready() -> void:
	rng.randomize()
	_reset()
	state = "menu"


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
	next_draft_score = DRAFT_EVERY
	draft_count = 0
	draft_cards.clear()
	draft_lock = 0.0
	for i in 3:
		wicks.append(_random_arena_pos(40.0))
	queue_redraw()


func _random_arena_pos(pad: float) -> Vector2:
	return Vector2(
		rng.randf_range(ARENA.position.x + pad, ARENA.end.x - pad),
		rng.randf_range(ARENA.position.y + pad, ARENA.end.y - pad)
	)


func _process(delta: float) -> void:
	flicker += delta * 18.0
	if state == "menu":
		if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE):
			_reset()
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
		if restart_lock <= 0.0 and Input.is_key_pressed(KEY_R):
			_reset()
	queue_redraw()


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
	player += dir * PLAYER_SPEED * up_speed_mult * delta
	player.x = clampf(player.x, ARENA.position.x + PLAYER_RADIUS, ARENA.end.x - PLAYER_RADIUS)
	player.y = clampf(player.y, ARENA.position.y + PLAYER_RADIUS, ARENA.end.y - PLAYER_RADIUS)

	var flare_cost := FLARE_COST * up_cost_mult
	flare_timer = maxf(0.0, flare_timer - delta)
	flare_fx = maxf(0.0, flare_fx - delta)
	if Input.is_key_pressed(KEY_SPACE) and flare_timer <= 0.0 and light > flare_cost:
		flare_timer = FLARE_COOLDOWN * up_cooldown_mult
		flare_fx = 0.3
		flare_pos = player
		light -= flare_cost
		var kept_ghosts: Array = []
		for g in ghosts:
			if g["pos"].distance_to(player) <= FLARE_RADIUS * up_flare_mult:
				score += 75 if g["kind"] == "shade" else 50
			else:
				kept_ghosts.append(g)
		ghosts = kept_ghosts

	light = maxf(0.0, light - WICK_DRAIN * up_drain_mult * delta)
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
		if player.distance_to(w) < PLAYER_RADIUS + 10.0 * up_pickup_mult:
			light = minf(up_max_wick, light + WICK_PICKUP + up_wick_bonus)
			score += 25
		else:
			kept_wicks.append(w)
	wicks = kept_wicks

	spawn_ghost_timer -= delta
	if spawn_ghost_timer <= 0.0:
		spawn_ghost_timer = maxf(0.9, 2.6 - elapsed * 0.02)
		ghost_speed = minf(190.0, 95.0 + elapsed * 1.1)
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
		var is_shade := elapsed >= SHADE_UNLOCK and rng.randf() < SHADE_CHANCE
		if is_shade:
			ghosts.append({
				"kind": "shade", "pos": pos, "phase": rng.randf_range(0.0, TAU), "speed": ghost_speed,
				"dash_cd": rng.randf_range(0.8, 1.6), "dash_left": 0.0, "dash_dir": Vector2.ZERO,
			})
		else:
			ghosts.append({"kind": "ghost", "pos": pos, "phase": rng.randf_range(0.0, TAU), "speed": ghost_speed})

	for g in ghosts:
		var to_player: Vector2 = player - g["pos"]
		var to_player_norm := to_player.normalized() if to_player.length() > 0.001 else Vector2.ZERO
		if g["kind"] == "shade":
			if float(g["dash_left"]) > 0.0:
				g["pos"] = g["pos"] + g["dash_dir"] * float(g["speed"]) * SHADE_DASH_MULT * delta
				g["dash_left"] = float(g["dash_left"]) - delta
				if float(g["dash_left"]) <= 0.0:
					g["dash_cd"] = SHADE_DASH_CD
			else:
				g["pos"] = g["pos"] + to_player_norm * float(g["speed"]) * SHADE_CHASE_MULT * delta
				g["dash_cd"] = float(g["dash_cd"]) - delta
				if float(g["dash_cd"]) <= 0.0:
					g["dash_dir"] = to_player_norm
					g["dash_left"] = SHADE_DASH_TIME
			g["pos"] = Vector2(
				clampf(g["pos"].x, ARENA.position.x, ARENA.end.x),
				clampf(g["pos"].y, ARENA.position.y, ARENA.end.y)
			)
		elif to_player.length() > 0.001:
			g["pos"] = g["pos"] + to_player_norm * float(g["speed"]) * delta
		g["phase"] = float(g["phase"]) + delta * 4.0
		if g["pos"].distance_to(player) < PLAYER_RADIUS + 12.0:
			_end_game()
			return


func _end_game() -> void:
	state = "over"
	restart_lock = 0.3
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 540)), Color("0b0b12"))

	var grid_col := Color(0.22, 0.22, 0.32, 0.18)
	var gx := ARENA.position.x
	while gx <= ARENA.end.x:
		draw_line(Vector2(gx, ARENA.position.y), Vector2(gx, ARENA.end.y), grid_col, 1.0)
		gx += 36.0
	var gy := ARENA.position.y
	while gy <= ARENA.end.y:
		draw_line(Vector2(ARENA.position.x, gy), Vector2(ARENA.end.x, gy), grid_col, 1.0)
		gy += 36.0
	draw_rect(ARENA, Color(0.55, 0.5, 0.7, 0.8), false, 3.0)

	if flare_fx > 0.0:
		var ft := 1.0 - flare_fx / 0.3
		draw_arc(flare_pos, 20.0 + ft * FLARE_RADIUS * up_flare_mult, 0.0, TAU, 64, Color(1.0, 0.85, 0.45, 0.7 * (1.0 - ft)), 5.0)

	var breathe := 0.22 + 0.08 * sin(flicker)
	draw_circle(player, 130.0 + 10.0 * sin(flicker * 0.7), Color(1.0, 0.72, 0.3, 0.06))
	draw_circle(player, 90.0, Color(1.0, 0.72, 0.3, 0.08 + breathe * 0.2))

	for w in wicks:
		var p: Vector2 = w
		var pulse := 2.0 * sin(elapsed * 5.0 + p.x * 0.05)
		draw_circle(p, 7.0 + pulse * 0.4, Color(1.0, 0.85, 0.35, 0.95))
		draw_line(p + Vector2(0, -6), p + Vector2(0, 6), Color(0.55, 0.95, 0.85, 0.9), 2.0)

	for g in ghosts:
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

	draw_rect(Rect2(player + Vector2(-9, -6), Vector2(18, 26)), Color(0.96, 0.93, 0.85))
	draw_line(player + Vector2(0, -6), player + Vector2(0, -12), Color(0.2, 0.15, 0.1), 3.0)
	var fh := 14.0 + 3.0 * sin(flicker) + randf_range(-1.0, 1.0)
	draw_circle(player + Vector2(0, -16), fh * 0.55, Color(1.0, 0.55, 0.12, 0.95))
	draw_circle(player + Vector2(0, -18), fh * 0.32, Color(1.0, 0.92, 0.55, 0.98))

	var font := ThemeDB.fallback_font
	# Readout is against the base 100 so DEEP WAX visibly pushes it past 100%.
	var pct := int(round(light))
	draw_string(font, Vector2(48, 34), "WICK  %d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.85, 0.5))
	draw_string(font, Vector2(700, 34), "SCORE  %d   TIME  %.1f" % [score, elapsed], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.85, 0.95))
	var shown_flare_cost := int(round(FLARE_COST * up_cost_mult))
	draw_string(font, Vector2(48, 522), "WASD move   SPACE flare (costs %d%% wick)" % shown_flare_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.6, 0.75))

	if state == "menu":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.82))
		# A little candle mascot sitting above the title.
		draw_rect(Rect2(462, 86, 36, 54), Color(0.96, 0.93, 0.85))
		var mfh := 18.0 + 3.0 * sin(flicker * 0.5) + randf_range(-1.0, 1.0)
		draw_circle(Vector2(480, 78), mfh * 0.6, Color(1.0, 0.55, 0.12, 0.95))
		draw_circle(Vector2(480, 74), mfh * 0.34, Color(1.0, 0.92, 0.55, 0.98))
		draw_string(font, Vector2(0, 190), "WICKWOOD", HORIZONTAL_ALIGNMENT_CENTER, 960, 64, Color(1.0, 0.85, 0.5))
		draw_string(font, Vector2(0, 230), "a little candle in a haunted house", HORIZONTAL_ALIGNMENT_CENTER, 960, 20, Color(0.78, 0.74, 0.9))
		var rows := [
			["WASD / ARROWS", "move"],
			["SPACE", "flare - burns wick, clears nearby ghosts"],
			["1  2  3", "pick an upgrade card when the draft opens"],
			["R", "restart after your flame goes out"],
		]
		var ry := 300.0
		for row in rows:
			draw_string(font, Vector2(250, ry), row[0], HORIZONTAL_ALIGNMENT_RIGHT, 200, 20, Color(1.0, 0.85, 0.55))
			draw_string(font, Vector2(480, ry), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.85, 0.95))
			ry += 34.0
		var pulse := 0.65 + 0.35 * sin(flicker * 0.6)
		draw_string(font, Vector2(0, 480), "press ENTER to light the candle", HORIZONTAL_ALIGNMENT_CENTER, 960, 24, Color(1.0, 0.88, 0.55, pulse))

	if state == "draft":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.78))
		draw_string(font, Vector2(0, 120), "PICK A CARD", HORIZONTAL_ALIGNMENT_CENTER, 960, 40, Color(1.0, 0.85, 0.5))
		for i in draft_cards.size():
			var x := 130.0 + i * 240.0
			var card_rect := Rect2(x, 170, 220, 220)
			draw_rect(card_rect, Color(0.12, 0.11, 0.19, 0.96))
			draw_rect(card_rect, Color(0.95, 0.78, 0.4, 0.9), false, 2.0)
			var info := _card_info(str(draft_cards[i]))
			draw_string(font, Vector2(x, 212), "[%d]" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, 220, 24, Color(0.95, 0.78, 0.4))
			draw_string(font, Vector2(x, 258), str(info["name"]), HORIZONTAL_ALIGNMENT_CENTER, 220, 20, Color(1.0, 0.92, 0.75))
			var ly := 310.0
			for ln in str(info["desc"]).split("\n"):
				draw_string(font, Vector2(x, ly), ln, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, Color(0.82, 0.82, 0.92))
				ly += 26.0
		draw_string(font, Vector2(0, 430), "press 1, 2 or 3", HORIZONTAL_ALIGNMENT_CENTER, 960, 18, Color(0.65, 0.65, 0.8))

	if state == "over":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.02, 0.02, 0.05, 0.72))
		draw_string(font, Vector2(0, 240), "YOUR FLAME WENT OUT", HORIZONTAL_ALIGNMENT_CENTER, 960, 44, Color(1.0, 0.8, 0.45))
		draw_string(font, Vector2(0, 292), "score %d   survived %.1f s" % [score, elapsed], HORIZONTAL_ALIGNMENT_CENTER, 960, 24, Color(0.85, 0.85, 0.95))
		draw_string(font, Vector2(0, 340), "press R to light it again", HORIZONTAL_ALIGNMENT_CENTER, 960, 22, Color(0.7, 0.7, 0.85))
