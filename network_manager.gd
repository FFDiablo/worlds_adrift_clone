extends Node

"""
NetworkManager is responsible for creating or joining multiplayer sessions
and spawning player nodes across the network.  It uses Godot's built‑in
ENet backend via `NetworkedMultiplayerENet`.  When a new peer connects to
the server the manager spawns a player and assigns the peer as the
network master.  Player transforms are synchronised automatically by
`player.gd`.
"""

# Preload the player scene so it can be instanced when peers connect.
export(PackedScene) var player_scene = preload("res://player.tscn")

# Default spawn position for new players.  You can modify this in the
# inspector or by passing a different value at runtime.
export(Vector3) var spawn_position = Vector3(0, 5, 0)

# Keep track of spawned player nodes by peer ID.
var players = {}

func _ready() -> void:
    # Listen for disconnection events so we can clean up players.  Server
    # callbacks are registered when creating the server in `create_server()`.
    pass

func create_server(port: int = 4242) -> void:
    """
    Create and start an ENet server.  The first peer to connect will be
    assigned network ID 1.  After starting the server a local player is
    spawned for the host (the server always has a unique ID, typically 1).
    """
    var peer := NetworkedMultiplayerENet.new()
    var err := peer.create_server(port)
    if err != OK:
        push_error("Failed to create server on port %s" % port)
        return
    get_tree().set_network_peer(peer)
    # Connect signals for new peer connections and disconnections
    get_tree().connect("network_peer_connected", self, "_on_peer_connected")
    get_tree().connect("network_peer_disconnected", self, "_on_peer_disconnected")
    # Spawn the host player
    _spawn_player(get_tree().get_network_unique_id())

func join_server(address: String, port: int = 4242) -> void:
    """
    Connect to an existing ENet server at the specified address and port.
    When the connection succeeds the server will remotely call
    `request_spawn_player()` to spawn this client's player.
    """
    var peer := NetworkedMultiplayerENet.new()
    peer.create_client(address, port)
    get_tree().set_network_peer(peer)
    # Listen for the connection event.  Once connected we send a spawn request.
    get_tree().connect("connected_to_server", self, "_on_connected_to_server")
    get_tree().connect("connection_failed", self, "_on_connection_failed")
    get_tree().connect("network_peer_disconnected", self, "_on_peer_disconnected")

func _on_connected_to_server() -> void:
    # Notify the server to spawn our player.  The server will call
    # `_spawn_player()` on all peers via RPC.
    rpc_id(1, "request_spawn_player", get_tree().get_network_unique_id())

func _on_connection_failed() -> void:
    push_warning("Failed to connect to server.")

func _on_peer_connected(id: int) -> void:
    # When a new peer connects to our server, instruct them to spawn their
    # player instance.  We call an RPC on the connecting peer (ID) asking
    # them to request their player spawn.
    rpc_id(id, "request_spawn_player", id)

func _on_peer_disconnected(id: int) -> void:
    # Clean up disconnected players locally.
    if players.has(id):
        players[id].queue_free()
        players.erase(id)

remote func request_spawn_player(id: int) -> void:
    """
    Remote procedure called by clients when connecting.  The server
    delegates spawning of a player for the given network ID on all peers.
    """
    _spawn_player(id)

func _spawn_player(id: int) -> void:
    # Instantiate a new player from the PackedScene and assign network master.
    var p: Node = player_scene.instance()
    add_child(p)
    p.name = "Player_%s" % id
    # Assign the network master.  The controlling peer will own the node.
    p.set_network_master(id)
    # Offset spawn position slightly based on the peer ID to avoid overlap.
    p.global_transform.origin = spawn_position + Vector3(id * 2, 0, 0)
    players[id] = p