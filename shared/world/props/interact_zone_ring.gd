@tool
class_name InteractZoneRing
extends Node3D
## Decorative ground ring visualizing an [Interactable]'s interaction range or an approach point marker.
##
## Builds its translucent floor disc and thick border ring as internal children so saved scenes stay clean while the
## editor viewport shows live zone overlaps. During play, highlights brighten automatically whenever the linked
## [Interactable] is highlighted (by pointer hover or nearby key selection).

const _SEGMENTS := 48
const _DISABLED_COLOR := Color(0.48, 0.50, 0.55, 0.45)

## Target interactable whose [member Interactable.interaction_range] and highlight state drive this ring.
## When unset, falls back to an [Interactable] child of the parent node.
@export var interactable: Interactable:
	set(value):
		if interactable == value:
			return
		interactable = value
		_rebuild_geometry()
		if is_node_ready() and not Engine.is_editor_hint():
			set_process(track_highlight or interactable != null)
## Explicit ring radius (m). Leave at 0 to read [member Interactable.interaction_range] automatically.
@export_range(0.0, 20.0, 0.05, "or_greater", "suffix:m") var radius_override := 0.0:
	set(value):
		if is_equal_approx(radius_override, value):
			return
		radius_override = value
		_rebuild_geometry()
## Border and fill hue when idle or while the player stands inside the zone without this object selected.
@export var zone_color := Color(0.22, 0.86, 1.0, 1.0):
	set(value):
		if zone_color == value:
			return
		zone_color = value
		_apply_visual_state(false, false, true)
## Bright border and fill hue while the linked [Interactable] is highlighted (hovered or active for key use).
@export var active_color := Color(1.0, 0.96, 0.45, 1.0)
## Width of the outer border band (m).
@export_range(0.04, 0.35, 0.01, "suffix:m") var ring_width := 0.10:
	set(value):
		if is_equal_approx(ring_width, value):
			return
		ring_width = value
		_rebuild_geometry()
## Opacity of the translucent floor disc when idle.
@export_range(0.0, 0.5, 0.01) var fill_alpha := 0.09:
	set(value):
		if is_equal_approx(fill_alpha, value):
			return
		fill_alpha = value
		_apply_visual_state(false, false, true)
## Opacity of the translucent floor disc while highlighted.
@export_range(0.0, 0.6, 0.01) var active_fill_alpha := 0.24
## React to the linked [Interactable]'s highlight and proximity state. Turn off for static floor markers
## (such as an approach point spot that should not flash as an activation zone).
@export var track_highlight := true:
	set(value):
		if track_highlight == value:
			return
		track_highlight = value
		_last_state = -1
		_apply_visual_state(false, false, true)
		if is_node_ready() and not Engine.is_editor_hint():
			set_process(track_highlight or interactable != null)

var _disc_instance: MeshInstance3D
var _ring_instance: MeshInstance3D
var _disc_material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _built_shape_key := ""
var _last_state := -1


func _ready() -> void:
	_ensure_meshes()
	_rebuild_geometry()
	set_process(not Engine.is_editor_hint() and (track_highlight or interactable != null))
	if not Engine.is_editor_hint():
		_refresh_state()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var target := _resolve_interactable()
	if target != null:
		var wanted_key := _shape_signature(target)
		if wanted_key != _built_shape_key:
			_rebuild_geometry()
	_refresh_state()


func _resolve_interactable() -> Interactable:
	if is_instance_valid(interactable):
		return interactable
	if not track_highlight:
		return null
	var parent := get_parent()
	if parent != null:
		for child in parent.get_children():
			if child is Interactable:
				return child as Interactable
	return null


func _resolve_box_size(target: Interactable) -> Vector2:
	if radius_override > 0.01 or target == null or not is_instance_valid(target.proximity_area):
		return Vector2.ZERO
	for child in target.proximity_area.get_children():
		if child is CollisionShape3D and not (child as CollisionShape3D).disabled \
				and (child as CollisionShape3D).shape is BoxShape3D:
			var box := (child as CollisionShape3D).shape as BoxShape3D
			return Vector2(maxf(box.size.x, 0.2), maxf(box.size.z, 0.2))
	return Vector2.ZERO


func _resolve_radius(target: Interactable) -> float:
	if radius_override > 0.01:
		return radius_override
	if target != null:
		if is_instance_valid(target.proximity_area):
			for child in target.proximity_area.get_children():
				if not child is CollisionShape3D or (child as CollisionShape3D).disabled:
					continue
				var shape := (child as CollisionShape3D).shape
				if shape is CylinderShape3D:
					return maxf((shape as CylinderShape3D).radius, 0.2)
				if shape is SphereShape3D:
					return maxf((shape as SphereShape3D).radius, 0.2)
		return maxf(target.interaction_range, 0.2)
	return 1.0


func _shape_signature(target: Interactable) -> String:
	var box_size := _resolve_box_size(target)
	if box_size != Vector2.ZERO:
		return "box:%.3f:%.3f:%.3f" % [box_size.x, box_size.y, ring_width]
	return "circle:%.3f:%.3f" % [_resolve_radius(target), ring_width]


