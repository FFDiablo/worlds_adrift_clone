extends Control

"""
MainMenu provides a simple user interface for starting the game,
opening the settings menu and quitting the application.  It uses
buttons contained in a VBoxContainer and connects their pressed
signals to local callbacks.  On start the game scene (Main.tscn) is
loaded and the network server is created automatically.  When
Settings is chosen the settings menu scene is loaded.  Quit will
terminate the application.
"""

onready var start_button = $VBoxContainer/StartButton
onready var settings_button = $VBoxContainer/SettingsButton
onready var quit_button = $VBoxContainer/QuitButton

func _ready() -> void:
    start_button.connect("pressed", self, "_on_start_pressed")
    settings_button.connect("pressed", self, "_on_settings_pressed")
    quit_button.connect("pressed", self, "_on_quit_pressed")

func _on_start_pressed() -> void:
    # Load the main game scene.  The NetworkManager within the scene
    # automatically starts a server in its _ready() when running as host.
    get_tree().change_scene("res://Main.tscn")

func _on_settings_pressed() -> void:
    # Navigate to the settings menu scene.
    get_tree().change_scene("res://SettingsMenu.tscn")

func _on_quit_pressed() -> void:
    get_tree().quit()