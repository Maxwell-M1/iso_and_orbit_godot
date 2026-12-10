class_name InteractableDebugView
extends Node3D
## Optional debug overlay drawing the click volumes, approach points and ranges of [Interactable] nodes in the world.
##
## Keep [member Node3D.visible] set to [code]false[/code] during normal play: when hidden, the node performs no
## per-frame work. When visible, it draws thick 3D wireframes (>= 8 cm beams) that stay legible in downscaled captures,
## with the object under [member pointer] in [member hovered_color]. The text of what the pointer sees comes from
## [method InteractablePointer.get_debug_facts], for a debug panel.

## Optional pointer whose hovered object is drawn in [member hovered_color].
@export var pointer: InteractablePointer
## Color for idle interactable click volumes.
@export var idle_color := Color(0.25, 0.85, 1.0, 0.9)
## Color for the currently hovered interactable click volume.
@export var hovered_color := Color(1.0, 0.82, 0.2, 1.0)
## Color for approach point markers and interaction range rings.
@export var approach_color := Color(0.3, 1.0, 0.45, 0.95)
## Half-width of 3D debug beams, m (full width is twice this value; default 0.08 m total width).
@export_range(0.02, 0.2, 0.005, "suffix:m") var beam_half_width := 0.04

var _mesh_instance: MeshInstance3D
var _mesh: ImmediateMesh
var _material: StandardMaterial3D
var _surface_open := false


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		return
	_build_visuals()
	_sync_visibility()


func _notification(what: int) -> void:
	if not Engine.is_editor_hint() and what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_sync_visibility()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	_redraw()


func _build_visuals() -> void:
	_mesh = ImmediateMesh.new()
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.top_level = true
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_instance.mesh = _mesh
	_mesh_instance.material_override = _material
	add_child(_mesh_instance, false, Node.INTERNAL_MODE_BACK)


func _sync_visibility() -> void:
	var active := is_visible_in_tree()
	set_process(active)
	if _mesh_instance != null:
		_mesh_instance.visible = active
	if not active and _mesh != null:
		_mesh.clear_surfaces()


func _redraw() -> void:
	_mesh.clear_surfaces()
	var hovered: Interactable = pointer.get_hovered() if is_instance_valid(pointer) else null
	var nodes := get_tree().get_nodes_in_group(Interactable.GROUP)
	var camera := get_viewport().get_camera_3d()
	var view_forward := -camera.global_basis.z if camera != null else Vector3.FORWARD
	_surface_open = false
	for node in nodes:
		var item := node as Interactable
		if item == null or not item.is_inside_tree() or item.get_world_3d() != get_world_3d():
			continue
		var color := hovered_color if item == hovered else idle_color
		_draw_area_shapes(item, color, view_forward)
		var approach := item.get_approach_position()
		_draw_ring(approach + Vector3.UP * 0.08, 0.28, 12, approach_color)
		if item.approach_point != null and item.approach_point.is_inside_tree():
			_draw_beam(item.global_position + Vector3.UP * 0.12, approach + Vector3.UP * 0.12,
					approach_color, view_forward)
		var range_color := Color(approach_color.r, approach_color.g, approach_color.b, 0.55)
		if item.proximity_area != null and item.proximity_area.is_inside_tree():
			_draw_area_shapes(item.proximity_area, range_color, view_forward)
		else:
			_draw_ring(item.get_range_anchor() + Vector3.UP * 0.05, item.interaction_range, 24, range_color)
	if _surface_open:
		_mesh.surface_end()
		_surface_open = false


