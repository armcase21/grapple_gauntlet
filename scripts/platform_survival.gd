
extends Node2D
class_name PlatformSurvival

# --- match settings ---
@export var fall_y := 850.0

# --- match state ---
var players: Array[Player] = []
var eliminated: Array[Player] = []
var winner: Player = null
var match_finished := false

# --- HUD ---
var hud_label: Label
var result_label: Label


func _ready() -> void:
	# find all players registered in the shared players group
	# Player.gd adds each player to this group in _ready()
	for node in get_tree().get_nodes_in_group("players"):
		if node is Player:
			players.append(node as Player)
			
	if players.size() < 2:
		push_error("Platform Survival requires at least two players.")
		set_physics_process(false)
		return
		
	_build_hud()
	_update_hud()
	
func _physics_process(_delta: float) -> void:
	if match_finished:
		return
		
	# Check whether any surviving players have fallen off the arena.
	for p in players:
		if not is_instance_valid(p) or eliminated.has(p):
			continue
			
		if p.global_position.y > fall_y:
			_eliminate(p)
			
	# build a list of the remaining players
	var remaining: Array[Player] = []
	
	for p in players:
		if is_instance_valid(p) and not eliminated.has(p):
			remaining.append(p)
			
	# determine whether the match has ended
	if remaining.size() == 1:
		_finish_match(remaining[0])
		
	elif remaining.is_empty():
		_finish_draw()
		
	_update_hud()
	
func _eliminate(p: Player) -> void:
	if eliminated.has(p):
		return
		
	eliminated.append(p)
	
	#stop the eliminated player's movement and grappling
	p.velocity = Vector2.ZERO
	p.grapple.release()
	p.input.enabled = false
	p.is_dashing = false
	
	# clears up any temporary player collision exceptions
	p._clear_overhead_exceptions()
	
	# stops overhead detector from tracking other bodies
	p.overhead_detector.monitoring = false
	
	# remove the player from the physics simulation
	p.set_physics_process(false)
	p.set_deferred("collision_layer", 0)
	p.set_deferred("collision_mask", 0)
	
	# hide the eliminated player
	p.hide()
	
	print("%s was eliminated!" % p.name)
	
func _finish_match(winning_player: Player) -> void:
	winner = winning_player
	match_finished = true
	
	# freeze the remaining players when the match ends
	for p in players:
		if is_instance_valid(p):
			p.velocity = Vector2.ZERO
			p.grapple.release()
			p.input.enabled = false
			p.set_physics_process(false)
			
		_show_match_end("%s WINS!" % winner.name.to_upper())
	
	print("%s wins Platform Survival!" % winner.name)
	
func _finish_draw() -> void:
	match_finished = true
	
	_show_match_end("DRAW!")
	
func _unhandled_input(event: InputEvent) -> void:
	# R restarts the match after it has ended
	if match_finished:
		if event is InputEventKey:
			if event.pressed and not event.echo and event.keycode == KEY_R:
				# mark the input as handled BEFORE reloading the scene
				get_viewport().set_input_as_handled()
				# reload the current gameplay scene.
				get_tree().reload_current_scene()
				
func _build_hud() -> void:
	# create a separate UI layer so the HUD stays above the arena
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	
	# scoreboard 
	hud_label = Label.new()
	hud_label.position = Vector2(24, 24)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hud_label.add_theme_constant_override("outline_size", 5)
	ui.add_child(hud_label)
	
	# match result
	result_label = Label.new()
	result_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	
	result_label.offset_left = -300.0
	result_label.offset_top = -80.0
	result_label.offset_right = 300.0
	result_label.offset_bottom = 80.0
	
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	result_label.add_theme_font_size_override("font_size", 32)
	result_label.add_theme_color_override("font_color", Color.WHITE)
	result_label.add_theme_color_override("font_outline_color", Color.BLACK)
	result_label.add_theme_constant_override("outline_size", 6)
	
	ui.add_child(result_label)
	result_label.hide()
	
func _update_hud() -> void:
	var lines: PackedStringArray = []

	lines.append("PLATFORM SURVIVAL")
	lines.append("Last player standing wins!")
	lines.append("")
	
	for p in players:
		if eliminated.has(p):
			lines.append("%s: ELIMINATED" % p.name)
		else:
			lines.append("%s: ALIVE" % p.name)
			
	hud_label.text = "\n".join(lines)
func _show_match_end(message_text: String) -> void:
	var end_menu := get_node_or_null("MatchEndMenu") as MatchEndMenu

	if end_menu != null:
		end_menu.show_result(message_text)
	else:
		push_warning("MatchEndMenu was not found in the game scene.")
