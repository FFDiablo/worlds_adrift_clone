extends Spatial

"""
Helm is a marker node on a ship that players can interact with to
control the vessel.  It does not implement control logic itself; the
player script performs the interaction by casting a ray forward and
calling functions on the ship.  The presence of this script allows
the player to identify the helm via `is_class("Helm")`.
"""