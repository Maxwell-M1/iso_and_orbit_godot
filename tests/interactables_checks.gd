extends "res://tests/check_suite.gd"
## Checks for Interactable, InteractablePointer, ClickToInteract, and demo level interactions:
## unit validation (can_interact, highlight overlay preservation, overlap priority, wall occlusion, UI suppression,
## cancellation cases, configuration warnings) and full world.tscn scenarios (distant click on lever, ground click
## near lever, wall occlusion in front of lever, non-interactive brazier, portal, moving patrol NPC, interaction modes).

const YARD_LEVEL := "res://shared/world/levels/interact_yard/interact_yard.tscn"
const MEADOW_LEVEL := "res://shared/world/levels/world/world.tscn"


func _checks() -> Array[Callable]:
	return [
		_check_can_interact_rules,
		_check_highlight_overlay_lifecycle,
		_check_priority_and_occlusion,
		_check_ui_and_suppression,
		_check_click_to_interact_unit,
		_check_configuration_warnings,
		_check_world_lever_and_ground,
		_check_world_wall_blocks_lever,
		_check_world_brazier_and_portal,
		_check_world_patrol_chase,
		_check_interaction_modes,
		_check_overlapping_nearby_selection,
		_check_interaction_yard_level,
		_check_seeded_invariants,
		_check_pointer_state_after_changes,
		_check_click_area_revert,
		_check_click_filter_kept,
		_check_no_script_cycles,
		_check_shared_highlight_meshes,
		_check_debug_view_lines_over_ground,
		_check_debug_view_approach_spots,
		_check_debug_setting,
		_check_nodes_survive_reparent,
	]


## Single source of truth: enabled, world match, user_group, horizontal and vertical range, and proximity_area.
func _check_can_interact_rules() -> void:
	print("\n== interactables: can_interact rules and refusal reasons")
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)

	var host := Node3D.new()
	var item := Interactable.new()
	item.interaction_range = 2.0
	item.vertical_range = 1.5
	item.user_group = &"player"
	var click_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	click_shape.shape = box
	item.add_child(click_shape)
	host.add_child(item)
	view.add_child(host)

	var actor := Node3D.new()
	actor.position = Vector3(1.5, 0.0, 0.0)
	view.add_child(actor)
	var refused_reasons: Array[StringName] = []
	var interacted_count := [0]
	item.interaction_refused.connect(func(_who: Node3D, reason: StringName) -> void: refused_reasons.append(reason))
	item.interacted.connect(func(_who: Node3D) -> void: interacted_count[0] += 1)

	_expect(not item.can_interact(actor) and item.get_refusal_reason(actor) == Interactable.REASON_WRONG_GROUP,
			"an actor outside user_group is refused with wrong_group")
	actor.add_to_group(&"player")
	_expect(item.can_interact(actor) and item.interact(actor) and interacted_count[0] == 1,
			"an actor in user_group and within interaction_range succeeds")

	actor.position = Vector3(2.4, 0.0, 0.0)
	_expect(not item.can_interact(actor) and item.get_refusal_reason(actor) == Interactable.REASON_OUT_OF_RANGE,
			"beyond interaction_range is refused with out_of_range")

	actor.position = Vector3(1.0, 2.0, 0.0)
	_expect(not item.can_interact(actor) and item.get_refusal_reason(actor) == Interactable.REASON_OUT_OF_RANGE,
			"beyond vertical_range is refused with out_of_range")

	actor.position = Vector3(1.0, 0.0, 0.0)
	item.enabled = false
	_expect(not item.can_interact(actor) and not item.interact(actor)
			and item.get_refusal_reason(actor) == Interactable.REASON_DISABLED
			and refused_reasons.back() == Interactable.REASON_DISABLED,
			"a disabled interactable refuses with disabled and does not emit interacted")
	item.enabled = true

	var other_view := SubViewport.new()
	other_view.own_world_3d = true
	_tree.root.add_child(other_view)
	var foreign_actor := Node3D.new()
	foreign_actor.add_to_group(&"player")
	other_view.add_child(foreign_actor)
	_expect(not item.can_interact(foreign_actor)
			and item.get_refusal_reason(foreign_actor) == Interactable.REASON_INVALID_ACTOR,
			"an actor in another 3D world is refused with invalid_actor")

	other_view.free()
	view.free()
	await _frames(1)


## Highlight overlay applies only to MeshInstance3D, picks up dynamically added meshes, and protects foreign overlays.
func _check_highlight_overlay_lifecycle() -> void:
	print("\n== interactables: highlight overlay apply, dynamic mesh discovery, and foreign overlay safety")
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)

	var host := Node3D.new()
	var mesh_plain := MeshInstance3D.new()
	mesh_plain.mesh = BoxMesh.new()
	host.add_child(mesh_plain)

	var prior_overlay := StandardMaterial3D.new()
	var mesh_prior := MeshInstance3D.new()
	mesh_prior.mesh = SphereMesh.new()
	mesh_prior.material_overlay = prior_overlay
	host.add_child(mesh_prior)

	var mesh_empty := MeshInstance3D.new()
	host.add_child(mesh_empty)

	var label := Label3D.new()
	label.text = "Sign"
	host.add_child(label)

	var sprite := Sprite3D.new()
	host.add_child(sprite)

	var particles := CPUParticles3D.new()
	host.add_child(particles)

	var item := Interactable.new()
	var highlight := StandardMaterial3D.new()
	item.highlight_material = highlight
	host.add_child(item)
	view.add_child(host)

	var hover_events: Array[bool] = []
	item.hover_changed.connect(func(hovered: bool) -> void: hover_events.append(hovered))

	item.set_hovered(true)
	_expect(mesh_plain.material_overlay == highlight and mesh_prior.material_overlay == highlight,
			"hover applies the highlight overlay to MeshInstance3D nodes with meshes")
	_expect(mesh_empty.material_overlay == null and label.material_overlay == null
			and sprite.material_overlay == null and particles.material_overlay == null,
			"hover skips empty MeshInstance3D, Label3D, Sprite3D, and particles")

	# Another system replaces mesh_plain's overlay mid-hover: unhovering must keep the foreign overlay.
	var foreign_overlay := StandardMaterial3D.new()
	mesh_plain.material_overlay = foreign_overlay
	item.set_hovered(false)
	_expect(mesh_plain.material_overlay == foreign_overlay and mesh_prior.material_overlay == prior_overlay,
			"unhover restores only overlays still owned by Interactable and leaves foreign overlays untouched")

	# A mesh added dynamically later (like a swapped character model) is picked up on the next hover.
	var dynamic_mesh := MeshInstance3D.new()
	dynamic_mesh.mesh = CylinderMesh.new()
	host.add_child(dynamic_mesh)
	item.set_hovered(true)
	var dynamic_highlighted := dynamic_mesh.material_overlay == highlight
	item.enabled = false
	_expect(dynamic_highlighted and dynamic_mesh.material_overlay == null and not item.is_hovered(),
			"dynamic meshes are discovered on hover and disabling restores their overlay cleanly")
	_expect(hover_events == [true, false, true, false], "hover_changed fires on every hover transition")

	view.free()
	await _frames(1)


## Overlapping interactables pick higher priority first; walls on occluder_mask block picking without self-occlusion.
func _check_priority_and_occlusion() -> void:
	print("\n== interactables: overlap priority and wall occlusion")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_tree.root.add_child(view)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.0, 8.0)
	view.add_child(cam)
	cam.look_at(Vector3(0.0, 1.0, 0.0))

	# Front object with lower priority + own solid StaticBody3D (must not self-occlude).
	var front_body := StaticBody3D.new()
	front_body.collision_layer = 1
	front_body.position = Vector3(0.0, 0.0, 0.2)
	var front_solid := CollisionShape3D.new()
	var front_solid_box := BoxShape3D.new()
	front_solid_box.size = Vector3(0.6, 1.2, 0.4)
	front_solid.shape = front_solid_box
	front_solid.position.y = 0.6
	front_body.add_child(front_solid)
	var low_item := _make_box_interactable(Vector3(1.2, 1.8, 1.8), 0)
	low_item.position.y = 0.9
	front_body.add_child(low_item)
	view.add_child(front_body)

	# Overlapping object whose front click face (z=0.95) lies between low_item's front (z=1.1) and front_body's solid
	# collider (z=0.4), so both click volumes overlap unoccluded along the camera ray.
	var back_host := Node3D.new()
	back_host.position = Vector3(0.0, 0.0, 0.25)
	var high_item := _make_box_interactable(Vector3(1.4, 1.8, 1.4), 5)
	high_item.position.y = 0.9
	back_host.add_child(high_item)
	view.add_child(back_host)

	var pointer := InteractablePointer.new()
	pointer.camera = cam
	pointer.change_cursor = false
	view.add_child(pointer)
	await _ticks(3)

	var aim := cam.unproject_position(Vector3(0.0, 0.9, 0.0))
	_expect(pointer.pick_at(aim) == high_item,
			"higher priority wins over a closer overlapping interactable")

	high_item.priority = 0
	_expect(pointer.pick_at(aim) == low_item,
			"equal priority picks the closer interactable without self-occluding on its own solid body")

	# Place a solid wall between the camera and both objects.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = Vector3(0.0, 1.0, 3.5)
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(4.0, 4.0, 0.4)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	view.add_child(wall)
	await _ticks(3)

	var blocked_pick := pointer.pick_at(aim)
	pointer.occluder_mask = 0
	var unblocked_pick := pointer.pick_at(aim)
	_expect(blocked_pick == null and unblocked_pick == low_item,
			"a wall on occluder_mask blocks hovering and clicking; occluder_mask 0 allows through")

	# Stationary cursor: changing enabled or priority under the cursor refreshes hover without mouse motion.
	wall.free()
	pointer.occluder_mask = 1
	low_item.enabled = false
	high_item.enabled = false
	var motion := InputEventMouseMotion.new()
	motion.position = aim
	view.push_input(motion)
	await _frames(3)
	var before_enable := pointer.get_hovered()
	low_item.enabled = true
	await _frames(2)
	var after_enable := pointer.get_hovered()
	high_item.enabled = true
	high_item.priority = 3
	await _frames(2)
	var after_priority := pointer.get_hovered()
	_expect(before_enable == null and after_enable == low_item and after_priority == high_item,
			"enabling an interactable or raising its priority under a stationary cursor refreshes hover automatically")

	view.free()
	await _frames(1)


