
extends CanvasLayer


const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

@onready var menu: Control = $Menu

@onready var resume_button: Button = $Menu/CenterContainer/PanelContainer/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Menu/CenterContainer/PanelContainer/VBoxContainer/RestartButton
@onready var main_menu_button: Button = $Menu/CenterContainer/PanelContainer/VBoxContainer/MainMenuButton
@onready var quit_button: Button = $Menu/CenterContainer/PanelContainer/VBoxContainer/QuitButton

func _ready() -> void:
	#  menu must continue processing even when the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	#menu renders above the game and its HUD
	layer = 100

	# make the menu adapt to the screen size
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Menu/Dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Menu/CenterContainer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# prevent clicks from reaching the game underneath the overlay
	$Menu/Dim.mouse_filter = Control.MOUSE_FILTER_STOP
	
	menu.hide()
	
	# Connect button signals.
	resume_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	main_menu_button.pressed.connect(_return_to_main_menu)
	quit_button.pressed.connect(_quit)
	
func _unhandled_input(event: InputEvent) -> void:
	# godot's default ui_cancel action is mapped to escapee
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
		
func _pause() -> void:
	menu.show()
	get_tree().paused = true
	resume_button.grab_focus()
	
func _resume() -> void:
	get_tree().paused = false
	menu.hide()
	
func _restart() -> void:
	# unpause before reloading the current gameplay scene
	get_tree().paused = false
	menu.hide()
	get_tree().reload_current_scene()
	
func _return_to_main_menu() -> void:
	# always unpause before changing scenes
	get_tree().paused = false
	menu.hide()
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
	
func _quit() -> void:
	get_tree().paused = false
	get_tree().quit()