func _ensure_meshes() -> void:
	if _disc_instance != null:
		return
	_disc_material = StandardMaterial3D.new()
	_disc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_disc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_disc_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_disc_instance = MeshInstance3D.new()
	_disc_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc_instance.material_override = _disc_material
	add_child(_disc_instance, false, Node.INTERNAL_MODE_BACK)

	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_instance = MeshInstance3D.new()
	_ring_instance.position = Vector3(0.0, 0.008, 0.0)
	_ring_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_instance.material_override = _ring_material
	add_child(_ring_instance, false, Node.INTERNAL_MODE_BACK)


func _rebuild_geometry() -> void:
	if not is_node_ready():
		return
	_ensure_meshes()
	var target := _resolve_interactable()
	_built_shape_key = _shape_signature(target)
	var box_size := _resolve_box_size(target)
	if box_size != Vector2.ZERO:
		var pad_mesh := BoxMesh.new()
		pad_mesh.size = Vector3(box_size.x, 0.006, box_size.y)
		_disc_instance.mesh = pad_mesh
		_ring_instance.mesh = _build_rect_border_mesh(box_size, ring_width)
	else:
		var radius := _resolve_radius(target)
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = radius
		disc_mesh.bottom_radius = radius
		disc_mesh.height = 0.006
		disc_mesh.radial_segments = _SEGMENTS
		_disc_instance.mesh = disc_mesh
		_ring_instance.mesh = _build_ring_mesh(radius, ring_width, _SEGMENTS)
	var is_enabled := not track_highlight or target == null or target.enabled
	_apply_visual_state(false, false, is_enabled)


func _refresh_state() -> void:
	if not track_highlight:
		if _last_state != 1:
			_last_state = 1
			_apply_visual_state(false, false, true)
		return
	var target := _resolve_interactable()
	if target == null:
		if _last_state != 0:
			_last_state = 0
			_apply_visual_state(false, false, true)
		return
	var is_enabled := target.enabled
	var highlighted := is_enabled and target.is_highlighted()
	var in_range := is_enabled and not target.get_actors_in_range().is_empty()
	var state_code := 3 if highlighted else (2 if in_range else (1 if is_enabled else 0))
	if state_code == _last_state:
		return
	_last_state = state_code
	_apply_visual_state(highlighted, in_range, is_enabled)


func _apply_visual_state(highlighted: bool, in_range: bool, is_enabled: bool) -> void:
	if _disc_material == null or _ring_material == null:
		return
	if not is_enabled:
		_ring_material.albedo_color = _DISABLED_COLOR
		_disc_material.albedo_color = Color(_DISABLED_COLOR.r, _DISABLED_COLOR.g, _DISABLED_COLOR.b, 0.06)
	elif highlighted:
		_ring_material.albedo_color = active_color
		_disc_material.albedo_color = Color(active_color.r, active_color.g, active_color.b, active_fill_alpha)
	elif in_range:
		_ring_material.albedo_color = zone_color
		_disc_material.albedo_color = Color(zone_color.r, zone_color.g, zone_color.b, minf(fill_alpha * 1.7, 0.3))
	else:
		_ring_material.albedo_color = Color(zone_color.r, zone_color.g, zone_color.b, 0.62)
		_disc_material.albedo_color = Color(zone_color.r, zone_color.g, zone_color.b, fill_alpha)


static func _build_ring_mesh(radius: float, band_width: float, segments: int) -> ArrayMesh:
	var inner := maxf(radius - band_width * 0.5, 0.04)
	var outer := radius + band_width * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in segments:
		var angle_a := TAU * float(step) / float(segments)
		var angle_b := TAU * float(step + 1) / float(segments)
		var dir_a := Vector3(cos(angle_a), 0.0, sin(angle_a))
		var dir_b := Vector3(cos(angle_b), 0.0, sin(angle_b))
		var inner_a := dir_a * inner
		var outer_a := dir_a * outer
		var inner_b := dir_b * inner
		var outer_b := dir_b * outer
		tool.add_vertex(inner_a)
		tool.add_vertex(outer_a)
		tool.add_vertex(outer_b)
		tool.add_vertex(inner_a)
		tool.add_vertex(outer_b)
		tool.add_vertex(inner_b)
	return tool.commit()


static func _build_rect_border_mesh(rect_size: Vector2, band_width: float) -> ArrayMesh:
	var half_x := rect_size.x * 0.5
	var half_z := rect_size.y * 0.5
	var half_band := band_width * 0.5
	var out_x := half_x + half_band
	var out_z := half_z + half_band
	var in_x := maxf(half_x - half_band, 0.04)
	var in_z := maxf(half_z - half_band, 0.04)
	var outer: Array[Vector3] = [
		Vector3(-out_x, 0.0, -out_z),
		Vector3(out_x, 0.0, -out_z),
		Vector3(out_x, 0.0, out_z),
		Vector3(-out_x, 0.0, out_z),
	]
	var inner: Array[Vector3] = [
		Vector3(-in_x, 0.0, -in_z),
		Vector3(in_x, 0.0, -in_z),
		Vector3(in_x, 0.0, in_z),
		Vector3(-in_x, 0.0, in_z),
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for edge in 4:
		var next := (edge + 1) % 4
		tool.add_vertex(inner[edge])
		tool.add_vertex(outer[edge])
		tool.add_vertex(outer[next])
		tool.add_vertex(inner[edge])
		tool.add_vertex(outer[next])
		tool.add_vertex(inner[next])
	return tool.commit()