## UI controls, hidden/captured mouse modes, and custom suppress_check block hover and restore cursor shape.
func _check_ui_and_suppression() -> void:
	print("\n== interactables: suppression over UI, hidden cursor, and custom gate")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	_tree.root.add_child(view)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.0, 6.0)
	view.add_child(cam)
	cam.look_at(Vector3.ZERO)

	var host := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	host.add_child(mesh)
	var item := _make_box_interactable(Vector3(2.0, 2.0, 2.0), 0)
	item.highlight_material = StandardMaterial3D.new()
	host.add_child(item)
	view.add_child(host)

	var pointer := InteractablePointer.new()
	pointer.camera = cam
	pointer.change_cursor = false
	var suppressed_flag := [false]
	pointer.suppress_check = func() -> bool: return suppressed_flag[0]
	view.add_child(pointer)
	await _ticks(3)

	var center := cam.unproject_position(Vector3.ZERO)
	pointer.mark_dirty()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	view.push_input(motion)
	await _frames(2)
	var hovered_open := pointer.get_hovered() == item and item.is_hovered()

	# Cover the viewport with a blocking UI panel: hover must clear.
	var blocker := ColorRect.new()
	blocker.size = Vector2(320, 240)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	view.add_child(blocker)
	await _frames(1)
	var over_ui := InputEventMouseMotion.new()
	over_ui.position = center + Vector2(1, 0)
	over_ui.global_position = over_ui.position
	view.push_input(over_ui)
	await _frames(2)
	var cleared_by_ui := pointer.get_hovered() == null and not item.is_hovered() and pointer.is_suppressed()
	blocker.free()
	await _frames(1)

	# Restore hover, then check suppress_check and hidden mouse mode.
	var off_ui := InputEventMouseMotion.new()
	off_ui.position = center
	off_ui.global_position = center
	view.push_input(off_ui)
	await _frames(2)
	var hovered_again := pointer.get_hovered() == item

	suppressed_flag[0] = true
	await _frames(2)
	var cleared_by_gate := pointer.get_hovered() == null and not item.is_hovered()
	suppressed_flag[0] = false
	await _frames(2)
	var restored_after_gate := pointer.get_hovered() == item

	# Frame throttling: stationary mouse, camera, and objects run no extra raycasts; camera or object motion refreshes.
	var count_idle_start := pointer.get_raycast_count()
	await _frames(8)
	var count_idle_end := pointer.get_raycast_count()
	cam.position.x += 0.2
	await _frames(2)
	var count_after_camera := pointer.get_raycast_count()
	host.position.x += 0.1
	await _frames(2)
	var count_after_object := pointer.get_raycast_count()

	var hidden_ok := true
	if DisplayServer.get_name() != "headless":
		var previous_mode := Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		await _frames(2)
		hidden_ok = pointer.get_hovered() == null and pointer.is_suppressed()
		Input.mouse_mode = previous_mode

	_expect(hovered_open and cleared_by_ui and hovered_again,
			"blocking UI clears hover and moving off UI restores hover")
	_expect(cleared_by_gate and restored_after_gate, "suppress_check suppresses hover cleanly")
	if DisplayServer.get_name() == "headless":
		print("  a hidden cursor: not checked headless, where the display server keeps the cursor visible")
	else:
		_expect(hidden_ok, "a hidden cursor suppresses hover")
	_expect(count_idle_end == count_idle_start and count_after_camera > count_idle_end
			and count_after_object > count_after_camera,
			"stationary scene runs no redundant raycasts while camera or target movement triggers a refresh")

	view.free()
	await _frames(1)


## ClickToInteract: immediate activation in range, repeat click keeps path, hold on object never steers, all cancels.
func _check_click_to_interact_unit() -> void:
	print("\n== interactables: ClickToInteract immediate, repeat click, no STEER on hold, and cancellations")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	_tree.root.add_child(view)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 8.0, 10.0)
	view.add_child(cam)
	cam.look_at(Vector3(3.0, 0.0, 0.0))

	var body := Node3D.new()
	body.add_to_group(&"player")
	var mover := NavigationMover.new()
	mover.use_navigation = false
	body.add_child(mover)
	view.add_child(body)

	var move_input := PointClickMoveInput.new()
	move_input.mover = mover
	move_input.camera = cam
	view.add_child(move_input)

	var pointer := InteractablePointer.new()
	pointer.camera = cam
	pointer.occluder_mask = 0
	pointer.change_cursor = false
	view.add_child(pointer)

	var adapter := ClickToInteract.new()
	adapter.pointer = pointer
	adapter.move_input = move_input
	adapter.mover = mover
	adapter.check_navigation_reachability = false
	view.add_child(adapter)

	var host := Node3D.new()
	host.position = Vector3(6.0, 0.0, 0.0)
	var item := _make_box_interactable(Vector3(1.6, 2.0, 1.6), 0)
	item.interaction_range = 1.5
	host.add_child(item)
	view.add_child(host)
	await _ticks(3)

	var activations := [0]
	var destination_changes := [0]
	var cancellations := [0]
	item.interacted.connect(func(_who: Node3D) -> void: activations[0] += 1)
	mover.destination_changed.connect(func(_point: Vector3) -> void: destination_changes[0] += 1)
	adapter.approach_cancelled.connect(func(_target: Interactable) -> void: cancellations[0] += 1)

	# 1. Immediate activation when already within range: no move_to issued.
	body.position = Vector3(5.2, 0.0, 0.0)
	var handled_near := adapter.request_interact(item)
	_expect(handled_near and activations[0] == 1 and destination_changes[0] == 0
			and adapter.get_pending_target() == null,
			"clicking an interactable already in range activates immediately without moving")

	# 2. Distant click starts approach; repeated click on the same target does not restart the path.
	body.position = Vector3.ZERO
	adapter.request_interact(item)
	var changes_after_first: int = destination_changes[0]
	adapter.request_interact(item)
	_expect(adapter.get_pending_target() == item and changes_after_first == 1
			and destination_changes[0] == changes_after_first,
			"repeating a click on the same target during approach does not restart the navigation path")

	# 3. Cancel via external ground destination_changed.
	mover.move_to(Vector3(0.0, 0.0, 4.0))
	_expect(adapter.get_pending_target() == null and cancellations[0] == 1,
			"a new ground destination cancels the pending approach")

	# 4. Cancel via movement steering (destination_cancelled).
	adapter.request_interact(item)
	mover.steer(Vector3.RIGHT)
	_expect(adapter.get_pending_target() == null and cancellations[0] == 2,
			"steering cancels the pending approach")
	mover.stop()

	# 5. Cancel when target becomes disabled mid-approach.
	adapter.request_interact(item)
	item.enabled = false
	await _ticks(2)
	_expect(adapter.get_pending_target() == null and cancellations[0] == 3,
			"disabling the target mid-approach cancels the approach")
	item.enabled = true

	# 6. Cancel when target is freed mid-approach (no errors).
	var temp_host := Node3D.new()
	temp_host.position = Vector3(6.0, 0.0, 2.0)
	var temp_item := _make_box_interactable(Vector3(1.0, 1.0, 1.0), 0)
	temp_host.add_child(temp_item)
	view.add_child(temp_host)
	await _ticks(2)
	var errors_before := _error_count()
	adapter.request_interact(temp_item)
	temp_host.free()
	await _ticks(2)
	_expect(adapter.get_pending_target() == null and cancellations[0] == 4 and _error_count() == errors_before,
			"freeing a pending target cancels safely with zero errors")

	# 7. Cancel when adapter is disabled or cancel() called (hero disabled / level change).
	adapter.request_interact(item)
	adapter.enabled = false
	_expect(adapter.get_pending_target() == null and cancellations[0] == 5,
			"disabling ClickToInteract cancels any pending approach")
	adapter.enabled = true

	# 8. Holding LMB on an interactable must not trigger PointClickMoveInput STEER or destination_picked.
	var picked_ground := [0]
	move_input.destination_picked.connect(func(_point: Vector3) -> void: picked_ground[0] += 1)
	var screen := cam.unproject_position(host.global_position)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = screen
	press.global_position = screen
	move_input._unhandled_input(press)
	await _ticks(20)
	_expect(not move_input.is_holding() and picked_ground[0] == 0 and adapter.get_pending_target() == item,
			"holding LMB on an interactable does not activate STEER hold or ground destination_picked")
	adapter.cancel()

	# 9. Unreachable interactable on world.tscn's navmesh is refused with REASON_UNREACHABLE without starting a run.
	var level := _levels.get_current_level()
	var unreachable_host := Node3D.new()
	unreachable_host.position = Vector3(140.0, 0.0, 140.0)
	var unreachable_item := _make_box_interactable(Vector3(1.5, 2.0, 1.5), 0)
	unreachable_item.interaction_range = 1.5
	unreachable_host.add_child(unreachable_item)
	level.add_child(unreachable_host)
	await _ticks(3)
	var click_adapter := _hero.click_to_interact
	var refused_unreachable: Array[StringName] = []
	var on_refused := func(_who: Node3D, reason: StringName) -> void: refused_unreachable.append(reason)
	unreachable_item.interaction_refused.connect(on_refused)
	_mover.stop()
	var unreachable_handled := click_adapter.request_interact(unreachable_item)
	_expect(unreachable_handled and refused_unreachable == [Interactable.REASON_UNREACHABLE]
			and not _mover.has_destination() and click_adapter.get_pending_target() == null,
			"an unreachable interactable is refused with unreachable without sending the hero into a wall")
	unreachable_host.free()

	view.free()
	await _frames(1)


