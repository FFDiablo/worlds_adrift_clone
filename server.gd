extends Node

"""
server.gd provides a simple entry point for running the game in
headless server mode.  When run it instantiates the main game scene
(which contains the environment and NetworkManager) and starts the
network server.  It also exposes a dictionary for persisting player
spawn positions across disconnects via the NetworkManager's
last_positions property.  See network_manager.gd for details.
"""

func _ready() -> void:
    # Load the main scene which includes the environment and network
    # manager.  Add as a child of this root node.
    var main_scene := preload("res://Main.tscn").instance()
    add_child(main_scene)
    # Find the network manager in the newly added scene
    var network_manager := main_scene.get_node_or_null("Network")
    if network_manager == null:
        push_error("Network manager not found in Main.tscn")
        return
    # Start the server.  The default port is defined in project.godot.
    network_manager.create_server()