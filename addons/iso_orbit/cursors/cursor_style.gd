@tool
class_name CursorStyle
extends Resource
## Reusable static or animated hardware cursor definition.
##
## Supply one texture in [member frames] for a static cursor, or two or more textures for an animated cursor played at
## [member fps]. Supports plain [Texture2D] assets and [AtlasTexture] sprite-sheet regions. A cursor takes the
## pixels of the imported texture: import cursor images as Lossless without mipmaps (Import dock: Compress > Mode
## Lossless, Mipmaps > Generate off) for crisp edges; [CursorController] warns about a VRAM-compressed frame.

## Minimum side length of a baked hardware cursor in pixels.
const MIN_CURSOR_SIZE := 16
## Maximum side length accepted by Godot's [method DisplayServer.cursor_set_custom_image].
const MAX_CURSOR_SIZE := 256

## Ordered cursor frames. One valid frame registers a static cursor; two or more frames animate while active.
@export var frames: Array[Texture2D] = []:
	set(value):
		frames = value
		emit_changed()
## Playback speed in frames per second when [member frames] holds two or more valid textures.
@export_range(1.0, 60.0, 0.5, "suffix:fps") var fps := 10.0:
	set(value):
		var clamped := maxf(value, 0.0)
		if is_equal_approx(fps, clamped):
			return
		fps = clamped
		emit_changed()
## Cursor click hotspot in pixels of the first source frame; scaled proportionally when baked.
@export var hotspot := Vector2.ZERO:
	set(value):
		if hotspot == value:
			return
		hotspot = value
		emit_changed()
## Longest side of the cursor in pixels at 100% user scale and 1.0 display scale.
@export_range(16, 128, 1, "suffix:px") var base_size := 48:
	set(value):
		var clamped := clampi(value, MIN_CURSOR_SIZE, MAX_CURSOR_SIZE)
		if base_size == clamped:
			return
		base_size = clamped
		emit_changed()
## Repeat the animation continuously while the cursor shape is active; off plays once and holds the last frame.
@export var loop := true:
	set(value):
		if loop == value:
			return
		loop = value
		emit_changed()


## Number of frames whose texture is compressed for the video card (VRAM): such a cursor loses its crisp edges.
func get_vram_compressed_frame_count() -> int:
	var count := 0
	for frame in frames:
		var image := frame.get_image() if frame != null else null
		if image != null and image.is_compressed():
			count += 1
	return count


## Number of non-null textures currently present in [member frames].
func get_valid_frame_count() -> int:
	var count := 0
	for frame in frames:
		if frame != null:
			count += 1
	return count


## Whether this style defines a multi-frame animation with a positive frame rate.
func is_animated() -> bool:
	return get_valid_frame_count() > 1 and fps > 0.0


## Scales all valid frames and [member hotspot] for [param effective_scale] and returns a dictionary with keys
## [code]frames[/code] ([Array] of [ImageTexture]), [code]hotspot[/code] ([Vector2]), [code]size[/code] ([Vector2i]),
## [code]animated[/code] ([bool]), [code]fps[/code] ([float]), and [code]loop[/code] ([bool]).
func bake(effective_scale := 1.0) -> Dictionary:
	var baked_frames: Array[ImageTexture] = []
	var resolved_scale := maxf(effective_scale, 0.1)
	var target_longest := clampi(roundi(float(base_size) * resolved_scale), MIN_CURSOR_SIZE, MAX_CURSOR_SIZE)
	var baked_hotspot := Vector2.ZERO
	var baked_size := Vector2i.ZERO
	var has_hotspot := false
	for texture in frames:
		if texture == null:
			continue
		var source_image := _extract_image(texture)
		if source_image == null or source_image.is_empty():
			continue
		var source_size := source_image.get_size()
		if source_size.x <= 0 or source_size.y <= 0:
			continue
		var longest := maxi(source_size.x, source_size.y)
		var scale_ratio := float(target_longest) / float(longest)
		var target_width := clampi(roundi(float(source_size.x) * scale_ratio), MIN_CURSOR_SIZE, MAX_CURSOR_SIZE)
		var target_height := clampi(roundi(float(source_size.y) * scale_ratio), MIN_CURSOR_SIZE, MAX_CURSOR_SIZE)
		if source_image.get_width() != target_width or source_image.get_height() != target_height:
			source_image.resize(target_width, target_height, Image.INTERPOLATE_LANCZOS)
		if not has_hotspot:
			var ratio_x := float(target_width) / float(source_size.x)
			var ratio_y := float(target_height) / float(source_size.y)
			baked_hotspot = Vector2(
					clampf(roundf(hotspot.x * ratio_x), 0.0, float(target_width - 1)),
					clampf(roundf(hotspot.y * ratio_y), 0.0, float(target_height - 1)))
			baked_size = Vector2i(target_width, target_height)
			has_hotspot = true
		baked_frames.append(ImageTexture.create_from_image(source_image))
	return {
		"frames": baked_frames,
		"hotspot": baked_hotspot,
		"size": baked_size,
		"animated": baked_frames.size() > 1 and fps > 0.0,
		"fps": fps,
		"loop": loop,
	}


static func _extract_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		var atlas_image := _extract_image(atlas.atlas)
		if atlas_image == null or atlas_image.is_empty():
			return null
		var region := Rect2i(atlas.region.position.round(), atlas.region.size.round())
		var bounds := Rect2i(Vector2i.ZERO, atlas_image.get_size())
		var clipped := bounds.intersection(region)
		if clipped.size.x <= 0 or clipped.size.y <= 0:
			return null
		return atlas_image.get_region(clipped)
	var raw := texture.get_image()
	if raw == null or raw.is_empty():
		return null
	var image := raw.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	if image.has_mipmaps():
		image.clear_mipmaps()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image
