extends KinematicBody

"""
`Player` implements basic first‑person/third‑person movement, grappling hook
mechanics and network synchronisation.  Movement is controlled via the
keyboard (`WASD` and `Space`) and gamepad (left stick and face buttons).

When the player fires the grappling hook the script casts a ray from the
camera forward.  If the ray hits a collider the hook attaches to that point
and a rope length is established.  While attached the rope acts as a
constraint: if the player drifts farther than the current rope length they
are pulled toward the hook point.  Holding the reel‑in or reel‑out buttons
shortens or lengthens the rope respectively.  Releasing the hook removes
the constraint.

Transforms are synchronised across the network using an unreliable RPC to
`set_remote_transform()` so that remote peers see other players moving.
"""

export var move_speed: float = 10.0
export var jump_speed: float = 12.0
export var gravity: float = -24.8
export var hook_pull_strength: float = 40.0
export var reel_speed: float = 10.0

var velocity: Vector3 = Vector3()
var rope_length: float = 0.0
var hook_point: Vector3 = Vector3()
var hook_connected: bool = false

onready var camera: Camera = $Head/Camera
onready var hook_ray: RayCast = $Head/HookRay

func _init() -> void:
    # Create input actions at runtime if they are missing.  This ensures the
    # prototype works out of the box on fresh Godot installations and supports
    # common gamepad layouts.
    var actions = {
        "move_forward": [],
        "move_backward": [],
        "move_left": [],
        "move_right": [],
        "jump": [],
        "fire_hook": [],
        "release_hook": [],
        "reel_in": [],
        "reel_out": []
    }
    for action in actions.keys():
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    # Keyboard bindings
    _add_key_binding("move_forward", KEY_W)
    _add_key_binding("move_backward", KEY_S)
    _add_key_binding("move_left", KEY_A)
    _add_key_binding("move_right", KEY_D)
    _add_key_binding("jump", KEY_SPACE)
    _add_mouse_button_binding("fire_hook", BUTTON_LEFT)
    _add_mouse_button_binding("release_hook", BUTTON_RIGHT)
    _add_key_binding("reel_in", KEY_SHIFT)
    _add_key_binding("reel_out", KEY_CONTROL)
    # Gamepad bindings (Xbox/PlayStation conventions)
    _add_joy_button_binding("jump", JOY_BUTTON_A) # A / Cross
    _add_joy_button_binding("fire_hook", JOY_BUTTON_R) # R1 / RB
    _add_joy_button_binding("release_hook", JOY_BUTTON_L) # L1 / LB
    _add_joy_button_binding("reel_in", JOY_BUTTON_R2) # R2 / RT
    _add_joy_button_binding("reel_out", JOY_BUTTON_L2) # L2 / LT

func _add_key_binding(action: String, key: int) -> void:
    var ev := InputEventKey.new()
    ev.scancode = key
    InputMap.action_add_event(action, ev)

func _add_mouse_button_binding(action: String, button_index: int) -> void:
    var ev := InputEventMouseButton.new()
    ev.button_index = button_index
    InputMap.action_add_event(action, ev)

func _add_joy_button_binding(action: String, button_index: int) -> void:
    var ev := InputEventJoyButton.new()
    ev.button_index = button_index
    InputMap.action_add_event(action, ev)

func _physics_process(delta: float) -> void:
    # Only process input and send updates if we own this node on the network.
    if is_network_master():
        _process_movement_input(delta)
        _apply_gravity(delta)
        # Apply velocity using KinematicBody's move_and_slide().  The up vector
        # ensures proper floor detection.
        velocity = move_and_slide(velocity, Vector3.UP)
        # Apply hook constraint after movement so that the pull influences
        # velocity for the next frame.
        _apply_hook_constraint(delta)
        _sync_transform()

func _process_movement_input(delta: float) -> void:
    var move_input: Vector3 = Vector3()
    # Digital movement (keyboard)
    if Input.is_action_pressed("move_forward"):
        move_input.z -= 1
    if Input.is_action_pressed("move_backward"):
        move_input.z += 1
    if Input.is_action_pressed("move_left"):
        move_input.x -= 1
    if Input.is_action_pressed("move_right"):
        move_input.x += 1
    # Analog movement (gamepad left stick) – JOY_ANALOG_LX/Ly map to [-1,1]
    if Input.get_connected_joypads().size() > 0:
        var joy_id = Input.get_connected_joypads()[0]
        # In Godot 3 the left stick Y axis is inverted (down is positive)
        move_input.x += Input.get_joy_axis(joy_id, JOY_ANALOG_LX)
        move_input.z += Input.get_joy_axis(joy_id, JOY_ANALOG_LY)
    if move_input.length() > 1.0:
        move_input = move_input.normalized()
    # Transform local input into world movement relative to the camera
    var forward = -camera.global_transform.basis.z.normalized()
    var right = camera.global_transform.basis.x.normalized()
    var direction = (right * move_input.x) + (forward * move_input.z)
    velocity.x = direction.x * move_speed
    velocity.z = direction.z * move_speed
    # Jump when on floor
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = jump_speed
    # Grapple controls
    if Input.is_action_just_pressed("fire_hook"):
        _shoot_hook()
    if Input.is_action_just_pressed("release_hook"):
        _release_hook()
    # Reel the rope length in/out
    if Input.is_action_pressed("reel_in"):
        rope_length = max(1.0, rope_length - reel_speed * delta)
    if Input.is_action_pressed("reel_out"):
        rope_length += reel_speed * delta

func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y += gravity * delta
    else:
        # When on the ground ensure we don't accumulate downward velocity
        velocity.y = 0.0

func _shoot_hook() -> void:
    # Cast a ray forward from the camera.  If a collider is hit the hook
    # attaches to that point and the rope length is set to the current
    # distance.  Subsequent physics frames will enforce the constraint.
    hook_ray.force_raycast_update()
    if hook_ray.is_colliding():
        hook_point = hook_ray.get_collision_point()
        rope_length = global_transform.origin.distance_to(hook_point)
        hook_connected = true

func _release_hook() -> void:
    hook_connected = false

func _apply_hook_constraint(delta: float) -> void:
    if hook_connected:
        var dir = hook_point - global_transform.origin
        var dist = dir.length()
        if dist > rope_length:
            # Apply a pull toward the hook point proportional to the excess
            # distance.  This simulates the rope restricting motion.
            var pull = dir.normalized() * (dist - rope_length) * hook_pull_strength
            velocity += pull * delta

func _sync_transform() -> void:
    # Send our transform to other peers on every physics frame.  Using
    # rpc_unreliable() avoids congesting the network with guaranteed delivery
    # packets.  Only the server needs to do this for non‑server players.
    rpc_unreliable("set_remote_transform", global_transform)

remote func set_remote_transform(t: Transform) -> void:
    # When receiving a remote transform update, only apply it if this node
    # isn't locally owned.  This prevents the host from overwriting its own
    # transform with remote data.
    if not is_network_master():
        set_global_transform(t)