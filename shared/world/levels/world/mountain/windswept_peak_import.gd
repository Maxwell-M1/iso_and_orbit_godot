@tool
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	var trail := scene.get_node("MountainTrail") as MeshInstance3D
	trail.lod_bias = 1.6
	return scene
