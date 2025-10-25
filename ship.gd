extends RigidBody

"""
Ship implements a simple physics‑based vessel that can be piloted
using a helm.  When a player interacts with the helm the ship
records the driver's network ID via set_driver().  Driving commands
are sent from the controlling player to the server using the remote
method drive(), which applies an impulse to the rigid body.  Only the
current driver is permitted to send drive commands.  Network
synchronisation is achieved by having the server own the ship node
(network master is the server) and broadcasting state automatically.
"""

export var thrust: float = 50.0 # force applied per input unit

var driver_id: int = -1

remote func set_driver(id: int) -> void:
    """Assign control of the ship to the peer with the given ID."""
    # Only the server should run this to ensure authoritative control.
    if not get_tree().is_network_server():
        return
    driver_id = id

remote func clear_driver() -> void:
    """Revoke control of the ship from the current driver."""
    if not get_tree().is_network_server():
        return
    driver_id = -1

remote func drive(direction: Vector3) -> void:
    """
    Apply an impulse to the ship based on the input direction.  Only
    the current driver may send drive commands.  Direction.x controls
    strafing (left/right) and direction.z controls forward/backwards.
    """
    # Validate that the sender is the driver
    if get_tree().get_rpc_sender_id() != driver_id:
        return
    # Only the server applies impulses; the physics state will
    # replicate to clients automatically.
    if not get_tree().is_network_server():
        return
    var forward = -global_transform.basis.z.normalized()
    var right = global_transform.basis.x.normalized()
    var impulse = (right * direction.x + forward * direction.z) * thrust
    apply_central_impulse(impulse)