## Configuration warnings on Interactable, InteractablePointer, and ClickToInteract.
func _check_configuration_warnings() -> void:
	print("\n== interactables: configuration warnings")
	var item := Interactable.new()
	item.collision_layer = 0
	var warnings := " ".join(item._get_configuration_warnings())
	_expect("CollisionShape3D" in warnings and "Collision Layer" in warnings and "Highlight Target" in warnings,
			"an unconfigured Interactable reports missing shape, layer, and highlight root")
	var host := Node3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	item.collision_layer = Interactable.DEFAULT_CLICK_LAYER
	item.add_child(shape)
	host.add_child(item)
	_expect(item._get_configuration_warnings().is_empty(),
			"a properly configured Interactable clears all warnings")
	_tree.root.add_child(host)
	var marker := Marker3D.new()
	marker.position = Vector3(4.0, 0.0, 0.0)
	host.add_child(marker)
	item.approach_point = marker
	var far_marker_warn := " ".join(item._get_configuration_warnings())
	marker.position = Vector3(1.2, 0.0, 0.0)
	var near_marker_warn := item._get_configuration_warnings()
	item.track_proximity = true
	item.user_group = &""
	var empty_group_warn := " ".join(item._get_configuration_warnings())
	_expect("Approach Point" in far_marker_warn and near_marker_warn.is_empty()
			and "User Group" in empty_group_warn,
			"Interactable warns on out-of-range approach_point and track_proximity without user_group or area")
	host.free()

	var pointer := InteractablePointer.new()
	pointer.interactable_mask = 0
	_expect(not pointer._get_configuration_warnings().is_empty(),
			"InteractablePointer warns when interactable_mask is zero")
	pointer.interactable_mask = Interactable.DEFAULT_CLICK_LAYER
	_expect(pointer._get_configuration_warnings().is_empty(),
			"InteractablePointer clears warnings when interactable_mask is non-zero")
	pointer.free()

	var adapter := ClickToInteract.new()
	_expect(adapter._get_configuration_warnings().size() == 3,
			"an unwired ClickToInteract warns for pointer, move_input, and mover")
	adapter.free()


## Real world.tscn: distant click on lever approaches and toggles once; ground click near lever runs normally.
func _check_world_lever_and_ground() -> void:
	print("\n== world.tscn: distant click on lever vs ground click near lever")
	var level := _levels.get_current_level()
	var lever := level.get_node("Things/Lever") as DemoLever
	var brazier := lever.brazier
	lever.on = false
	brazier.lit = false
	await _teleport(lever.global_position + Vector3(-5.5, 0.0, 2.5))
	await _settle_camera()

	var pulls := [0]
	var on_pulled := func(_on: bool) -> void: pulls[0] += 1
	lever.pulled.connect(on_pulled)

	var lever_screen := _camera.unproject_position(lever.global_position + Vector3(0.0, 0.6, 0.0))
	_send_motion(lever_screen, Vector2.ZERO)
	await _frames(3)
	var stone := lever.get_node("Mechanism/DressedStone") as MeshInstance3D
	var highlighted_on_hover := stone.material_overlay != null

	_send_button(MOUSE_BUTTON_LEFT, true, lever_screen)
	await _ticks(3)
	_send_button(MOUSE_BUTTON_LEFT, false, lever_screen)
	var marker_seen := false
	for tick in 360:
		await _tree.physics_frame
		marker_seen = marker_seen or _marker.visible
		if pulls[0] > 0:
			break
	await _ticks(25)
	_expect(highlighted_on_hover, "hovering the lever highlights its meshes")
	_expect(pulls[0] == 1 and lever.on and brazier.lit and not marker_seen,
			"distant click on lever walks up and toggles lever and brazier once with no ground marker")

	# Clicking ground 1.5 m beside the lever must perform normal click-to-move without toggling the lever again.
	var nearby_ground := lever.global_position + Vector3(-1.6, 0.0, 1.4)
	var ground_screen := _camera.unproject_position(nearby_ground)
	_send_motion(ground_screen, Vector2.ZERO)
	await _frames(2)
	var unhovered := _hero.interactable_pointer.get_hovered() == null
	_send_button(MOUSE_BUTTON_LEFT, true, ground_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, ground_screen)
	await _ticks(6)
	_expect(unhovered and _marker.visible and _mover.has_destination() and pulls[0] == 1,
			"clicking ground beside the lever runs normally, shows the ground marker, and does not pull the lever")
	lever.pulled.disconnect(on_pulled)
	lever.on = false
	brazier.lit = false
	_mover.stop()
	await _teleport(Vector3.ZERO)


## Real world.tscn: a solid wall placed between the camera and the lever blocks hovering and clicking.
func _check_world_wall_blocks_lever() -> void:
	print("\n== world.tscn: wall in front of the lever blocks hover and click")
	var level := _levels.get_current_level()
	var lever := level.get_node("Things/Lever") as DemoLever
	lever.on = false
	lever.brazier.lit = false
	await _teleport(lever.global_position + Vector3(-5.0, 0.0, 2.0))
	await _settle_camera()

	var target_point := lever.global_position + Vector3(0.0, 0.6, 0.0)
	var stone := lever.get_node("Mechanism/DressedStone") as MeshInstance3D
	_send_motion(_camera.unproject_position(target_point), Vector2.ZERO)
	await _frames(3)
	# The same aim without the wall hovers the lever: the aim itself is right.
	var highlighted_without_wall := stone.material_overlay != null
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = _camera.global_position.lerp(target_point, 0.5)
	var wall_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 6.0, 0.5)
	wall_shape.shape = box
	wall.add_child(wall_shape)
	level.add_child(wall)
	wall.look_at(target_point)
	await _ticks(3)

	var lever_screen := _camera.unproject_position(target_point)
	_send_motion(lever_screen, Vector2.ZERO)
	await _frames(3)
	var highlighted_behind_wall := stone.material_overlay != null
	_send_button(MOUSE_BUTTON_LEFT, true, lever_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, lever_screen)
	await _ticks(20)
	var click_to_interact := _hero.get(&"click_to_interact") as ClickToInteract
	var pending := click_to_interact.get_pending_target() if click_to_interact != null else null
	_expect(highlighted_without_wall, "without the wall the same aim highlights the lever")
	_expect(not highlighted_behind_wall and pending == null and not lever.on,
			"a wall between camera and lever prevents hover highlight and distant click interaction")

	wall.free()
	_mover.stop()
	await _teleport(Vector3.ZERO)


