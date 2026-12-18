extends Node2D

@onready var icon: Sprite2D = $Icon

var score := 0
var best_score := 0
var time_left := 20.0
var jump_timer := 0.0
var game_state := "menu" # "menu", "playing", "over"
var restart_cooldown := 0.0

var score_label: Label
var time_label: Label
var center_label: Label
var play_button: Button
var bg_tween: Tween
var icon_tween: Tween

const GAME_DURATION := 20.0
const BG_COLOR := Color("#131a2a")
const TOP_MARGIN := 140.0
const EDGE_MARGIN := 95.0

func _ready() -> void:
	randomize()
	RenderingServer.set_default_clear_color(BG_COLOR)
	_build_ui()
	_show_menu()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	score_label = _make_label(40, Color.WHITE)
	score_label.position = Vector2(30, 35)
	layer.add_child(score_label)

	time_label = _make_label(40, Color("#ffd166"))
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	time_label.offset_left = -280
	time_label.offset_right = -30
	time_label.offset_top = 35
	time_label.offset_bottom = 100
	layer.add_child(time_label)

	center_label = _make_label(52, Color.WHITE)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_label.set_anchors_preset(Control.PRESET_CENTER)
	center_label.offset_left = -300
	center_label.offset_right = 300
	center_label.offset_top = -280
	center_label.offset_bottom = -110
	layer.add_child(center_label)

	play_button = Button.new()
	play_button.focus_mode = Control.FOCUS_NONE
	play_button.add_theme_font_size_override("font_size", 42)
	play_button.set_anchors_preset(Control.PRESET_CENTER)
	play_button.offset_left = -160
	play_button.offset_right = 160
	play_button.offset_top = 140
	play_button.offset_bottom = 230
	play_button.pressed.connect(_start_game)
	layer.add_child(play_button)

func _make_label(size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _show_menu() -> void:
	game_state = "menu"
	score_label.text = ""
	time_label.text = ""
	center_label.text = "TAP BOT\nBEST: %d" % best_score
	play_button.text = "PLAY"
	play_button.visible = true
	icon.visible = true
	icon.scale = Vector2(1.25, 1.25)
	icon.position = get_viewport_rect().size / 2.0

func _start_game() -> void:
	score = 0
	time_left = GAME_DURATION
	game_state = "playing"
	play_button.visible = false
	center_label.text = ""
	icon.visible = true
	_update_hud()
	_move_icon()

func _process(delta: float) -> void:
	if game_state == "over":
		if restart_cooldown > 0.0:
			restart_cooldown -= delta
			if restart_cooldown <= 0.0:
				play_button.visible = true
		return

	if game_state != "playing":
		return

	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_end_game()
		return

	jump_timer -= delta
	if jump_timer <= 0.0:
		_move_icon()

	_update_hud()

func _input(event: InputEvent) -> void:
	if game_state != "playing":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var world_pos: Vector2 = get_canvas_transform().affine_inverse() * event.position
		var hit_radius: float = 82.0 * maxf(icon.scale.x, 0.7)
		if icon.global_position.distance_to(world_pos) <= hit_radius:
			score += 1
			_flash_bg(Color("#1f3a52"))
			_move_icon()
			_update_hud()
		else:
			_flash_bg(Color("#3a1b24"))

func _move_icon() -> void:
	var vp := get_viewport_rect().size
	var min_x := EDGE_MARGIN
	var max_x := maxf(vp.x - EDGE_MARGIN, min_x + 10.0)
	var min_y := TOP_MARGIN
	var max_y := maxf(vp.y - EDGE_MARGIN, min_y + 10.0)

	icon.position = Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
	var target_scale := maxf(0.85, 1.25 - score * 0.015)
	icon.scale = Vector2(target_scale * 0.4, target_scale * 0.4)

	if icon_tween and icon_tween.is_valid():
		icon_tween.kill()
	icon_tween = create_tween()
	icon_tween.tween_property(icon, "scale", Vector2(target_scale, target_scale), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	jump_timer = maxf(0.65, 1.55 - score * 0.03)

func _flash_bg(flash_color: Color) -> void:
	if bg_tween and bg_tween.is_valid():
		bg_tween.kill()
	RenderingServer.set_default_clear_color(flash_color)
	bg_tween = create_tween()
	bg_tween.tween_method(func(c: Color): RenderingServer.set_default_clear_color(c), flash_color, BG_COLOR, 0.15)

func _update_hud() -> void:
	score_label.text = "SCORE: %d" % score
	time_label.text = "TIME: %.1f" % time_left

func _end_game() -> void:
	game_state = "over"
	_update_hud()
	if score > best_score:
		best_score = score
	center_label.text = "TIME UP!\nSCORE: %d\nBEST: %d" % [score, best_score]
	play_button.text = "PLAY AGAIN"
	play_button.visible = false
	restart_cooldown = 0.5
	icon.visible = false
