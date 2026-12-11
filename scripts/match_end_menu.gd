
extends CanvasLayer
class_name MatchEndMenu

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

var overlay: Control
var result_label: Label

var restart_button: Button
var main_menu_button: Button

# Tracks whether the match end screen is currently visible
var is_open := false


func _ready() -> void:
	# keeps the menu active even when the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	# draw above the gameplay HUD and pause menu
	layer = 110
	
	_build_interface()
	overlay.hide()
	
func _build_interface() -> void:
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	
	#  transparent background
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 260)
	center.add_child(panel)
	
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	
	var title := Label.new()
	title.text = "MATCH OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	
	# displays the winner or draw message
	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 24)
	result_label.custom_minimum_size = Vector2(0, 50)
	column.add_child(result_label)
	
	restart_button = Button.new()
	restart_button.text = "RESTART"
	restart_button.custom_minimum_size = Vector2(300, 50)
	column.add_child(restart_button)
	
	main_menu_button = Button.new()
	main_menu_button.text = "MAIN MENU"
	main_menu_button.custom_minimum_size = Vector2(300, 50)
	column.add_child(main_menu_button)
	
	restart_button.pressed.connect(_restart)
	main_menu_button.pressed.connect(_return_to_main_menu)


# called by the game mode when a match finishes
func show_result(message: String) -> void:
	if is_open:
		return

	result_label.text = message
	is_open = true


	overlay.modulate.a = 0.0
	overlay.show()
	get_tree().paused = true

	# Animate the menu while the game is paused
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		overlay,
		"modulate:a",
		1.0,
		0.55
	)

	restart_button.grab_focus()
func _restart() -> void:
	# unpause before reloading the current game scene
	get_tree().paused = false
	get_tree().reload_current_scene()
	
func _return_to_main_menu() -> void:
	# unpause before changing scenes
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
