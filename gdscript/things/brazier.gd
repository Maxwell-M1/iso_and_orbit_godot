@tool
class_name DemoBrazier
extends StaticProp
## A brazier whose flames and light follow [member lit]. Its state is independent of whoever lights it.

const IGNITE := &"ignite"

## Whether the brazier burns.
@export var lit := false:
	set(value):
		if lit == value:
			return
		lit = value
		if is_node_ready() and not Engine.is_editor_hint():
			_show_fire()
## The visible flames, hidden when the brazier is out.
@export var flames: Node3D:
	set(value):
		flames = value
		update_configuration_warnings()
## The fire's light, hidden together with the flames.
@export var light: Light3D:
	set(value):
		light = value
		update_configuration_warnings()
## Optional glowing detail on the fuel. The firewood itself stays visible when the brazier is out.
@export var embers: Node3D
## Optional player with a non-looping [code]ignite[/code] clip from cold to burning.
## The clip owns flame appearance, ember glow and lighting while the lever controls playback direction.
@export var ignition_player: AnimationPlayer:
	set(value):
		ignition_player = value
		update_configuration_warnings()


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	if ignition_player != null:
		ignition_player.assigned_animation = IGNITE
		ignition_player.seek(ignition_player.current_animation_length if lit else 0.0, true)
	else:
		_show_fire()


func _show_fire() -> void:
	if ignition_player != null:
		# Changing speed preserves the playhead, including two pulls before the next frame.
		ignition_player.speed_scale = 1.0 if lit else -1.0
		if not ignition_player.is_playing():
			ignition_player.play(IGNITE, 0.0, 1.0, not lit)
		return
	if flames != null:
		flames.visible = lit
	if light != null:
		light.visible = lit
	if embers != null:
		embers.visible = lit


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := super._get_configuration_warnings()
	if flames == null:
		warnings.append("Assign Flames in the Inspector.")
	if light == null:
		warnings.append("Assign Light in the Inspector.")
	if ignition_player != null:
		if not ignition_player.has_animation(IGNITE):
			warnings.append("Add an ignite animation to the ignition player.")
		elif ignition_player.get_animation(IGNITE).loop_mode != Animation.LOOP_NONE:
			warnings.append("Disable looping on the ignite animation.")
	return warnings
