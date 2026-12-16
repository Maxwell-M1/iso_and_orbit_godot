# Ground Character → Network

[← Documentation index (demo repository)](../../../docs/en/index.md)

Adapter connecting `GroundCharacter` (`addons/iso_orbit/ground_character/`) to `network` (`addons/iso_orbit/network/`).
Neither addon depends on the other: `network` asks each schema's `NetStateCodec` for replication state and its
`NetInputSource` for player input, and this adapter implements both for `GroundCharacter`. Copy it for multiplayer
characters; omit it in single-player projects.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec` (`NetStateCodec`) | Encodes public character state for network replicas and full prediction state for the owning client; drives remote replicas through `GroundCharacter`'s own signals so animations, footsteps, and effects work identically to local simulation; switches simulation mode per peer and predicts/reconciles the owning player's character |
| `ground_character_net_input.gd` | `GroundCharacterNetInput` (`NetInputSource`) | Captures one tick's player input (jump, destination, steering direction, and sprint request), sends it to the server for authoritative stepping, and replays it locally after prediction corrections |

Requires `addons/iso_orbit/ground_character/` and `addons/iso_orbit/network/`.

## Setup

1. Copy this folder alongside `ground_character` and `network` into `res://addons/iso_orbit/`.
2. Assign the codec to the character's `NetSchema`, and add the input source for player-controlled characters:

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   If the networked root node sits above `GroundCharacter` (for example, a wrapper actor node), set `character` on both
   the codec and the input source to the relative `NodePath` to `GroundCharacter`. List NPC controllers (such as
   `PatrolController` or custom AI) in `NetSchema.server_only` so client replicas strip them before entering the tree.
3. On the server, spawn the player's hero for their slot and grant control:

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. On the client, feed inputs just like single-player: call `GroundCharacter.jump()`, drive commands (such as
   `NavigationMover.move_to()`, `steer()`, `stop()` via `adapter_click_to_move_to_ground_character`), and set
   `sprint_requested` from input callbacks or a `_physics_process()` with priority below `0`.
   `GroundCharacter.command_given` captures each command into the current input frame. To keep your scene's existing
   hero node (with its camera and UI already wired), adopt it with `session.world.adopt(&"hero", $Hero)`.

### Peer simulation modes

| Character role | `SimulationMode` | Driven by |
|---|---|---|
| Server NPC (uncontrolled) | `AUTOMATIC` | Its own drive and AI controller |
| Server player character | `MANUAL` | Network: applies each client input frame, then steps one tick via `simulate()` |
| Client's own character (`PREDICTED`) | `MANUAL` | Network: applies local input immediately each tick and reconciles against server states |
| Client network replica (other players, NPCs, or local player before first state, on a carrier, or with `predict` set to `false`) | `REPLICA` | Server states interpolated and applied through `GroundCharacter`'s own signals |

New network replicas are positioned before entering the scene tree so they never trigger overlap areas at the world
origin. If a client stops sending input frames, the server holds the character in place until `input_idle_time` (0.5 s)
elapses, then stops the drive smoothly and clears the sprint request.

### Prediction and reconciliation

When `predict` is `true` (default), the owning client steps its own character immediately—jumps and turns respond in the
same physics tick as in single-player. The client stores the character state after each input frame and compares it when
the matching server state arrives:

| Server state comparison | Client response |
|---|---|
| Matches, or position error is below `correction_threshold` (0.01 m) | No correction |
| Position error exceeds threshold, or velocity, facing, floor contact, state, or drive command differs | Restores the server's state and replays all subsequent input frames immediately with signals suppressed; the visual model glides 95 % of the visual offset in `correction_time` (0.15 s) |
| Server teleported the character or position error exceeds `snap_distance` (3 m) | Snaps immediately without gliding |

Reconciliation replays the exact input frames the server processed (sprint flag and commands per tick), followed by the
player's currently held sprint state and any commands issued since the last frame. Footstep sounds, landings, and jumps
are not re-emitted during replay. While riding a carrier (such as a moving lift), prediction pauses—the client renders
the server's passenger state while continuing to send input—and resumes from the server's state once the character steps
off.

| Codec setting | Default | Purpose |
|---|---|---|
| `predict` | `true` | Steps the owning player's character locally on input. When `false`, the client displays the server's character delayed by round-trip time plus `interpolation_delay` and receives stamina only. Server and clients must use the same value |
| `correction_threshold` | `0.01` m | Maximum allowed position mismatch before triggering reconciliation |
| `correction_time` | `0.15` s | Duration for the visual model to glide out a correction (`0` snaps instantly) |
| `snap_distance` | `3.0` m | Position error threshold above which a correction snaps immediately instead of gliding |

Prediction relies on two determinism rules that any custom `CharacterDrive` or tick component must also uphold (see
`addons/iso_orbit/ground_character/README.md`): every tick-mutable value must live in the character snapshot, and
issuing the same command twice in one tick must produce the same result as issuing it once.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- net_character net_prediction net_choice` using the command in
`docs/en/testing.md`. These suites run server and client in isolated worlds and cover patrolling NPC replication
(including 3-tick poll intervals), spawn placement before tree entry, input-driven player movement and stamina, invalid
or out-of-epoch frame rejection, idle clients, frame windows and fast-clock dropping, hero adoption/parking, lag and
server-only obstacle reconciliation over both loopback and real ENet, replay edge cases (steer + jump on the same tick,
floating, duplicate frames, pauses, outages, silent teleports, lost turns, lift carriers, ownership handover), and
player-chosen settings during reconciliation. All suites pass on both physics engines and all tick rates listed in
`docs/en/testing.md`.

Each input frame carries up to 16 commands from a single physics tick (newest kept) with vectors in world space. Drive
and component sub-states replicate only to the owning client for prediction; remote network replicas of other players
never receive them.

## Documentation

In the demo repository: `addons/iso_orbit/network/README.md` and `docs/en/systems/characters.md`.

---

*This page matches Iso & Orbit 2.0.1.*
