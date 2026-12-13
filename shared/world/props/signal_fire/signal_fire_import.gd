@tool
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	var player := scene.get_node("AnimationPlayer") as AnimationPlayer
	player.autoplay = &"BeaconFire"
	return scene