## Real world.tscn: brazier is non-interactive (lever-only); distant click on portal approaches and requests travel.
func _check_world_brazier_and_portal() -> void:
	print("\n== world.tscn: non-interactive brazier and distant portal click")
	var level := _levels.get_current_level()
	var brazier := level.get_node("Things/Brazier") as DemoBrazier
	brazier.lit = false
	await _teleport(brazier.global_position + Vector3(-5.0, 0.0, 1.0))
	await _settle_camera()

	var brazier_screen := _camera.unproject_position(brazier.global_position + Vector3(0.0, 0.6, 0.0))
	_send_motion(brazier_screen, Vector2.ZERO)
	await _frames(3)
	var brazier_hovered := _hero.interactable_pointer.get_hovered() != null
	_send_button(MOUSE_BUTTON_LEFT, true, brazier_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, brazier_screen)
	await _ticks(30)
	_mover.stop()
	_expect(brazier.find_children("*", "Interactable", true, false).is_empty()
			and not brazier_hovered and not brazier.lit,
			"brazier is not directly interactive: hovering and clicking do not intercept or light it")

	# Portal: prevent actual scene transition so we verify travel_requested cleanly.
	var portal := level.get_node("Travel/IslandPad") as LevelPortal
	var previous_change := _levels.portals_change_level
	_levels.portals_change_level = false
	var requested := [0]
	var on_travel := func(which: LevelPortal) -> void:
		if which == portal:
			requested[0] += 1
	_levels.portal_travel_requested.connect(on_travel)
	await _teleport(portal.global_position + Vector3(0.0, 0.0, 5.5))
	await _settle_camera()
	var portal_interactable := portal.get_node("Interactable") as Interactable
	var gap_screen := _camera.unproject_position(portal.global_position + Vector3(0.0, 1.8, 0.0))
	_send_motion(gap_screen, Vector2.ZERO)
	await _frames(2)
	var gap_hovered := _hero.interactable_pointer.get_hovered() == portal_interactable
	var crystal_screen := _camera.unproject_position(
			(portal.get_node("Interactable/CrystalShape") as Node3D).global_position)
	_send_motion(crystal_screen, Vector2.ZERO)
	await _frames(2)
	var crystal_hovered := _hero.interactable_pointer.get_hovered() == portal_interactable
	_expect(not gap_hovered and crystal_hovered,
			"portal hover matches the crystal and skips the empty air gap above the pad")

	var portal_screen := _camera.unproject_position(portal.global_position + Vector3(0.0, 0.2, 0.0))
	_send_motion(portal_screen, Vector2.ZERO)
	await _frames(2)
	_send_button(MOUSE_BUTTON_LEFT, true, portal_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, portal_screen)
	await _wait_until(func() -> bool: return requested[0] > 0, 360)
	await _ticks(10)
	_expect(requested[0] == 1, "clicking the portal from afar walks onto the pad and requests travel once")
	# The hero dissolved before the request and waits for a change that does not come here: it is brought back.
	_main.call(&"cancel_hero_leaving")
	_levels.portal_travel_requested.disconnect(on_travel)
	_levels.portals_change_level = previous_change
	_mover.stop()
	await _teleport(Vector3.ZERO)


## Real world.tscn: distant click on the patrolling knight chases him and triggers his greeting once.
func _check_world_patrol_chase() -> void:
	print("\n== world.tscn: distant click chases moving patrol NPC")
	var level := _levels.get_current_level()
	var knight := level.get_node("NavigationRegion3D/Characters/Knight") as PatrolActor
	var subtitles := _main.get_node("Hud/Subtitles") as SubtitleDisplay
	subtitles.clear()
	knight.controller.stop()
	knight.character.teleport(knight.global_position)
	await _teleport(knight.global_position + Vector3(0.0, 0.0, 5.0))
	await _settle_camera()

	var speeches := [0]
	var on_speech := func(_speaker: String, _line: String) -> void: speeches[0] += 1
	knight.speech_requested.connect(on_speech)
	knight.controller.enabled = true
	knight.controller.restart()
	await _ticks(15)

	var knight_screen := _camera.unproject_position(knight.character.global_position + Vector3(0.0, 1.0, 0.0))
	_send_motion(knight_screen, Vector2.ZERO)
	await _frames(2)
	_send_button(MOUSE_BUTTON_LEFT, true, knight_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, knight_screen)
	await _wait_until(func() -> bool: return speeches[0] > 0, 480)
	await _ticks(10)
	_expect(speeches[0] == 1 and subtitles.visible,
			"clicking the patrolling knight from afar chases him and triggers his speech subtitle once")

	knight.speech_requested.disconnect(on_speech)
	knight.controller.stop()
	knight.character.teleport(knight.global_position)
	subtitles.clear()
	_mover.stop()
	await _teleport(Vector3.ZERO)


## Interaction mode setting: Mouse only hides prompt/E while keeping mouse clicks (including portals); switching back
## restores the prompt immediately; Key only disables hover/highlight/mouse clicks while keeping E prompts.
func _check_interaction_modes() -> void:
	print("\n== world.tscn: interaction modes (both, mouse only, key only)")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var level := _levels.get_current_level()
	var lever := level.get_node("Things/Lever") as DemoLever
	var portal := level.get_node("Travel/IslandPad") as LevelPortal
	var prompt: ActionPrompt = _main.get_node("Hud/ActionPrompt")
	lever.on = false
	lever.brazier.lit = false

	# 1. Mouse only: prompt hidden and E ignored while standing by lever; switching back shows prompt immediately.
	await _teleport(lever.global_position + Vector3(-1.2, 0.0, 0.0))
	await _ticks(4)
	settings.set_value(GameSettings.INTERACTION_MODE, GameSettings.InteractionMode.MOUSE_ONLY)
	await _frames(2)
	var hidden_in_mouse_only := not prompt.visible and not prompt.enabled
	_send_key(KEY_E)
	await _ticks(3)
	var key_ignored_in_mouse_only := not lever.on

	# Portal distant click still triggers travel in Mouse only mode without ActionPrompt.enabled.
	var previous_change := _levels.portals_change_level
	_levels.portals_change_level = false
	var portal_requests := [0]
	var on_travel := func(which: LevelPortal) -> void:
		if which == portal:
			portal_requests[0] += 1
	_levels.portal_travel_requested.connect(on_travel)
	await _teleport(portal.global_position + Vector3(0.0, 0.0, 5.5))
	await _settle_camera()
	var portal_screen := _camera.unproject_position(portal.global_position + Vector3(0.0, 0.2, 0.0))
	_send_motion(portal_screen, Vector2.ZERO)
	await _frames(2)
	_send_button(MOUSE_BUTTON_LEFT, true, portal_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, portal_screen)
	await _wait_until(func() -> bool: return portal_requests[0] > 0, 360)
	_main.call(&"cancel_hero_leaving")
	_levels.portal_travel_requested.disconnect(on_travel)
	_levels.portals_change_level = previous_change
	_mover.stop()

	# Stand at lever in Mouse only, then switch back to Both: prompt and nearby highlight must reappear immediately.
	var stone := lever.get_node("Mechanism/DressedStone") as MeshInstance3D
	await _teleport(lever.global_position + Vector3(-1.2, 0.0, 0.0))
	await _ticks(4)
	var still_hidden := not prompt.visible and stone.material_overlay == null
	settings.set_value(GameSettings.INTERACTION_MODE, GameSettings.InteractionMode.BOTH)
	await _frames(2)
	var restored_in_both := prompt.visible and prompt.enabled and stone.material_overlay != null
	# Hovering and unhovering the lever while standing next to it must keep the nearby highlight intact.
	var lever_near_screen := _camera.unproject_position(lever.global_position + Vector3(0.0, 0.6, 0.0))
	_send_motion(lever_near_screen, Vector2.ZERO)
	await _frames(2)
	_send_motion(Vector2(10.0, 10.0), Vector2.ZERO)
	await _frames(2)
	var kept_after_unhover := stone.material_overlay != null
	settings.set_value(GameSettings.HIGHLIGHT_NEARBY, false)
	await _frames(2)
	var cleared_when_setting_off := prompt.visible and stone.material_overlay == null
	settings.set_value(GameSettings.HIGHLIGHT_NEARBY, true)
	await _frames(2)
	var lit_when_setting_on := stone.material_overlay != null
	_send_key(KEY_E)
	await _ticks(3)
	var key_works_in_both := lever.on
	lever.on = false
	lever.brazier.lit = false
	_expect(hidden_in_mouse_only and key_ignored_in_mouse_only and portal_requests[0] == 1,
			"Mouse only hides the prompt and ignores E while keeping distant mouse clicks including portals")
	_expect(still_hidden and restored_in_both and kept_after_unhover and cleared_when_setting_off
			and lit_when_setting_on and key_works_in_both,
			"switching to Both restores prompt and nearby highlight, survives mouse unhover, and obeys the toggle")

	# 2. Key only: no hover highlight or LMB intercept from afar, while standing nearby highlights and allows E.
	settings.set_value(GameSettings.INTERACTION_MODE, GameSettings.InteractionMode.KEY_ONLY)
	await _teleport(lever.global_position + Vector3(-5.0, 0.0, 2.0))
	await _settle_camera()
	var lever_screen := _camera.unproject_position(lever.global_position + Vector3(0.0, 0.6, 0.0))
	_send_motion(lever_screen, Vector2.ZERO)
	await _frames(3)
	var no_hover_in_key_only := _hero.interactable_pointer.get_hovered() == null and stone.material_overlay == null
	_send_button(MOUSE_BUTTON_LEFT, true, lever_screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, lever_screen)
	await _ticks(15)
	var no_approach_in_key_only := _hero.click_to_interact.get_pending_target() == null and not lever.on
	_mover.stop()
	await _teleport(lever.global_position + Vector3(-1.2, 0.0, 0.0))
	await _ticks(4)
	var prompt_in_key_only := prompt.visible and stone.material_overlay != null
	_send_key(KEY_E)
	await _ticks(3)
	var key_works_in_key_only := lever.on
	# Stepping onto the portal in Key only also highlights the portal model while on the pad.
	var portal_crystal := portal.get_node("Model/Crystal/Crystal") as MeshInstance3D
	await _teleport(portal.global_position)
	await _ticks(4)
	var portal_nearby_lit := portal_crystal.material_overlay != null and stone.material_overlay == null
	await _teleport(Vector3.ZERO)
	await _ticks(4)
	var portal_nearby_cleared := portal_crystal.material_overlay == null
	_expect(no_hover_in_key_only and no_approach_in_key_only and prompt_in_key_only and key_works_in_key_only
			and portal_nearby_lit and portal_nearby_cleared,
			"Key only blocks mouse hover/clicks from afar while highlighting nearby lever/portal for E")

	settings.set_value(GameSettings.INTERACTION_MODE, GameSettings.InteractionMode.BOTH)
	settings.set_value(GameSettings.HIGHLIGHT_NEARBY, true)
	lever.on = false
	lever.brazier.lit = false
	_mover.stop()
	await _teleport(Vector3.ZERO)


