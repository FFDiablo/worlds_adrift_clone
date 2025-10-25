extends Control

"""
SettingsMenu presents a simple settings interface that allows the
player to adjust global audio volume and return to the previous
screen.  It contains a slider representing linear volume (0–1) and
a back button.  When the slider value changes the master bus volume
is updated using AudioServer.set_bus_volume_db().  The back button
returns to the MainMenu scene or unpauses the game when opened
in‑game.
"""

onready var volume_slider = $VBoxContainer/VolumeSlider
onready var back_button = $VBoxContainer/BackButton

func _ready() -> void:
    # Initialise slider to current volume.  Convert decibels back
    # into a 0–1 range.
    var db = AudioServer.get_bus_volume_db(0)
    volume_slider.value = db_to_linear(db)
    volume_slider.connect("value_changed", self, "_on_volume_changed")
    back_button.connect("pressed", self, "_on_back_pressed")

func _on_volume_changed(value: float) -> void:
    # Convert linear (0–1) to decibels and set master bus volume.  Use
    # Godot's linear2db helper to avoid log domain errors.
    var db = linear2db(value)
    AudioServer.set_bus_volume_db(0, db)

func _on_back_pressed() -> void:
    # When opened from the main menu the previous scene is the menu
    # itself, so just go back to MainMenu.  When opened in‑game the
    # current scene is still Main, so we toggle visibility rather than
    # changing scenes.
    if get_tree().current_scene.filename.ends_with("MainMenu.tscn"):
        get_tree().change_scene("res://MainMenu.tscn")
    else:
        visible = false
        get_tree().paused = false

static func db_to_linear(db: float) -> float:
    # Helper to convert decibels back to a 0–1 linear scale.  When db
    # is -80 (silence) return 0.0.
    if db <= -80.0:
        return 0.0
    return pow(10.0, db / 20.0)

static func linear2db(value: float) -> float:
    # Godot's built in conversion uses 0.0001 as minimum value.  We
    # replicate that here to avoid log(0).
    var v = max(value, 0.0001)
    return 20.0 * log10(v)