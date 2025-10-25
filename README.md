# Worlds Adrift Clone – Godot 3.5

This repository contains a small, network‑enabled prototype inspired by the key
mechanics of **Worlds Adrift**, built with [Godot Engine 3.5](https://godotengine.org/).  The goal of
this project is to provide a starting point for experimenting with grapple‑hook
movement, floating islands and simple multiplayer using GDScript.  It is **not**
an official recreation of the original game, but rather an educational sample
demonstrating how such mechanics can be implemented in Godot 3.5.

## Features

* **Floating islands:**  The environment consists of several static, floating
  platforms.  Players spawn on one of these islands and can explore the
  world.
* **Grappling hook movement:**  Players can shoot a tether at any surface
  within range.  Once attached the rope length can be reeled in and out,
  allowing players to swing across gaps or climb vertical structures.  This
  mechanic draws inspiration from the way the grappling hook in *Worlds Adrift*
  enables fluid movement across floating islands【460567004810282†L129-L151】.
* **Physics‑aware rope:**  The rope behaves like a spring—if the player moves
  farther than the current rope length they are pulled toward the hook point.
  Reeling in shortens the rope while reeling out lengthens it.
* **Network support:**  The included `NetworkManager` allows one instance to
  act as a server and other instances to connect as clients.  When a peer
  connects the server spawns a new player node and assigns network authority.
  Player transforms are synchronised across the network using unreliable RPCs.
* **Gamepad support:**  Input actions are created at runtime for keyboard and
  common gamepad layouts (Xbox/PlayStation controllers).  Left stick controls
  movement, the **A**/Cross button makes the player jump, **R**/R1 fires the
  grappling hook, **L**/L1 releases it, and the triggers reel the rope in and
  out.  Keyboard mappings use `WASD` for movement, `Space` for jump,
  `Left Mouse` to fire, `Right Mouse` to release, and `Shift/Ctrl` for
  reeling.

## Getting Started

1. **Install Godot 3.5:**  Download the Godot 3.5 editor (standard or
   headless build) for your platform from the official website.  The engine
   release archive notes that version 3.5 includes a new navigation system,
   3D physics interpolation and other improvements【326920730315410†L29-L33】.
2. **Clone this repository:**
   ```bash
   git clone https://github.com/&lt;your‑username&gt;/worlds_adrift_clone.git
   ```
3. **Open the project:**  Launch Godot 3.5 and choose *Import/Export > Open*
   to browse to the project folder.  The engine will read the
   `project.godot` file and import the assets.
4. **Run locally:**  Press **F5** in the editor to run the game.  Use the
   buttons described above to move, jump and grapple.  To host a network
   session, open the console and type `network create_server()` in the
   **Remote** tab, then connect other clients via `network join_server("IP")`.
   Alternatively, you can expose UI buttons or add script calls to do this.

### Building a standalone executable

To compile a self‑contained binary you need to install the Godot export
templates for version 3.5.  Open the **Project > Export** menu in the editor,
click *Add …* to choose a preset (e.g., Linux 64 bit) and then click *Export*.
Export templates must be installed; see the Godot documentation for details.

## Project structure

```
worlds_adrift_clone/
├── project.godot          – Engine configuration
├── default_env.tres       – Simple sky background
├── Main.tscn              – Root scene instancing islands and network manager
├── floating_island.tscn   – A reusable floating island mesh with collision
├── network_manager.tscn   – Scene that instantiates the network manager node
├── network_manager.gd     – Handles hosting, joining and player spawning
├── player.tscn            – Player character scene
└── player.gd              – Player movement, grappling and networking logic
```

The code and scenes are heavily commented to aid comprehension.  Feel free to
extend the prototype by adding additional island types, creatures, resources or
ship building mechanics.  *Worlds Adrift* emphasises emergent gameplay in a
persistent, physics‑driven world【475727646786662†L144-L168】, so there are many
directions to take this prototype.

## Attribution

This project is an original work inspired by the description of *Worlds Adrift*.
It does not include any of the original game's assets.  Citations to public
articles about the game are provided for reference.  For example, the
official wiki notes that the grappling hook is a core element of movement and
can reel in and out【460567004810282†L129-L151】.  Articles on PCGamesN
highlight how the game’s floating islands and physics influence ship design and
player movement【616335099236364†L69-L79】.  See those sources for more
background.