## Dynamic nearby selection: higher priority wins first; within equal priority, closer horizontal distance wins with
## hysteresis and facing tie-breaking, transferring both ActionPrompt and highlight overlay live inside overlaps.
func _check_overlapping_nearby_selection() -> void:
	print("\n== interactables: dynamic nearby overlap selection (priority, distance, hysteresis, facing)")
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)

	var left_item := _make_box_interactable(Vector3.ONE, 0)
	left_item.position = Vector3(-1.0, 0.0, 0.0)
	var right_item := _make_box_interactable(Vector3.ONE, 0)
	right_item.position = Vector3(1.0, 0.0, 0.0)
	var actor := Node3D.new()
	view.add_child(left_item)
	view.add_child(right_item)
	view.add_child(actor)
	await _frames(1)
	var anchors := PackedVector3Array([left_item.get_range_anchor(), right_item.get_range_anchor()])
	var equal := PackedInt32Array([0, 0])

	# Closer horizontal distance wins at equal priority (0 is the left item, 1 the right one).
	var pick_left := Interactable.pick_nearby(anchors, equal, Vector3(-0.4, 0.0, 0.0))
	var pick_right := Interactable.pick_nearby(anchors, equal, Vector3(0.4, 0.0, 0.0), Vector3.ZERO, pick_left)
	# Hysteresis keeps current near the midpoint when facing is orthogonal.
	var held_by_hysteresis := Interactable.pick_nearby(anchors, equal, Vector3(0.03, 0.0, 0.0), Vector3.FORWARD, 0)
	# Exact midpoint tie follows actor_forward.
	var faced_left := Interactable.pick_nearby(anchors, equal, Vector3.ZERO, Vector3.LEFT, 1)
	var faced_right := Interactable.pick_nearby(anchors, equal, Vector3.ZERO, Vector3.RIGHT, 0)
	# Higher priority beats closer distance immediately.
	var prio_wins := Interactable.pick_nearby(anchors, PackedInt32Array([0, 5]), Vector3(-0.7, 0.0, 0.0),
			Vector3.ZERO, 0)
	var none := Interactable.pick_nearby(PackedVector3Array(), PackedInt32Array(), Vector3.ZERO)
	var mismatched := Interactable.pick_nearby(anchors, PackedInt32Array([0]), Vector3.ZERO)
	_expect(pick_left == 0 and pick_right == 1 and held_by_hysteresis == 0 and faced_left == 0 and faced_right == 1
			and prio_wins == 1 and none == -1 and mismatched == -1,
			"pick_nearby resolves priority, closer distance, hysteresis, and facing tie-breaks")
	view.free()
	await _frames(1)

	# Live world.tscn check with two overlapping DemoLevers: highlight, prompt, and E all follow the dynamic winner.
	var level := _levels.get_current_level()
	var lever_scene := load("res://shared/world/levels/world/brazier/brazier_lever.tscn") as PackedScene
	var lever_a := lever_scene.instantiate() as DemoLever
	var lever_b := lever_scene.instantiate() as DemoLever
	lever_a.position = Vector3(-5.6, 0.0, 0.5)
	lever_b.position = Vector3(-3.4, 0.0, 0.5)
	lever_a.interactable.interaction_range = 2.2
	lever_b.interactable.interaction_range = 2.2
	level.add_child(lever_a)
	level.add_child(lever_b)
	await _ticks(3)

	var prompt: ActionPrompt = _main.get_node("Hud/ActionPrompt")
	var stone_a := lever_a.get_node("Mechanism/DressedStone") as MeshInstance3D
	var stone_b := lever_b.get_node("Mechanism/DressedStone") as MeshInstance3D
	await _teleport(Vector3(-5.0, 0.0, 0.5))
	await _ticks(4)
	var selected_a := prompt.get_offer() == lever_a.interactable and stone_a.material_overlay != null \
			and stone_b.material_overlay == null
	_send_key(KEY_E)
	await _ticks(3)
	var pulled_only_a := lever_a.on and not lever_b.on

	# Move inside overlap closer to lever B: prompt and highlight switch live to B and E pulls B only.
	await _teleport(Vector3(-4.0, 0.0, 0.5))
	await _ticks(4)
	var selected_b := prompt.get_offer() == lever_b.interactable and stone_b.material_overlay != null \
			and stone_a.material_overlay == null
	_send_key(KEY_E)
	await _ticks(3)
	var pulled_b := lever_a.on and lever_b.on

	# Raising lever A priority while standing closer to lever B switches selection and highlight to A.
	lever_a.interactable.priority = 5
	await _ticks(3)
	var prio_switched_to_a := prompt.get_offer() == lever_a.interactable and stone_a.material_overlay != null \
			and stone_b.material_overlay == null
	_expect(selected_a and pulled_only_a and selected_b and pulled_b and prio_switched_to_a,
			"overlapping levers switch highlight, prompt, and E activation live by distance and priority")

	lever_a.free()
	lever_b.free()
	await _teleport(Vector3.ZERO)
	await _ticks(3)


## Seeded invariants (seeds 1..130): randomized overlap priorities, occlusions, foreign material overlays, and
## mid-approach cancellations leave zero stale highlights, zero dangling targets, and zero engine errors.
func _check_seeded_invariants() -> void:
	print("\n== interactables: seeded invariants (seeds 1..130)")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_tree.root.add_child(view)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.0, 10.0)
	view.add_child(cam)
	cam.look_at(Vector3(0.0, 1.0, 0.0))

	var body := Node3D.new()
	body.add_to_group(&"player")
	var mover := NavigationMover.new()
	mover.use_navigation = false
	body.add_child(mover)
	view.add_child(body)

	var move_input := PointClickMoveInput.new()
	move_input.mover = mover
	move_input.camera = cam
	view.add_child(move_input)

	var highlight := StandardMaterial3D.new()
	var foreign_overlay := StandardMaterial3D.new()
	var pointer := InteractablePointer.new()
	pointer.camera = cam
	pointer.default_highlight_material = highlight
	pointer.change_cursor = false
	view.add_child(pointer)

	var adapter := ClickToInteract.new()
	adapter.pointer = pointer
	adapter.move_input = move_input
	adapter.mover = mover
	adapter.check_navigation_reachability = false
	view.add_child(adapter)

	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = Vector3(0.0, 1.0, 5.0)
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(6.0, 6.0, 0.3)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	view.add_child(wall)

	var errors_before := _error_count()
	var failures := 0
	var rng := RandomNumberGenerator.new()
	var aim := cam.unproject_position(Vector3(0.0, 1.0, 0.0))

	for seed_value in range(1, 131):
		rng.seed = seed_value
		var count := rng.randi_range(2, 4)
		var hosts: Array[Node3D] = []
		var items: Array[Interactable] = []
		var meshes: Array[MeshInstance3D] = []
		var base_overlays: Array[Material] = []
		var occluded := rng.randf() < 0.25
		wall_shape.disabled = not occluded

		var best_item: Interactable = null
		var best_priority := -100000
		var best_z := -100000.0
		for slot_index in count:
			var depth := 2.4 - slot_index * 0.7 - rng.randf_range(0.0, 0.25)
			var prio := rng.randi_range(-2, 4)
			var is_enabled := rng.randf() > 0.2
			var host := Node3D.new()
			host.position = Vector3(0.0, 1.0, depth)
			var mesh := MeshInstance3D.new()
			mesh.mesh = BoxMesh.new()
			var initial_overlay: Material = foreign_overlay if rng.randf() < 0.3 else null
			mesh.material_overlay = initial_overlay
			host.add_child(mesh)
			var item := _make_box_interactable(Vector3(2.2, 2.2, 0.35), prio)
			item.enabled = is_enabled
			item.interaction_range = 1.5
			host.add_child(item)
			view.add_child(host)
			hosts.append(host)
			items.append(item)
			meshes.append(mesh)
			base_overlays.append(initial_overlay)
			if not occluded and is_enabled:
				if best_item == null or prio > best_priority or (prio == best_priority and depth > best_z):
					best_item = item
					best_priority = prio
					best_z = depth

		await _ticks(2)
		var picked := pointer.pick_at(aim)
		if picked != best_item:
			failures += 1
		if picked != null:
			picked.set_hovered(true, highlight)
			var picked_index := items.find(picked)
			var swap_foreign := rng.randf() < 0.35
			if swap_foreign:
				meshes[picked_index].material_overlay = foreign_overlay
			body.position = Vector3(-8.0, 0.0, 0.0)
			adapter.request_interact(picked)
			var cancel_mode := seed_value % 4
			if cancel_mode == 0:
				picked.enabled = false
			elif cancel_mode == 1:
				mover.move_to(Vector3(4.0, 0.0, 0.0))
			elif cancel_mode == 2:
				hosts[picked_index].free()
			else:
				adapter.cancel()
			await _ticks(1)
			if adapter.get_pending_target() != null:
				failures += 1
			if cancel_mode != 2:
				picked.set_hovered(false)
				var expected_overlay: Material = foreign_overlay if swap_foreign else base_overlays[picked_index]
				if meshes[picked_index].material_overlay != expected_overlay:
					failures += 1
		for cleanup_index in hosts.size():
			if is_instance_valid(hosts[cleanup_index]):
				hosts[cleanup_index].free()
		mover.stop()
		pointer.clear_hover()

	_expect(failures == 0 and _error_count() == errors_before,
			"all 130 randomized interactable seeds preserve priority, occlusion, overlays, and cancellations cleanly")
	view.free()
	await _frames(1)


