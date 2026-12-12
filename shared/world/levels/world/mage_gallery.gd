extends Node3D
## Only the stationary examples are combined. The playable looks keep their individual parts and equipment.

const CHARACTER_SHADER := preload("res://shared/characters/materials/character_lighting.tres")


func _ready() -> void:
	for option in get_children():
		var model := option.get_node_or_null("Model") as Node3D
		if model:
			_combine(model)


func _combine(model: Node3D) -> void:
	var groups: Dictionary[Material, Array] = {}
	var to_local_space := model.global_transform.affine_inverse()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh is PrimitiveMesh:
			continue
		var material := part.get_active_material(0) as ShaderMaterial
		if not material or material.shader != CHARACTER_SHADER:
			continue
		if part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or part.layers != 1:
			continue
		if not groups.has(material):
			groups[material] = []
		groups[material].append(part)

	if groups.is_empty():
		return
	var visible_mesh := ArrayMesh.new()
	var shadow := SurfaceTool.new()
	for material: Material in groups:
		var surface := visible_mesh.get_surface_count()
		visible_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _geometry(groups[material], to_local_space))
		visible_mesh.surface_set_material(surface, material)
		# The same opaque silhouette and normals in one draw per shadow pass, without the dissolve shader.
		shadow.append_from(visible_mesh, surface, Transform3D.IDENTITY)
	var display := MeshInstance3D.new()
	display.name = "Display"
	display.mesh = visible_mesh
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(display)
	var caster := MeshInstance3D.new()
	caster.name = "Shadow"
	caster.mesh = shadow.commit()
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	model.add_child(caster)
	for parts: Array in groups.values():
		for part: MeshInstance3D in parts:
			part.hide()


## The character shader uses positions and normals only. Some ornaments are flattened along one axis.
func _geometry(parts: Array, to_local_space: Transform3D) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for part: MeshInstance3D in parts:
		var local := to_local_space * part.global_transform
		var arrays := part.mesh.surface_get_arrays(0)
		var offset := vertices.size()
		var part_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in part_indices.size():
			part_indices[i] += offset
		indices.append_array(part_indices)
		vertices.append_array(local * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		var normal_transform := Transform3D(local.basis.inverse().transposed(), Vector3.ZERO)
		normals.append_array(normal_transform * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = vertices
	result[Mesh.ARRAY_NORMAL] = normals
	result[Mesh.ARRAY_INDEX] = indices
	return result
