class_name KartPaint extends RefCounted
## Paints a kart's body in a player's colour. The Kenney karts colour every part from one shared
## palette texture (colormap.png), so the body cannot simply be tinted: that would tint the grey
## frame, the seat and the orange trim too. Instead this makes a copy of the palette where only
## the texels in the body's own colour (KartDef.paint_key, about the same hue and saturated) take
## the new colour, keeping their light and dark shades. The copy goes only on the body mesh: the
## wheels are separate meshes and keep the original palette.
## Copies are cached per texture and colour, so ten karts in red share one texture.

const HUE_RANGE := 0.07     ## how far (0..1 around the colour wheel) a texel may be from the key hue
const MIN_SATURATION := 0.3 ## greys and whites never count as body colour

static var _masks := {}     ## texture id + key -> PackedInt32Array of texel indices to repaint
static var _textures := {}  ## texture id + key + colour -> ImageTexture
static var _materials := {} ## material id + colour -> material

## Paints `mesh`'s surfaces whose albedo texture holds the key colour. Call after ToyLook.
static func apply(mesh: MeshInstance3D, key: Color, color: Color) -> void:
	if mesh == null or mesh.mesh == null or key.a <= 0.0:
		return
	for i in mesh.mesh.get_surface_count():
		# Painted again (the paint shop): the palette comes from the unpainted material kept on
		# the mesh; the material now on it (maybe X-ray's copy) keeps everything but the texture.
		var meta := "paint_base_%d" % i
		if mesh.has_meta(meta):
			var base := mesh.get_meta(meta) as BaseMaterial3D
			var current := mesh.get_active_material(i) as BaseMaterial3D
			if base and current and base.albedo_texture:
				var again := current.duplicate() as BaseMaterial3D
				again.albedo_texture = _painted(base.albedo_texture, key, color)
				mesh.set_surface_override_material(i, again)
			continue
		var original := mesh.get_active_material(i) as BaseMaterial3D
		if original == null:
			continue
		if original.albedo_texture == null:
			# Our own models have one plain material per colour: the one in the key colour is painted.
			if mesh.has_meta(meta + "_plain") or _same(original.albedo_color, key):
				mesh.set_meta(meta + "_plain", true)
				var plain_key := "%d:%s" % [original.get_instance_id(), color.to_html()]
				if not _materials.has(plain_key):
					var plain := original.duplicate() as BaseMaterial3D
					plain.albedo_color = color
					_materials[plain_key] = plain
				mesh.set_surface_override_material(i, _materials[plain_key])
			continue
		mesh.set_meta(meta, original)
		var cache_key := "%d:%s" % [original.get_instance_id(), color.to_html()]
		if not _materials.has(cache_key):
			var mat := original.duplicate() as BaseMaterial3D
			mat.albedo_texture = _painted(original.albedo_texture, key, color)
			_materials[cache_key] = mat
		mesh.set_surface_override_material(i, _materials[cache_key])

static func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.06

static func _painted(texture: Texture2D, key: Color, color: Color) -> Texture2D:
	var tex_key := "%d:%s:%s" % [texture.get_instance_id(), key.to_html(), color.to_html()]
	if _textures.has(tex_key):
		return _textures[tex_key]
	var image := texture.get_image()
	if image == null:
		return texture
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var width := image.get_width()
	for index in _mask(texture, image, key):
		var x := index % width
		var y := index / width
		var texel := image.get_pixel(x, y)
		# Keep the texel's shade: as much lighter or darker than the key as before.
		var v := clampf(color.v * texel.v / maxf(key.v, 0.01), 0.0, 1.0)
		var s := clampf(color.s * texel.s / maxf(key.s, 0.01), 0.0, 1.0)
		image.set_pixel(x, y, Color.from_hsv(color.h, s, v, texel.a))
	image.generate_mipmaps()
	var painted := ImageTexture.create_from_image(image)
	_textures[tex_key] = painted
	return painted

## The texels of the key's colour family, found once per texture and key.
static func _mask(texture: Texture2D, image: Image, key: Color) -> PackedInt32Array:
	var mask_key := "%d:%s" % [texture.get_instance_id(), key.to_html()]
	if _masks.has(mask_key):
		return _masks[mask_key]
	var mask := PackedInt32Array()
	var width := image.get_width()
	var data := image.get_data()  # RGBA8, level 0 first
	for index in width * image.get_height():
		var texel := Color8(data[index * 4], data[index * 4 + 1], data[index * 4 + 2])
		if texel.s < MIN_SATURATION:
			continue
		var dh := absf(texel.h - key.h)
		if minf(dh, 1.0 - dh) < HUE_RANGE:
			mask.append(index)
	_masks[mask_key] = mask
	return mask
