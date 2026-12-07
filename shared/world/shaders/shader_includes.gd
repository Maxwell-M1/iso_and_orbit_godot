extends Node
## Keeps the shader includes of the demo's world loaded for the whole game (an autoload). A level loaded in the
## background whose shaders load an include for the first time leaves the engine's load record behind at exit in
## Godot 4.7 (godotengine/godot#120661). Loaded here first, on the main thread at start, the includes are already at
## hand when a level loads. tests/level_load_leak_checks.gd finds an include that is missing here.

const _INCLUDES: Array[ShaderInclude] = [
	preload("res://shared/world/shaders/leaves.gdshaderinc"),
	preload("res://shared/world/shaders/noise.gdshaderinc"),
	preload("res://shared/world/shaders/terrain.gdshaderinc"),
	preload("res://shared/world/shaders/triplanar.gdshaderinc"),
]
