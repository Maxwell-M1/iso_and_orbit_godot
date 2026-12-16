# Getting started

[← Documentation index](index.md)

## Requirements

- **Godot 4.7.2 or 4.8** (standard build is sufficient; the project is pure GDScript and does not require the .NET SDK).
- **No external dependencies:** Jolt Physics is built into Godot, the renderer is Forward+, and all models, textures,
  and sounds are included in the repository.

## Open and run

1. Clone the repository.
2. Open the Godot Project Manager, click **Import**, select `project.godot`, and open the project. Wait for the first
   import to finish (the `.godot/` cache is not stored in git).
3. Press F5 to run the demo. The main scene (`res://gdscript/boot.tscn`) starts single-player over a local loopback
   session—game and server in one process—accepting no remote connections. If the network demo folder
   (`gdscript/network/`) or the `network` addon is absent, `boot.tscn` launches `res://gdscript/main.tscn` directly
   without networking. Both play identically.

On first launch, `LanguagePrompt` asks you to pick an interface language (pre-highlighting your operating system locale)
before gameplay starts and remembers the choice in `user://settings.cfg`. Subsequent runs restore previously saved
settings automatically; open **Settings (F10)** and click **Reset all** to restore defaults (preserving one-time
first-run flags). On a fresh clone, let importing finish before opening scripts or running tests, and never copy a
`.godot/` folder from another project.

## What you see

The hero spawns in the center of a fenced glade. The active controls hint appears in the top-left corner and the FPS
counter in the top-right corner.

- **LMB click on the ground:** Run to that point around obstacles; a click marker shows the destination.
- **Hold LMB:** Steer continuously after the cursor.
- **RMB + mouse:** Orbit the camera. **Mouse wheel:** Zoom in or out.
- **Hold RMB, then LMB:** Run in the camera's forward direction. **Hold LMB, then RMB:** Look around while keeping
  course. **RMB + WASD:** Move relative to the camera.
- **Shift** sprints, **Space** jumps, **E** confirms action prompts, and **F10** opens **Settings**.

See [Controls](controls.md) for the complete reference.

Landmarks to explore in the demo:

- **Ancient Circle** (north-west of spawn): Walk behind the columns to see the hero's occluded silhouette.
- **Travelers' Camp** (east) and **Farmstead by the Well** (south-west): Meet the stationary NPCs. The Knight patrols
  from the farmstead through the hedge maze—block his path and he turns toward you and speaks after a short wait.
- **Windswept Peak** (north-east): LMB click the summit to watch the hero follow the spiral trail.
- **Pathfinding test features:** The hedge maze, the platform with ramp and stairs, and the U-shaped trap near spawn.
- **Hero look lineup:** All ten hero looks stand in a row by the south wall. Switch looks in **Settings (F10) →
  Character → Hero look**.
- **Teleport pad** beside the Ancient Circle: Step onto the pad and press E (or LMB click the action prompt) to travel
  to **Lonely Isle** and **Hermit's Camp**. Use the island pad ("Teleport to Green Vale") to return.
- **Lever and brazier** near spawn: Walk up to the lever and confirm "Pull the lever" with E or an LMB click to light
  or extinguish the brazier. On Lonely Isle, watch the sailboat circle the shore.

## Play over the network

The network demo launches from its own scene: open `res://gdscript/network/net_launcher.tscn` in the editor and press
F6 (**Run Current Scene**), or run `godot --path . res://gdscript/network/net_launcher.tscn` from the terminal. Up to
eight players share the same levels on one server.

- **Local test:** Fastest way to test multiplayer on one machine. Starts a headless server and a second client window
  on the right side of the screen, while the launcher window becomes the first client. Pass `-- --local-test` on the
  command line to launch it immediately. Closing the first window closes the server and second window automatically.
  The second client uses its own reconnect file, so **Return to the game** always restores the first window's session.
- **Join:** Enter the server address, port (`7777` by default), and player name, then click **Join**. Duplicate names
  are numbered automatically on the server (for example, "Wanderer 2").
- **Host:** Starts an integrated server and local client in one process so other players can join on the chosen port.
  **F10** pauses the host while no other player is connected. Closing the window stops the server for everyone.
- **Server:** Runs a dedicated server window listing connected players. For a headless server, run
  `godot --headless --path . res://gdscript/network/net_server.tscn -- --port 7777`.
- **Return to the game:** Appears only after an unexpected client crash while the server still reserves your slot (one
  minute by default). Click it to reconnect to your hero where you left off; the client never reconnects automatically.
- **Network encryption (DTLS):** On first launch, the launcher asks once whether to set up optional DTLS encryption
  with a local self-signed certificate (after the language prompt if no interface language has been chosen yet, so the
  encryption dialog opens in the selected language). Declining remembers your choice and never prompts again; you can
  enable, disable, or recreate the certificate anytime via **Network settings** in the launcher or **Settings (F10) →
  Network**.

What happens in a multiplayer client:

- Your own hero responds immediately to mouse and keyboard input via client-side prediction while the server validates
  every physics tick. Other players and NPCs render as network replicas driven by server snapshots.
- Teleport pads and the lever send requests to the server so every player sees the same result. By default, triggering
  a teleport pad moves everyone on that level together.
- A light pillar marks where another player joins or leaves. Press **Tab** to cycle your camera across other players on
  your level and back to your hero (your hero ignores movement input while spectating).
- The bottom-left status line displays your name, server address, level/total player counts, and packet round-trip
  time.
- If the connection drops, a top banner shows the reconnect countdown and a **Leave** button while other players see a
  "no connection" badge above your hero. When the timeout expires or the server shuts down, **OK** returns you to the
  launcher.
- **F10** opens **Settings** without pausing a multiplayer session; a host pauses only when no other players are
  connected.
- **F3** shows or hides the network debug panel in the bottom-right corner: round trip, losses, traffic, replicas,
  predictions, and commands; a host's panel also lists its players. To show it from the start, pass `-- --net-debug`
  on the command line; the local test passes it on to the second window.

## Settings

Press F10 to open **Settings** (pauses single-player games) and Esc or F10 to close it. Changes apply immediately and
save to `user://settings.cfg`. To hide the top-left hint, disable **Settings (F10) → Interface → Controls hint and
speed**; interface language is on the same tab. Full reference: [Settings](settings.md).

## Run the tests

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Replace `godot` with your Godot 4.7.2 or 4.8 executable (on Windows, use the `_console.exe` executable to see stdout and
proper exit codes). On a fresh clone, import the project once first—either in the editor or via
`godot --headless --path . --import`. Details: [Tests](testing.md).

## Next

- [Migrate a 1.3.0 game](migration-2.0.md): wire `NavigationMoverDrive` and update copied demo files.
- [Transfer the demo's hero](integration.md#taking-the-demos-hero-into-your-project): exact file list, minimal test
  level, and verification steps.
- [Configurations](configurations.md): compare the default setup with path-guided mouse movement and camera-follow
  exploration.
- [Architecture](architecture.md): node responsibilities and per-tick data flow.
- [Project setup](project-setup.md): physics layers, **Input Map** actions, and optional demo settings.

---

*This page matches Iso & Orbit 2.0.1.*
