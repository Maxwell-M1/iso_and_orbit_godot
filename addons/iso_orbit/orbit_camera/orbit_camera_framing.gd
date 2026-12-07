@tool
class_name OrbitCameraFraming
extends Resource
## A framing profile for [OrbitCameraRig]: the pitch and the distance of the camera at every height of the wheel, as
## curves over the zoom. Assigned to [member OrbitCameraRig.framing], each curve replaces the rig's own settings for its
## part: [member pitch_curve] replaces near_pitch, far_pitch, flatten_start_zoom and flatten_end_zoom,
## [member distance_curve] replaces near_distance and far_distance. An empty curve leaves its part to the rig's
## settings.
##
## The whole domain of a curve spans the zoom, from 0 (the camera lowered all the way) to 1 (raised all the way). A new
## profile starts with the curves of the rig's default settings: the same camera, ready to be reshaped. A profile is a
## resource file, so several rigs can share it and a game can swap profiles while playing.

# The rig's default settings, for the curves of a new profile: they give the same camera as a rig without a profile.
const _DEFAULT_NEAR_PITCH := -22.0
const _DEFAULT_FAR_PITCH := -55.0
const _DEFAULT_FLATTEN_START_ZOOM := 0.5
const _DEFAULT_FLATTEN_END_ZOOM := 0.2
const _DEFAULT_NEAR_DISTANCE := 5.0
const _DEFAULT_FAR_DISTANCE := 20.0

## The pitch of the camera, in degrees (negative looks down, −90 is straight from above), over the zoom. The rig keeps
## the pitch within its min_pitch and max_pitch. Empty: the rig's near_pitch, far_pitch and flattening settings.
@export_custom(PROPERTY_HINT_RESOURCE_TYPE, "Curve", PROPERTY_USAGE_DEFAULT | PROPERTY_USAGE_STORE_IF_NULL)
var pitch_curve: Curve
## The distance from the point the camera looks at to the camera, in meters, over the zoom. Empty: the rig's
## near_distance and far_distance.
@export_custom(PROPERTY_HINT_RESOURCE_TYPE, "Curve", PROPERTY_USAGE_DEFAULT | PROPERTY_USAGE_STORE_IF_NULL)
var distance_curve: Curve


func _init() -> void:
	# A profile loaded from a file gets its saved curves right after this, an empty one too: the curves are saved even
	# when empty (PROPERTY_USAGE_STORE_IF_NULL), so a cleared curve does not come back as the default one.
	pitch_curve = make_pitch_curve(_DEFAULT_NEAR_PITCH, _DEFAULT_FAR_PITCH, _DEFAULT_FLATTEN_START_ZOOM,
			_DEFAULT_FLATTEN_END_ZOOM)
	distance_curve = make_distance_curve(_DEFAULT_NEAR_DISTANCE, _DEFAULT_FAR_DISTANCE)


## The pitch at [param zoom] (0 to 1), in radians, from [member pitch_curve], which must be set.
func get_pitch(zoom: float) -> float:
	return deg_to_rad(_sample(pitch_curve, zoom))


## The distance at [param zoom] (0 to 1), in meters, from [member distance_curve], which must be set.
func get_distance(zoom: float) -> float:
	return _sample(distance_curve, zoom)


## A pitch curve that gives exactly the pitch of a rig without a profile whose settings are [param near_pitch] and
## [param far_pitch] (degrees), [param flatten_start_zoom] and [param flatten_end_zoom]: the pitch stays at
## [param near_pitch] up to [param flatten_end_zoom], bends along a parabola up to [param flatten_start_zoom] and goes
## straight from there. The points have a tangent on each side, so the bend where the parabola meets the line stays.
static func make_pitch_curve(near_pitch: float, far_pitch: float, flatten_start_zoom: float,
		flatten_end_zoom: float) -> Curve:
	var curve := Curve.new()
	# The value range first: the curve keeps its points within it.
	curve.min_value = -90.0
	curve.max_value = 0.0
	var slope := far_pitch - near_pitch
	if flatten_start_zoom <= flatten_end_zoom:
		curve.add_point(Vector2(0.0, near_pitch), slope, slope)
		curve.add_point(Vector2(1.0, far_pitch), slope, slope)
		return curve
	var bend_pitch := lerpf(near_pitch, far_pitch, flatten_start_zoom)
	# The parabola's slope where it meets the line: twice its rise over its width.
	var bend_slope := 2.0 * (bend_pitch - near_pitch) / (flatten_start_zoom - flatten_end_zoom)
	if flatten_end_zoom > 0.0:
		curve.add_point(Vector2(0.0, near_pitch))
	curve.add_point(Vector2(flatten_end_zoom, near_pitch))
	if flatten_start_zoom < 1.0:
		curve.add_point(Vector2(flatten_start_zoom, bend_pitch), bend_slope, slope)
		curve.add_point(Vector2(1.0, far_pitch), slope, slope)
	else:
		curve.add_point(Vector2(1.0, far_pitch), bend_slope, bend_slope)
	return curve


## A distance curve that gives exactly the distance of a rig without a profile whose settings are
## [param near_distance] and [param far_distance] (meters): a straight line between them.
static func make_distance_curve(near_distance: float, far_distance: float) -> Curve:
	var curve := Curve.new()
	curve.max_value = 100.0
	curve.min_value = 1.0
	var slope := far_distance - near_distance
	curve.add_point(Vector2(0.0, near_distance), slope, slope)
	curve.add_point(Vector2(1.0, far_distance), slope, slope)
	return curve


## The value of [param curve] at [param zoom]: the zoom from 0 to 1 spans the curve's whole domain.
static func _sample(curve: Curve, zoom: float) -> float:
	return curve.sample(lerpf(curve.min_domain, curve.max_domain, zoom))