## Dedicated Interaction Yard showcase level: reachable via YardPad on world.tscn, demonstrates all 8 station
## configurations (equal priority, priority override, nested zones, custom approach point, wall occlusion,
## disabled and unreachable, three-way overlap, proximity area), and returns cleanly via HomePad.
func _check_interaction_yard_level() -> void:
	print("\n== interact_yard.tscn: showcase level travel and all 8 station configurations")
	var meadow := _levels.get_current_level()
	var yard_pad := meadow.get_node_or_null("Travel/YardPad") as LevelPortal
	_expect(yard_pad != null and yard_pad.target_level == YARD_LEVEL,
			"world.tscn exposes YardPad leading to interact_yard.tscn")
	if yard_pad == null:
		return

	# Travel as the player does: stand on the pad and use it with the interact key.
	await _use_pad(yard_pad)
	var yard := _levels.get_current_level()
	_expect(yard != null and yard.scene_file_path == YARD_LEVEL,
			"standing on YardPad and pressing the interact key takes the hero to interact_yard.tscn")
	if yard == null or yard.scene_file_path != YARD_LEVEL:
		return

	# A whole party can arrive in one physics step. Reserve the places before any of the bodies move.
	var arrival := SpawnPoint.find(yard)
	var places: Array[Vector3] = []
	for index in 8:
		var place := SpawnPoint.find_free_place_around(arrival, arrival.global_transform, _player,
				_player.global_basis, [], arrival.spacing)
		if place.is_finite() and not places.has(place):
			places.append(place)
	_expect(places.size() == 8 and places[0].is_equal_approx(arrival.global_position),
			"the yard has eight distinct arrival spots starting at the marker")

	var stations := yard.get_node("NavigationRegion3D/Stations")
	var lever_1a := stations.get_node("Station1Equal/Lever1A") as DemoLever
	var lever_1b := stations.get_node("Station1Equal/Lever1B") as DemoLever
	var lever_2a := stations.get_node("Station2Priority/Lever2A") as DemoLever
	var lever_2b := stations.get_node("Station2Priority/Lever2B") as DemoLever
	var lever_3a := stations.get_node("Station3Nested/Lever3A") as DemoLever
	var lever_3b := stations.get_node("Station3Nested/Lever3B") as DemoLever
	var lever_4 := stations.get_node("Station4Approach/Lever4") as DemoLever
	var approach_4 := stations.get_node("Station4Approach/ApproachPoint") as Marker3D
	var lever_5 := stations.get_node("Station5Wall/Lever5") as DemoLever
	var lever_6d := stations.get_node("Station6Blocked/Lever6Disabled") as DemoLever
	var lever_6u := stations.get_node("Station6Blocked/Lever6Unreachable") as DemoLever
	var lever_7a := stations.get_node("Station7ThreeWay/Lever7A") as DemoLever
	var lever_7b := stations.get_node("Station7ThreeWay/Lever7B") as DemoLever
	var lever_7c := stations.get_node("Station7ThreeWay/Lever7C") as DemoLever
	var lever_8 := stations.get_node("Station8Proximity/Lever8") as DemoLever
	var pad_8 := stations.get_node("Station8Proximity/ActivationPad") as Area3D

	# Station 1 (equal priority): closer lever wins nearby highlight.
	await _teleport(Vector3(-11.5, 0.0, 4.4))
	await _ticks(4)
	var s1_left := lever_1a.interactable.is_highlighted() and not lever_1b.interactable.is_highlighted()
	await _teleport(Vector3(-10.5, 0.0, 4.4))
	await _ticks(4)
	var s1_right := lever_1b.interactable.is_highlighted() and not lever_1a.interactable.is_highlighted()
	_expect(s1_left and s1_right, "Station 1 (equal priority): closer lever receives nearby highlight")

	# Station 2 (different priority): priority 5 beats priority 0 even when standing closer to Lever2A.
	await _teleport(Vector3(-0.7, 0.0, 4.4))
	await _ticks(4)
	var s2_prio := lever_2b.interactable.is_highlighted() and not lever_2a.interactable.is_highlighted()
	_expect(s2_prio, "Station 2 (different priority): priority 5 wins inside overlap even closer to priority 0")

	# Station 3 (nested zones): outer ring selects 3A; stepping near 3B inside inner ring selects 3B.
	await _teleport(Vector3(8.5, 0.0, 4.5))
	await _ticks(4)
	var s3_outer := lever_3a.interactable.is_highlighted() and not lever_3b.interactable.is_highlighted()
	await _teleport(Vector3(11.6, 0.0, 4.3))
	await _ticks(4)
	var s3_inner := lever_3b.interactable.is_highlighted() and not lever_3a.interactable.is_highlighted()
	_expect(s3_outer and s3_inner, "Station 3 (nested zones): outer selects 3A, inner switches to closer 3B")

	# Station 4 (custom approach point): range stays centered on Lever4 (not shifted to ApproachPoint), and clicking
	# even from inside the blue circle on the opposite side walks around to ApproachPoint before pulling Lever4.
	await _teleport(Vector3(-8.0, 0.0, -7.5))
	await _ticks(4)
	var s4_not_shifted := not lever_4.interactable.can_interact(_player)
	await _teleport(Vector3(-12.4, 0.0, -7.5))
	await _ticks(4)
	var s4_in_left_range := lever_4.interactable.can_interact(_player)
	_hero.click_to_interact.request_interact(lever_4.interactable)
	await _wait_until(func() -> bool: return lever_4.on, 360)
	var dist_to_marker := Vector2(
			_player.global_position.x - approach_4.global_position.x,
			_player.global_position.z - approach_4.global_position.z).length()
	_expect(s4_not_shifted and s4_in_left_range and lever_4.on and lever_4.brazier.lit and dist_to_marker < 0.55,
			"Station 4 (approach_point): range stays on lever; clicking from opposite side walks to ApproachPoint")

	# Station 5 (wall occlusion): south of wall blocks pointer ray and stays out of range; behind wall works.
	await _teleport(Vector3(0.0, 0.0, -4.5))
	await _settle_camera()
	var s5_aim := _camera.unproject_position(lever_5.global_position + Vector3(0.0, 0.6, 0.0))
	var s5_blocked := _hero.interactable_pointer.pick_at(s5_aim) == null \
			and not lever_5.interactable.can_interact(_player)
	var occluders := _hero.interactable_pointer.occluder_mask
	_hero.interactable_pointer.occluder_mask = 0
	var s5_aim_without_walls := _hero.interactable_pointer.pick_at(s5_aim) == lever_5.interactable
	_hero.interactable_pointer.occluder_mask = occluders
	await _teleport(Vector3(0.0, 0.0, -6.7))
	await _ticks(4)
	var s5_behind := lever_5.interactable.can_interact(_player) and lever_5.interactable.is_highlighted()
	_expect(s5_blocked and s5_behind and s5_aim_without_walls,
			"Station 5 (wall occlusion): wall blocks front ray and range (the same aim without the check for walls "
			+ "finds the lever); stepping behind enables interaction")

	# Station 6 (disabled and unreachable): 6Disabled refuses disabled; 6Unreachable refuses unreachable.
	await _teleport(Vector3(9.2, 0.0, -6.5))
	await _ticks(4)
	var s6_disabled := lever_6d.interactable.get_refusal_reason(_player) == Interactable.REASON_DISABLED \
			and not lever_6d.interactable.is_highlighted()
	var refused_reasons: Array[StringName] = []
	var on_refused := func(_actor: Node3D, reason: StringName) -> void: refused_reasons.append(reason)
	lever_6u.interactable.interaction_refused.connect(on_refused)
	var start_pos := _player.global_position
	_hero.click_to_interact.request_interact(lever_6u.interactable)
	await _ticks(6)
	lever_6u.interactable.interaction_refused.disconnect(on_refused)
	var s6_unreachable := Interactable.REASON_UNREACHABLE in refused_reasons \
			and not _mover.has_destination() and _player.global_position.distance_to(start_pos) < 0.2
	_expect(s6_disabled and s6_unreachable,
			"Station 6: disabled lever stays inactive and raised pedestal lever refuses as unreachable")

	# Station 7 (three-way overlap): center picks prio 2 (7C); south of 7C's ring picks closer of 7A/7B.
	await _teleport(Vector3(7.5, 0.0, 9.9))
	await _ticks(4)
	var s7_prio := lever_7c.interactable.is_highlighted() \
			and not lever_7a.interactable.is_highlighted() and not lever_7b.interactable.is_highlighted()
	await _teleport(Vector3(6.8, 0.0, 11.4))
	await _ticks(4)
	var s7_a := lever_7a.interactable.is_highlighted() and not lever_7c.interactable.is_highlighted()
	await _teleport(Vector3(8.2, 0.0, 11.4))
	await _ticks(4)
	var s7_b := lever_7b.interactable.is_highlighted() and not lever_7c.interactable.is_highlighted()
	_expect(s7_prio and s7_a and s7_b,
			"Station 7 (three-way overlap): priority 2 wins center; 7A and 7B split the outer overlap by distance")

	# Station 8 (proximity area): behind lever stays out of range; clicking from behind walks around onto ActivationPad
	# and toggles Lever8 + Brazier8; re-enabling while standing on ActivationPad restores proximity immediately.
	await _teleport(Vector3(-12.0, 0.0, 7.8))
	await _ticks(4)
	var s8_behind_blocked := not lever_8.interactable.can_interact(_player) \
			and not lever_8.interactable.is_highlighted()
	_hero.click_to_interact.request_interact(lever_8.interactable)
	await _wait_until(func() -> bool: return lever_8.on, 360)
	var dist_to_pad := Vector2(
			_player.global_position.x - pad_8.global_position.x,
			_player.global_position.z - pad_8.global_position.z).length()
	lever_8.interactable.enabled = false
	await _ticks(3)
	var s8_disabled_cleared := not lever_8.interactable.is_highlighted()
	lever_8.interactable.enabled = true
	await _ticks(3)
	var s8_reenabled_restored := lever_8.interactable.can_interact(_player) \
			and lever_8.interactable.is_highlighted()
	_expect(s8_behind_blocked and lever_8.on and lever_8.brazier.lit and dist_to_pad < 0.5
			and s8_disabled_cleared and s8_reenabled_restored,
			"Station 8 (proximity_area): blocks back side, clicks walk onto ActivationPad, re-enable restores")

	# InteractableDebugView in a world with zero interactables produces zero ImmediateMesh errors.
	var empty_world := SubViewport.new()
	empty_world.own_world_3d = true
	empty_world.size = Vector2i(64, 64)
	empty_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_tree.root.add_child(empty_world)
	var debug_view := InteractableDebugView.new()
	debug_view.visible = true
	empty_world.add_child(debug_view)
	var debug_errors_before := _error_count()
	await _frames(2)
	_expect(_error_count() == debug_errors_before,
			"InteractableDebugView renders cleanly with zero interactables in the world")
	empty_world.free()
	await _frames(1)

	# HomePad returns cleanly to world.tscn at from_yard.
	var home_pad := yard.get_node_or_null("Travel/HomePad") as LevelPortal
	_expect(home_pad != null and home_pad.target_level == MEADOW_LEVEL and home_pad.target_spawn == &"from_yard",
			"HomePad targets world.tscn at from_yard")
	await _use_pad(home_pad)
	var returned := _levels.get_current_level()
	var from_yard := _levels.find_spawn_point(&"from_yard", returned)
	var returned_near := from_yard != null and _player.global_position.distance_to(from_yard.global_position) < 0.4
	_expect(returned != null and returned.scene_file_path == MEADOW_LEVEL and returned_near,
			"standing on HomePad and pressing the interact key lands the hero at world.tscn from_yard")
	_mover.stop()
	await _teleport(Vector3.ZERO)


