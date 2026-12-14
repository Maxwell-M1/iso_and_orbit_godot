# Controls

[← Documentation index](index.md)

The demo uses a mouse and keyboard. Mouse buttons are **LMB** (Left Mouse Button), **MMB** (Middle Mouse Button)
and **RMB** (Right Mouse Button). Adjust the controls in [Settings (F10)](settings.md).
For implementation details, see [Input](systems/input.md).

All key and mouse bindings on this page and throughout this documentation refer to the demo defaults in **Project →
Project Settings → Input Map**. In-game hints, settings labels, and loading tips read the current bindings live
and update automatically if you change them (see [Key names in texts](systems/ui.md#key-names-in-texts)).

| Input | Action |
|---|---|
| LMB click on the ground | Run along a navigation path to that point around obstacles; a click marker appears on the ground |
| LMB click on an interactable | Hovering highlights the object and switches the cursor; LMB clicking walks along a navigation path to its approach position and activates it without placing a ground marker |
| Hold LMB | Run continuously after the cursor; the cursor hides while running |
| Hold LMB, then RMB | Look around on the run: moving the mouse orbits the camera while the hero keeps its course. Release RMB to resume mouse steering |
| Hold RMB, then LMB (or both within 0.2 s) | Run in the camera's forward direction and turn with the camera; A and D veer diagonally forward. Release LMB (or both buttons in any order) to stop |
| RMB + mouse | Orbit the camera around the hero; the cursor returns to its prior position on release |
| MMB or C | [Pan the camera](systems/camera.md#pan-the-camera). The cursor stays where you started. With **Hold LMB** on, use C + LMB or MMB. |
| RMB + WASD | Move relative to the camera in **Sidestep** or **Turn** mode (see below). Release the keys or RMB to stop |
| Mouse wheel | Scroll up to zoom in or down to zoom out. This also works while panning. |
| Shift | Sprint while held, or toggle sprint on press (configurable). With fatigue enabled, lasts until stamina runs out (stamina bar at the bottom of the screen) |
| Space | Jump |
| E | Confirm the active action prompt (use a teleport pad, pull a lever, or talk to a patrolling NPC). An LMB click on the prompt does the same. Mode (**Mouse and key**, **Mouse only**, or **Key only**) is configurable in **Settings (F10) → Controls** |
| F10 | Open or close **Settings** (pauses single-player games and empty hosts; Esc also closes it). In multiplayer with other players connected, the world keeps running while hero input is disabled |
| Tab | Network demo only: cycle the camera across other players on your level and back to your hero (controls are disabled while watching another player; the camera comes back to your hero when the watched player leaves your level) |
| F3 | Network demo only: show or hide the network debug panel (round trip, losses, traffic, replicas, predictions, and commands; a host also lists its players). `--net-debug` on the command line shows it from the start |

## Click or hold

An LMB press is classified as a click or a hold after 0.2 s (`hold_delay`):

- **LMB click (released before 0.2 s):** The hero runs along a navigation path to the ground point sampled on press,
  even if the mouse moved before release, and a click marker appears there. Movement starts on release. The marker
  fades on arrival or when a hold or movement keys cancel the path.
- **LMB hold (held past 0.2 s):** The hero follows the cursor immediately without turning toward the initial press
  point.

During the 0.2 s window, the hero keeps its current motion, the cursor stays put, and active camera follow continues
uninterrupted.

Choose how an LMB hold steers the hero in **Settings (F10) → Controls → Held LMB**:

- **Straight to the cursor** (default): Direct steering without pathfinding. The hero slides along obstacles, runs up
  ramps toward the cursor, and brakes smoothly on release.
- **To the point along a path**: Follows a navigation path to the point under the cursor. Near elevation changes (such
  as a ramp or platform edge), the route may jump between alternate paths. On release, the hero finishes running to the
  last sampled point.

While LMB is held and the camera turns—either via automatic follow or while looking around with RMB—the cursor moves
with the world so it remains over the same ground point and the hero keeps its course (**Settings (F10) → Camera →
The cursor keeps its aim while the camera turns**).

## Both buttons: what happens when

RMB always orbits the camera. Whether it also steers the hero depends on press order. With the default settings:

| Input sequence | Hero | Camera |
|---|---|---|
| Hold LMB | Steers directly toward the cursor | Stays at its current angle (camera follow is off by default) |
| …then hold RMB and move the mouse | Keeps its current course (looking around does not steer; WASD do nothing) | Orbits around the hero |
| …then release RMB while holding LMB | Keeps running; the hidden cursor stays on its aim point and mouse movement resumes steering | Stays where you left it |
| …or release LMB first | Brakes smoothly; the cursor reappears over its aim point once RMB is released | Keeps orbiting until RMB is released |
| Hold RMB, then LMB (or both within 0.2 s) | Runs along the camera's forward direction and turns with it; A and D veer diagonally forward | Orbits with the mouse |
| …then release RMB while holding LMB | Keeps the camera's course until the mouse moves; then the cursor takes over from 4 m ahead of the hero | Stays where you left it |
| …and press RMB again before moving the mouse | Resumes running along the camera's forward direction. Once the mouse has moved and the cursor is steering, pressing RMB looks around instead | Orbits with the mouse |
| Release LMB | Brakes smoothly in about 0.25 s. If RMB and W are held, RMB + WASD takes over immediately | — |
| Release both buttons in any order (mouse still in between) | Stops along its current course without turning toward the cursor | — |
| LMB click, then hold RMB | Keeps running to the clicked destination | Orbits around the hero |
| RMB + WASD | Moves relative to the camera, turning to face the movement direction | Orbits with the mouse |

To switch from looking around to running in the camera's direction without stopping, release and press LMB again
while keeping RMB held.

### What the settings change

All options below are in **Settings (F10)** under the tab shown in parentheses:

- **RMB while running with LMB only turns the camera** (**Controls**), off: LMB + RMB steers along the camera view
  regardless of press order. Pressing RMB during cursor steering immediately turns the hero to match the camera.
- **The cursor keeps its aim while the camera turns** (**Camera**), off: While looking around or during automatic
  camera follow, the cursor stays fixed on screen, curving the hero's run along with the camera rotation.
- **Held LMB → To the point along a path** (**Controls**): While looking around—and afterward until the mouse moves—the
  target stays fixed relative to the hero rather than re-raycasting under the cursor from the new angle (which might
  hit a ramp or platform instead). Releasing LMB lets the hero finish running to the last target point.
- **Hide the cursor while running with LMB held** (**Controls**), off: After looking around, the visible cursor jumps
  to the screen position of its world aim point after the camera rotation.
- **Turn the camera to follow the run**, **Align the camera pitch on the run** (**Align the camera tilt on the run** in
  the UI), and **Align the camera height on the run** (**Camera**): The camera aligns smoothly behind cursor steering
  or click-to-move runs, pausing while RMB is held. After a manual RMB orbit (including look-around), the chosen angle
  stays until the hero stops or you start a new movement command with LMB (a click to a new point or a new hold).
  RMB + WASD runs are never followed because RMB is held.
- **RMB + WASD** and **LMB + RMB + A/D** (**Controls**): Choose how movement keys behave (see next section).

## Keys with RMB

WASD work only while RMB is held; without RMB they have no effect. Configure **RMB + WASD** and **LMB + RMB + A/D**
independently under **Settings (F10) → Controls**, each offering **Off** and two movement modes:

| Input | Sidestep | Turn / Diagonal (default) |
|---|---|---|
| RMB + W | Forward along the camera view | Forward along the camera view |
| RMB + A / D | Sideways, facing camera forward | Turns left / right and moves there |
| RMB + S | Backward, facing camera forward (slower) | Turns around and runs toward the camera |
| Two keys (W + A, S + D, etc.) | Diagonally, facing camera forward | Diagonally, facing movement direction |
| LMB + RMB + A / D | Diagonally forward, facing camera forward | Diagonally forward, facing movement direction |

Diagonal movement runs at full speed. Straight backward movement is 30% slower by default (3.85 m/s instead of 5.5 m/s;
**Settings (F10) → Controls → Backing up (S) slower by**). Diagonal backward movement slows proportionally (S + D in
**Sidestep** mode is 21% slower), while pure sideways movement has no penalty. Because **Turn** mode faces the
direction of travel, the backward slowdown applies only in **Sidestep** mode.

After stopping, the hero keeps its facing until an LMB click or hold turns it along the next run.

Setting either key mode to **Off** also hides its line from the controls hint. For button-and-key transitions, see
[Both buttons: what happens when](#both-buttons-what-happens-when).

WASD are bound to physical key positions on a US QWERTY layout, while HUD labels show your active keyboard layout (for
example, ZQSD on AZERTY). Edit bindings in **Project → Project Settings → Input Map**; the demo has no in-game
key-rebinding menu.

## Camera

- **Orbit:** Hold RMB and move the mouse. Vertical mouse movement also adjusts pitch if **Settings (F10) → Camera →
  RMB tilts the camera up and down** is enabled (off by default).
- **Zoom:** Scroll the mouse wheel up or down to change distance and pitch together. Below the midpoint, pitch levels
  out rapidly so you can see farther ahead.
- **Follow** (off by default): Enable **Turn the camera to follow the run**, **Align the camera tilt on the run**, and
  **Align the camera height on the run** under **Settings (F10) → Camera**. Follow pauses while RMB is held; LMB clicks
  do not interrupt it. After a manual RMB orbit (including look-around), the camera keeps your chosen angle until the
  hero stops or you issue a new LMB movement command, so it never swings back while braking or finishing a clicked
  path. RMB + WASD runs are never followed.
- **Obstacles:** The camera arm stops against walls, mountains, and roofs behind the camera, and can optionally pull in
  when an obstacle hides the hero. Behind obstacles, the hero renders as an outlined silhouette.

Details: [Camera](systems/camera.md).

## Action prompts and teleport pads

Teleport pads and usable objects share one action prompt at the bottom of the screen. When trigger areas overlap, the
one with the highest priority is shown, then the closest; leaving it shows the next one. Pressing E or clicking the
prompt with LMB confirms only the displayed action. Near the meadow spawn, the lever prompts "Pull the lever": use it
once to light the brazier and again to extinguish it.

A glowing teleport pad beside the Ancient Circle travels to Lonely Isle, and a matching pad on the island returns to
Green Vale. Stepping onto a pad displays "E Teleport to …"; stepping off hides it. Press E (works even with Shift held
after sprinting onto the pad) or LMB click the prompt: the hero dissolves into light from the feet up, then the loading
screen covers the transition, and the hero arrives whole beside the destination pad with the camera behind it and
controls restored. An LMB held across the transition is ignored
until pressed again; held RMB + WASD keys or Shift resume immediately. Details: [Levels](systems/levels.md).

## Sprint and jump

- **Sprint:** Runs 1.5× faster while Shift is held and the hero is moving. With fatigue enabled, a full stamina bar
  lasts 5 s; once exhausted, the hero drops to normal speed until stamina recovers to 30%, then resumes sprinting
  automatically if Shift is still held. Standing still with Shift held does not drain stamina. In toggle mode
  (**Settings (F10) → Character → Shift**), pressing Shift turns sprinting on or off, and exhaustion turns it off.
- **Jump:** Press Space to jump 1 m high. Jump buffering fires a press made shortly before landing, and coyote time
  allows jumping briefly after stepping off a ledge. The ledge guard never blocks a deliberate jump off an edge.

Details: [Locomotion](systems/locomotion.md).

---

*This page matches Iso & Orbit 2.0.0.*