func _draw_area_shapes(area: Area3D, color: Color, view_forward: Vector3) -> void:
	for child in area.get_children():
		if not child is CollisionShape3D:
			continue
		var shape_node := child as CollisionShape3D
		if shape_node.disabled or shape_node.shape == null:
			continue
		var basis_pos := shape_node.global_transform
		var shape := shape_node.shape
		if shape is CylinderShape3D:
			var cyl := shape as CylinderShape3D
			var top := basis_pos * Vector3(0.0, cyl.height * 0.5, 0.0)
			var bottom := basis_pos * Vector3(0.0, -cyl.height * 0.5, 0.0)
			var radius := cyl.radius * maxf(basis_pos.basis.x.length(), basis_pos.basis.z.length())
			_draw_ring(top, radius, 16, color)
			_draw_ring(bottom, radius, 16, color)
			for pillar in 4:
				var angle := pillar * PI * 0.5
				var offset := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
				_draw_beam(bottom + offset, top + offset, color, view_forward)
		elif shape is CapsuleShape3D:
			var cap := shape as CapsuleShape3D
			var half := cap.height * 0.5
			var radius := cap.radius * maxf(basis_pos.basis.x.length(), basis_pos.basis.z.length())
			_draw_ring(basis_pos * Vector3(0.0, half, 0.0), radius, 16, color)
			_draw_ring(basis_pos * Vector3(0.0, -half, 0.0), radius, 16, color)
			_draw_beam(basis_pos * Vector3(0.0, -half, 0.0), basis_pos * Vector3(0.0, half, 0.0), color, view_forward)
		elif shape is SphereShape3D:
			var radius := (shape as SphereShape3D).radius * basis_pos.basis.x.length()
			_draw_ring(basis_pos.origin, radius, 16, color)
		elif shape is BoxShape3D:
			var half := (shape as BoxShape3D).size * 0.5
			var corners: Array[Vector3] = [
				basis_pos * Vector3(-half.x, -half.y, -half.z),
				basis_pos * Vector3(half.x, -half.y, -half.z),
				basis_pos * Vector3(half.x, -half.y, half.z),
				basis_pos * Vector3(-half.x, -half.y, half.z),
				basis_pos * Vector3(-half.x, half.y, -half.z),
				basis_pos * Vector3(half.x, half.y, -half.z),
				basis_pos * Vector3(half.x, half.y, half.z),
				basis_pos * Vector3(-half.x, half.y, half.z),
			]
			for edge_index in 4:
				var next_index := (edge_index + 1) % 4
				_draw_beam(corners[edge_index], corners[next_index], color, view_forward)
				_draw_beam(corners[edge_index + 4], corners[next_index + 4], color, view_forward)
				_draw_beam(corners[edge_index], corners[edge_index + 4], color, view_forward)


func _draw_ring(center: Vector3, radius: float, segments: int, color: Color) -> void:
	if radius <= 0.01:
		return
	var inner := maxf(0.0, radius - beam_half_width)
	var outer := radius + beam_half_width
	for segment in segments:
		var angle_a := TAU * float(segment) / float(segments)
		var angle_b := TAU * float(segment + 1) / float(segments)
		var dir_a := Vector3(cos(angle_a), 0.0, sin(angle_a))
		var dir_b := Vector3(cos(angle_b), 0.0, sin(angle_b))
		var p_in_a := center + dir_a * inner
		var p_out_a := center + dir_a * outer
		var p_in_b := center + dir_b * inner
		var p_out_b := center + dir_b * outer
		_emit_quad(p_in_a, p_out_a, p_out_b, p_in_b, color)


func _draw_beam(start: Vector3, finish: Vector3, color: Color, view_forward: Vector3) -> void:
	var axis := finish - start
	if axis.length_squared() < 0.0001:
		return
	var side := axis.cross(view_forward)
	if side.length_squared() < 0.0001:
		side = axis.cross(Vector3.RIGHT)
	side = side.normalized() * beam_half_width
	_emit_quad(start - side, start + side, finish + side, finish - side, color)


func _emit_quad(corner_a: Vector3, corner_b: Vector3, corner_c: Vector3, corner_d: Vector3, color: Color) -> void:
	if not _surface_open:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_surface_open = true
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(corner_a)
	_mesh.surface_add_vertex(corner_b)
	_mesh.surface_add_vertex(corner_c)
	_mesh.surface_add_vertex(corner_a)
	_mesh.surface_add_vertex(corner_c)
	_mesh.surface_add_vertex(corner_d)