## The pointer keeps its hover true to what is under the cursor: after a pause and after a return to the tree the
## object under a cursor at rest is hovered again, and a hovered object that is freed is reported as no longer hovered.
func _check_pointer_state_after_changes() -> void:
	print("\n== interactables: hover after a pause, a return to the tree and a freed target")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	_tree.root.add_child(view)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 2.0, 6.0)
	view.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var host := Node3D.new()
	host.name = "Crate"
	var item := _make_box_interactable(Vector3(2.0, 2.0, 2.0), 3)
	host.add_child(item)
	view.add_child(host)
	var pointer := InteractablePointer.new()
	pointer.camera = cam
	pointer.change_cursor = false
	view.add_child(pointer)
	await _ticks(3)
	var motion := InputEventMouseMotion.new()
	motion.position = cam.unproject_position(Vector3.ZERO)
	motion.global_position = motion.position
	view.push_input(motion)
	await _frames(2)
	var hovered := pointer.get_hovered() == item
	var facts := pointer.get_debug_facts()
	# The pointer alone is paused: a pause of the whole game would stop the demo's network session too.
	pointer.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)
	var cleared_by_pause := pointer.get_hovered() == null
	pointer.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(2)
	var back_after_pause := pointer.get_hovered() == item
	view.remove_child(pointer)
	var cleared_outside := pointer.get_hovered() == null
	view.add_child(pointer)
	await _frames(2)
	var back_after_return := pointer.get_hovered() == item
	var item_range := item.interaction_range
	var changes: Array = []
	pointer.hovered_changed.connect(func(now: Interactable, _before: Interactable) -> void: changes.append(now))
	host.free()
	await _frames(2)
	_expect(hovered and cleared_by_pause and back_after_pause,
			"a pause clears the hover; after it the object under the cursor at rest is hovered again")
	_expect(cleared_outside and back_after_return,
			"out of the tree the pointer hovers nothing; back in it, it hovers the object under the cursor again")
	_expect(changes == [null] and pointer.get_hovered() == null,
			"a hovered object that is freed is reported once as no longer hovered: %s" % [changes])
	var after := pointer.get_debug_facts()
	_expect(facts.hovered == "Crate" and facts.priority == 3 and is_equal_approx(facts.range_m, item_range)
			and facts.interactables == 1 and after.hovered == "" and after.priority == -1 and after.interactables == 0,
			"the pointer's facts name the hovered object and its priority and range: %s, then %s" % [facts, after])
	view.free()
	await _frames(1)


## The Inspector's revert button gives the click area back its own layer, no mask and no monitoring, so a revert never
## takes it off the layer the pointer scans.
func _check_click_area_revert() -> void:
	print("\n== interactables: the values the Inspector reverts the click area to")
	var item := Interactable.new()
	_expect(item.property_can_revert(&"collision_layer") and item.property_can_revert(&"collision_mask")
			and item.property_can_revert(&"monitoring")
			and item.property_get_revert(&"collision_layer") == Interactable.DEFAULT_CLICK_LAYER
			and item.property_get_revert(&"collision_mask") == 0 and item.property_get_revert(&"monitoring") == false
			and not item.property_can_revert(&"priority"),
			"the click layer, no mask and no monitoring are the revert values; other properties keep the usual ones")
	item.free()


## ClickToInteract keeps a click filter the game set on its PointClickMoveInput before it, warns about it, and when it
## leaves takes away only a filter it set itself.
func _check_click_filter_kept() -> void:
	print("\n== interactables: ClickToInteract keeps the game's own click filter")
	var root := Node.new()
	var body := Node3D.new()
	var mover := NavigationMover.new()
	mover.use_navigation = false
	body.add_child(mover)
	root.add_child(body)
	var move_input := PointClickMoveInput.new()
	move_input.mover = mover
	var own_filter := func(_at: Vector2) -> bool: return false
	move_input.click_filter = own_filter
	root.add_child(move_input)
	var adapter := ClickToInteract.new()
	adapter.move_input = move_input
	root.add_child(adapter)
	_tree.call(&"expect_error", "already has a click filter")
	_tree.root.add_child(root)
	var warned := (_tree.call(&"take_expected_errors") as Array).is_empty()
	var kept := move_input.click_filter == own_filter
	root.remove_child(adapter)
	var kept_after := move_input.click_filter == own_filter
	adapter.free()
	move_input.click_filter = Callable()
	var second := ClickToInteract.new()
	second.move_input = move_input
	root.add_child(second)
	var installed := move_input.click_filter.is_valid() and move_input.click_filter != own_filter
	root.remove_child(second)
	var removed := not move_input.click_filter.is_valid()
	second.free()
	root.free()
	_expect(warned and kept and kept_after, "a filter set before the adapter stays, and the adapter warns about it")
	_expect(installed and removed, "without one, the adapter sets its own filter and takes it away when it leaves")


## The scripts of the interactables package and of the click adapter refer to one another without a cycle, their own
## class names included: in Godot 4.7 a cycle among scripts that load early leaks at exit.
func _check_no_script_cycles() -> void:
	print("\n== interactables: no cycles among the package scripts")
	var finder: GDScript = load("res://tests/debug_panels_checks.gd")
	for folder: String in ["res://addons/iso_orbit/interactables/",
			"res://addons/iso_orbit/adapter_click_to_move_to_interactables/"]:
		var cycle: PackedStringArray = finder.find_cycle(finder.script_references(folder))
		_expect(cycle.is_empty(), "no cycle among the scripts of %s: %s" % [folder, " → ".join(cycle)])


