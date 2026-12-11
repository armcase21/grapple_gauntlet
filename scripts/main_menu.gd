
extends Control

@onready var soccer_button: Button = $CenterContainer/VBoxContainer/SoccerButton
@onready var koth_button: Button = $CenterContainer/VBoxContainer/KOTHButton
@onready var test_room_button: Button = $CenterContainer/VBoxContainer/TestRoomButton
@onready var settings_button: Button = $CenterContainer/VBoxContainer/SettingsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var platform_survival_button: Button = $CenterContainer/VBoxContainer/PlatformSurvivalButton

func _ready() -> void:
	soccer_button.pressed.connect(_on_soccer_pressed)
	koth_button.pressed.connect(_on_koth_pressed)
	test_room_button.pressed.connect(_on_test_room_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	platform_survival_button.pressed.connect(_on_platform_survival_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_soccer_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	get_tree().change_scene_to_file("res://scenes/soccer_arena.tscn")

func _on_koth_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	get_tree().change_scene_to_file("res://scenes/koth_arena.tscn")

func _on_test_room_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	get_tree().change_scene_to_file("res://scenes/TestRoom.tscn")

func _on_settings_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	print("settings tomorrow")

func _on_quit_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	get_tree().quit()

func _on_platform_survival_pressed() -> void:
	$ButtonClick.play()
	await $ButtonClick.finished
	get_tree().change_scene_to_file("res://scenes/platform_survival.tscn")
