@tool
class_name NavigationPathView
extends Node3D
## A debug line of the remaining path of a [NavigationMover]: it shows how the character goes around obstacles.
##
## The line follows the path points at the height of the navigation mesh, that is, slightly above the ground. It is
## drawn in world coordinates, so the node's own position does not move it.

## Whose path to draw.
@export var mover: NavigationMover:
	set(value):
		mover = value
		update_configuration_warnings()

## The line color.
@export var color := Color(1.0, 0.85, 0.25)

var _lines := ImmediateMesh.new()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(mover != null, "NavigationPathView needs the mover property set.")
	# An internal child draws the line: it is neither saved into the scene nor copied with this node.
	var line := MeshInstance3D.new()
	line.name = "Line"
	line.mesh = _lines
	# The line is built every frame in world coordinates and must neither be smoothed nor move with the parent.
	line.top_level = true
	line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.no_depth_test = true
	line.material_override = material
	add_child(line, false, Node.INTERNAL_MODE_BACK)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_lines.clear_surfaces()
	if not visible:
		return
	var path := mover.get_remaining_path()
	if path.is_empty():
		return
	# The first point is the character itself as drawn in this frame, at the height of the next path point.
	var start := mover.get_body().get_global_transform_interpolated().origin
	start.y = path[0].y
	_lines.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	_lines.surface_add_vertex(start)
	for point: Vector3 in path:
		_lines.surface_add_vertex(point)
	_lines.surface_end()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if mover == null:
		warnings.append("Assign Mover in the Inspector.")
	# A scene made for an earlier version keeps this node as a MeshInstance3D, which then asks for a Mesh of its own.
	if is_class("GeometryInstance3D"):
		warnings.append("Change the type of this node to Node3D: it draws its line with an internal child.")
	return warnings