## The debug view draws every line a little toward the camera: the bottom ring of a click volume that stands on the
## ground lies above the ground plane in the drawing, so the ground neither hides it nor makes it flicker. It draws
## them before a sign ([Label3D]) and other see-through things, so a line that crosses a sign does not cover its text.
func _check_debug_view_lines_over_ground() -> void:
	print("\n== interactables: the debug view's lines on the ground")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	_tree.root.add_child(view)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 6.0, 6.0)
	view.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var item := Interactable.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.height = 1.4
	cylinder.radius = 0.6
	shape.shape = cylinder
	shape.position.y = 0.7
	item.add_child(shape)
	item.interaction_range = 0.0
	view.add_child(item)
	var debug_view := InteractableDebugView.new()
	view.add_child(debug_view)
	await _frames(2)
	var lowest := INF
	var mesh := debug_view.get(&"_mesh") as ImmediateMesh
	for surface in mesh.get_surface_count():
		for vertex: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			lowest = minf(lowest, vertex.y)
	debug_view.set(&"lift_toward_camera", 0.0)
	await _frames(1)
	var lowest_unlifted := INF
	for surface in mesh.get_surface_count():
		for vertex: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			lowest_unlifted = minf(lowest_unlifted, vertex.y)
	var sign := Label3D.new()
	var lines_priority := (debug_view.get(&"_material") as Material).render_priority
	var sign_priority := sign.render_priority
	sign.free()
	view.free()
	await _frames(1)
	print("  lowest point of the drawing: %.3f m, with no lift %.3f m" % [lowest, lowest_unlifted])
	_expect(lowest > 0.03 and lowest != INF, "no line of the drawing lies in the ground plane of the volume's bottom")
	_expect(is_zero_approx(lowest_unlifted), "with no lift the bottom ring lies on the ground, where it was")
	_expect(lines_priority < sign_priority, "the lines are drawn before a sign (render priority %d, the sign's %d)"
			% [lines_priority, sign_priority])


## The debug view marks the spot an actor walks onto before using an object only where there is one: the object's
## approach_point or its proximity area. A plain object is used as soon as the actor is in range, from its own side,
## so the view marks no spot for it, only the range.
func _check_debug_view_approach_spots() -> void:
	print("
== interactables: the debug view marks only the spots an actor walks onto")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(320, 240)
	_tree.root.add_child(view)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 8.0, 8.0)
	view.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var item := Interactable.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.4
	shape.shape = cylinder
	shape.position.y = 0.5
	item.add_child(shape)
	item.interaction_range = 3.0
	view.add_child(item)
	var debug_view := InteractableDebugView.new()
	view.add_child(debug_view)
	await _frames(2)
	var plain := _spot_points(debug_view)
	var marker := Marker3D.new()
	marker.position = Vector3(2.0, 0.0, 0.0)
	view.add_child(marker)
	item.approach_point = marker
	await _frames(1)
	var at_marker := _spot_points(debug_view)
	item.approach_point = null
	var pad := Area3D.new()
	pad.position = Vector3(-2.0, 0.0, 1.0)
	view.add_child(pad)
	item.proximity_area = pad
	await _frames(1)
	var on_pad := _spot_points(debug_view)
	# Where an actor walks to for the area: its position, put on the navigation mesh where there is one.
	var pad_spot := item.get_approach_position()
	var marker_spot := marker.global_position
	view.free()
	await _frames(1)
	var near := func(points: PackedVector3Array, spot: Vector3) -> bool:
		return not points.is_empty() and Array(points).any(func(point: Vector3) -> bool:
			return Vector2(point.x - spot.x, point.z - spot.z).length() < 0.5)
	print("  spot points: plain %d, with an approach point %d, with a proximity area %d" % [
		plain.size(), at_marker.size(), on_pad.size()])
	_expect(plain.is_empty(), "a plain object, used from wherever the actor enters its range, has no spot drawn")
	_expect(near.call(at_marker, marker_spot), "an approach point is drawn where the marker is")
	_expect(near.call(on_pad, pad_spot), "a proximity area's spot is drawn where an actor walks to for it")


# The drawn points in the debug view's approach color: the spot ring and the beam to an approach point.
func _spot_points(debug_view: InteractableDebugView) -> PackedVector3Array:
	var points := PackedVector3Array()
	var mesh := debug_view.get(&"_mesh") as ImmediateMesh
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in vertices.size():
			if _same_color(colors[index], debug_view.approach_color):
				points.append(vertices[index])
	return points


# Whether two colors are the same within one step of 8 bits a channel: the mesh keeps colors so.
static func _same_color(first: Color, second: Color) -> bool:
	return absf(first.r - second.r) < 0.01 and absf(first.g - second.g) < 0.01 and absf(first.b - second.b) < 0.01 \
			and absf(first.a - second.a) < 0.01


## Two interactables that share their highlight meshes, each with its own material: the mesh shows the newest one's
## material and gets its own overlay back after both let go, in either order; an overlay another system put on
## meanwhile stays.
func _check_shared_highlight_meshes() -> void:
	print("\n== interactables: two interactables sharing highlight meshes")
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	var own := StandardMaterial3D.new()
	mesh.material_overlay = own
	root.add_child(mesh)
	var first := _make_box_interactable(Vector3.ONE, 0)
	var second := _make_box_interactable(Vector3.ONE, 0)
	for item: Interactable in [first, second]:
		item.highlight_target = root
		item.highlight_material = StandardMaterial3D.new()
		root.add_child(item)
	_tree.root.add_child(root)
	await _frames(1)
	var results := PackedStringArray()
	var shown := func() -> String:
		return "own" if mesh.material_overlay == own else "first" if mesh.material_overlay == first.highlight_material \
				else "second" if mesh.material_overlay == second.highlight_material else "other"
	# The first one lets go first, then the second; then the other way round.
	for order: Array in [[first, second], [second, first]]:
		first.set_highlight_source(&"probe", true)
		second.set_highlight_source(&"probe", true)
		results.append(shown.call())
		(order[0] as Interactable).set_highlight_source(&"probe", false)
		results.append(shown.call())
		(order[1] as Interactable).set_highlight_source(&"probe", false)
		results.append(shown.call())
	first.set_highlight_source(&"probe", true)
	var foreign := StandardMaterial3D.new()
	mesh.material_overlay = foreign
	first.set_highlight_source(&"probe", false)
	var foreign_kept := mesh.material_overlay == foreign
	root.free()
	_expect(results == PackedStringArray(["second", "second", "own", "second", "first", "own"]),
			"the newest highlight shows, and the mesh's own overlay comes back after both: %s" % results)
	_expect(foreign_kept, "an overlay another system put on meanwhile stays")


## The setting shows the debug panel of the interactable objects and the hero's 3D view of their click volumes and
## ranges; the panel finds every value it names in the facts of the pointer and the click adapter.
func _check_debug_setting() -> void:
	print("\n== interactables: the setting of the debug panel and view")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var panel := _main.get_node(^"DebugPanels/Dock/InteractablesState") as DebugPanel
	var view := _hero.interactable_debug
	var hidden := not panel.visible and not view.visible
	settings.set_value(GameSettings.INTERACTABLES_DEBUG, true)
	var shown := panel.visible and view.visible
	await _frames(2)
	var missing := panel.get_missing_paths()
	var facts := _hero.interactable_pointer.get_debug_facts()
	var click_facts := _hero.click_to_interact.get_debug_facts()
	settings.set_value(GameSettings.INTERACTABLES_DEBUG, false)
	print("pointer %s, click %s" % [facts, click_facts])
	_expect(hidden and shown and not panel.visible and not view.visible,
			"off by default; the setting shows the panel and the view, and hides them again")
	_expect(missing.is_empty(), "every value of the panel's layout is in the facts: %s" % missing)
	_expect(facts.keys() == ["hovered", "priority", "range_m", "interactables", "raycasts", "suppressed"]
			and int(facts.interactables) > 0 and click_facts.keys() == ["approaching", "enabled"],
			"the facts of the pointer and of the click adapter")


## Interactables, the pointer and the click adapter of the running demo keep working when a game moves them to another
## parent: every node keeps its signal connections, the adapter its click filter and hover gate, and an interactable its
## proximity tracking.
func _check_nodes_survive_reparent() -> void:
	print("\n== interactables: nodes moved to another parent keep working")
	await _teleport(Vector3.ZERO)
	await _ticks(3)
	var adapter := _hero.click_to_interact
	var lost := _nodes_losing_connections(["res://addons/iso_orbit/interactables/",
			"res://addons/iso_orbit/adapter_click_to_move_to_interactables/"])
	await _ticks(3)
	var input_filter := _hero.input.click_filter
	var gate := _hero.interactable_pointer.suppress_check
	_expect(lost.is_empty(), "every node keeps its signal connections: %s" % "; ".join(lost))
	_expect(input_filter.is_valid() and input_filter.get_object() == adapter and gate.is_valid()
			and gate.get_object() == adapter, "the adapter keeps the click filter and the hover gate it set")


# Stands the hero on [param pad] and uses it as the player does (the interact key, unless the pad travels by itself),
# then waits until the level change that this starts has finished. The key makes the hero dissolve first: the change
# starts once it is gone.
func _use_pad(pad: LevelPortal) -> void:
	await _teleport(pad.global_position)
	await _ticks(4)
	var wait := 30
	if not pad.auto_travel:
		_send_key(KEY_E)
		var dissolve := _main.get(&"hero_dissolve") as DemoHeroDissolve
		if dissolve != null:
			wait += ceili(dissolve.duration * Engine.physics_ticks_per_second)
	await _wait_until(func() -> bool: return _levels.is_changing(), wait)
	if _levels.is_changing():
		await _levels.level_change_finished
	await _ticks(6)


static func _make_box_interactable(box_size: Vector3, prio: int) -> Interactable:
	var item := Interactable.new()
	item.priority = prio
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape_node.shape = box
	item.add_child(shape_node)
	return item
