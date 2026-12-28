class_name Atmosphere extends Node3D
## Light, sky and weather of a track, built when the track starts. One node per track scene.
## Each look sets: a warm sun with soft shadows, a cool fill light from the other side, a
## gradient sky that also lights the shade, haze for depth, bloom, drifting clouds that
## cast moving shadows, and small things floating in the air near each camera.

enum Look { SUNNY_DAY, GOLDEN_EVENING, LIVING_ROOM, CHRISTMAS_EVENING, BEACH_DAY, COZY_ROOM, JUNGLE, SPACE, BATH, ALPINE, PAPER }

## What the players picked for the race: the track's own light, rain (snow in the mountains, shooting
## stars in space) or night. Set by the race before the track enters the tree; builders leave it alone.
enum Weather { OWN, RAIN, NIGHT }
static var weather := Weather.OWN

const LOOKS := {
	Look.SUNNY_DAY: {
		"sky_top": Color(0.07, 0.29, 0.8), "sky_middle": Color(0.24, 0.55, 0.96), "sky_horizon": Color(0.68, 0.84, 0.98),
		"clouds": "clouds_day", "sun_glow_size": 1.0,
		"ground": Color(0.32, 0.55, 0.42),
		"sun_elevation": 47.0, "sun_azimuth": 215.0, "sun_color": Color(1.0, 0.95, 0.85), "sun_energy": 1.5,
		"fill_color": Color(0.62, 0.76, 1.0), "fill_energy": 0.28,
		"ambient_energy": 0.8, "ambient_color": Color(0.92, 0.92, 0.96), "ambient_sky": 0.7,
		"fog_color": Color(0.74, 0.86, 0.98), "fog_density": 0.0028, "fog_sun_scatter": 0.12,
		"glow": 0.55, "bloom": 0.05, "saturation": 1.3, "contrast": 1.06, "exposure": 1.0, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(0.75, 0.82, 0.95), "cloud_count": 16,
		"mote_color": Color(1.0, 0.98, 0.85, 0.75),
		"leaf_colors": [Color(1.0, 0.86, 0.9), Color(1.0, 1.0, 1.0), Color(1.0, 0.7, 0.8), Color(1.0, 0.95, 0.75)],
		"leaf_amount": 26,
	},
	Look.GOLDEN_EVENING: {
		"sky_top": Color(0.13, 0.3, 0.7), "sky_middle": Color(0.6, 0.56, 0.74), "sky_horizon": Color(1.0, 0.72, 0.44),
		"clouds": "clouds_evening", "sun_glow_size": 2.2,
		"ground": Color(0.4, 0.32, 0.3),
		"sun_elevation": 25.0, "sun_azimuth": 248.0, "sun_color": Color(1.0, 0.8, 0.56), "sun_energy": 2.1,
		"fill_color": Color(0.62, 0.66, 1.0), "fill_energy": 0.55,
		"ambient_energy": 1.15, "ambient_color": Color(0.94, 0.9, 0.96), "ambient_sky": 0.5,
		"fog_color": Color(0.98, 0.8, 0.68), "fog_density": 0.0024, "fog_sun_scatter": 0.22,
		"glow": 0.75, "bloom": 0.08, "saturation": 1.32, "contrast": 1.06, "exposure": 1.12, "agx_contrast": 1.5,
		"volumetric": 0.005,
		"cloud_color": Color(1.0, 0.82, 0.74), "cloud_glow": Color(0.9, 0.5, 0.45), "cloud_count": 12,
		"mote_color": Color(1.0, 0.82, 0.5, 0.8),
		"leaf_colors": [Color(0.95, 0.55, 0.15), Color(0.9, 0.3, 0.12), Color(0.98, 0.78, 0.2), Color(0.6, 0.35, 0.15)],
		"leaf_amount": 44,
	},
	# Sandburg-Strand: a clear summer morning by the sea, light thrown back by the pale sand.
	Look.BEACH_DAY: {
		"sky_top": Color(0.04, 0.33, 0.84), "sky_middle": Color(0.2, 0.62, 0.96), "sky_horizon": Color(0.7, 0.9, 0.98),
		"clouds": "clouds_day", "sun_glow_size": 1.1,
		"ground": Color(0.72, 0.62, 0.42),
		"sun_elevation": 50.0, "sun_azimuth": 205.0, "sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 1.4,
		"fill_color": Color(0.6, 0.82, 1.0), "fill_energy": 0.24,
		"ambient_energy": 0.78, "ambient_color": Color(0.94, 0.93, 0.92), "ambient_sky": 0.65,
		"fog_color": Color(0.76, 0.9, 0.98), "fog_density": 0.002, "fog_sun_scatter": 0.12,
		"glow": 0.55, "bloom": 0.05, "saturation": 1.3, "contrast": 1.08, "exposure": 0.95, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(0.75, 0.84, 0.95), "cloud_count": 9,
		"mote_color": Color(1.0, 0.98, 0.88, 0.7),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# Dino-Vulkan: a warm, misty morning in the jungle; embers from the volcano float in the air.
	Look.JUNGLE: {
		"sky_top": Color(0.05, 0.3, 0.66), "sky_middle": Color(0.3, 0.6, 0.82), "sky_horizon": Color(0.98, 0.84, 0.62),
		"clouds": "clouds_evening", "sun_glow_size": 1.7,
		"ground": Color(0.3, 0.42, 0.26),
		"sun_elevation": 38.0, "sun_azimuth": 218.0, "sun_color": Color(1.0, 0.89, 0.68), "sun_energy": 1.75,
		"fill_color": Color(0.55, 0.78, 1.0), "fill_energy": 0.34,
		"ambient_energy": 0.85, "ambient_color": Color(0.9, 0.95, 0.94), "ambient_sky": 0.6,
		"fog_color": Color(0.8, 0.88, 0.84), "fog_density": 0.0024, "fog_sun_scatter": 0.2,
		"glow": 0.75, "bloom": 0.07, "saturation": 1.3, "contrast": 1.08, "exposure": 1.0, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 0.95, 0.88), "cloud_glow": Color(0.86, 0.72, 0.62), "cloud_count": 10,
		"mote_color": Color(1.0, 0.72, 0.36, 0.9),
		"leaf_colors": [Color(1.0, 0.55, 0.16), Color(1.0, 0.8, 0.3), Color(0.55, 0.75, 0.25)],
		"leaf_amount": 14,
	},
	# Bergab-Abenteuer: thin, clear mountain air, deep blue above, snow that throws the light back.
	Look.ALPINE: {
		"sky_top": Color(0.02, 0.2, 0.68), "sky_middle": Color(0.14, 0.5, 0.94), "sky_horizon": Color(0.68, 0.87, 0.99),
		"clouds": "clouds_day", "sun_glow_size": 1.2,
		"ground": Color(0.5, 0.62, 0.6),
		"sun_elevation": 41.0, "sun_azimuth": 212.0, "sun_color": Color(1.0, 0.93, 0.8), "sun_energy": 1.5,
		"fill_color": Color(0.56, 0.76, 1.0), "fill_energy": 0.26,
		"ambient_energy": 0.72, "ambient_color": Color(0.86, 0.92, 1.0), "ambient_sky": 0.7,
		"fog_color": Color(0.68, 0.83, 0.97), "fog_density": 0.0011, "fog_sun_scatter": 0.12,
		"glow": 0.5, "bloom": 0.04, "saturation": 1.3, "contrast": 1.08, "exposure": 0.95, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(0.75, 0.84, 0.95), "cloud_count": 14, "cloud_lift": 120.0,
		"mote_color": Color(1.0, 1.0, 1.0, 0.8),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# Strecke malen: a bright desk lamp day over white paper; the sky is drawn too (paper_sky.gdshader).
	Look.PAPER: {
		"sky_top": Color(0.16, 0.45, 0.9), "sky_middle": Color(0.36, 0.66, 0.95), "sky_horizon": Color(0.98, 0.97, 0.92),
		"clouds": "clouds_day", "sun_glow_size": 1.0,
		"ground": Color(0.92, 0.9, 0.84),
		"sun_elevation": 48.0, "sun_azimuth": 210.0, "sun_color": Color(1.0, 0.95, 0.85), "sun_energy": 1.12,
		"fill_color": Color(0.66, 0.78, 1.0), "fill_energy": 0.2,
		"ambient_energy": 0.58, "ambient_color": Color(0.94, 0.94, 0.98), "ambient_sky": 0.5,
		"fog_color": Color(0.8, 0.9, 0.98), "fog_density": 0.0006, "fog_sun_scatter": 0.05,
		"glow": 0.45, "bloom": 0.03, "saturation": 1.34, "contrast": 1.12, "exposure": 1.0, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(0.75, 0.84, 0.95), "cloud_count": 7,
		"mote_color": Color(1.0, 0.98, 0.88, 0.0),
		"leaf_colors": [Color(1.0, 0.4, 0.4), Color(1.0, 0.8, 0.2), Color(0.4, 0.7, 1.0), Color(0.5, 0.85, 0.4)],
		"leaf_amount": 0,
	},
	# Sternenbahn: toy space. A white key light with real shadows, violet light from the other side, and
	# enough light in the shade that every toy keeps its colours. Sky: space.gdshader.
	Look.SPACE: {
		"sky_top": Color(0.03, 0.02, 0.12), "sky_horizon": Color(0.1, 0.05, 0.28),
		"ground": Color(0.05, 0.02, 0.16),
		"sun_elevation": 44.0, "sun_azimuth": 210.0, "sun_color": Color(1.0, 0.96, 0.9), "sun_energy": 1.55,
		"fill_color": Color(0.62, 0.42, 1.0), "fill_energy": 0.75,
		"ambient_energy": 0.62, "ambient_color": Color(0.55, 0.55, 0.95), "ambient_sky": 0.2,
		"fog_color": Color(0.22, 0.14, 0.5), "fog_density": 0.0008, "fog_sun_scatter": 0.0,
		"glow": 0.9, "bloom": 0.06, "saturation": 1.3, "contrast": 1.08, "exposure": 1.0, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(1.0, 1.0, 1.0), "cloud_count": 0,
		"mote_color": Color(0.85, 0.92, 1.0, 0.95),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# Indoors: afternoon sun through the window, a soft fill, dust glittering in the light.
	# Close to our real room: neutral daylight and only a little extra saturation (the walls
	# and the oak floor must not turn orange). No clouds and no leaves; the "sky" is the
	# white ceiling seen above the walls.
	Look.LIVING_ROOM: {
		"sky_top": Color(0.98, 0.97, 0.95), "sky_horizon": Color(0.97, 0.95, 0.91),
		"ground": Color(0.55, 0.46, 0.36),
		"sun_elevation": 42.0, "sun_azimuth": 160.0, "sun_color": Color(1.0, 0.91, 0.76), "sun_energy": 2.0,
		"fill_color": Color(0.95, 0.93, 0.9), "fill_energy": 0.25,
		"ambient_energy": 0.55, "ambient_color": Color(0.9, 0.94, 1.0), "ambient_sky": 0.4,
		"fog_color": Color(0.97, 0.95, 0.92), "fog_density": 0.0005, "fog_sun_scatter": 0.25,
		"glow": 0.6, "bloom": 0.06, "saturation": 1.15, "contrast": 1.08, "exposure": 0.9, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(1.0, 1.0, 1.0), "cloud_count": 0,
		"mote_color": Color(1.0, 0.94, 0.75, 0.9),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# Weihnachtsrunde: the living room on a December evening, warm lamp light, so the tree's
	# fairy lights and the garland bulbs glow.
	Look.CHRISTMAS_EVENING: {
		"sky_top": Color(0.98, 0.9, 0.8), "sky_horizon": Color(0.96, 0.86, 0.74),
		"ground": Color(0.5, 0.38, 0.28),
		"sun_elevation": 38.0, "sun_azimuth": 130.0, "sun_color": Color(1.0, 0.74, 0.48), "sun_energy": 0.95,
		"fill_color": Color(0.7, 0.75, 1.0), "fill_energy": 0.18,
		"ambient_energy": 0.4, "ambient_color": Color(1.0, 0.85, 0.74), "ambient_sky": 0.35,
		"fog_color": Color(0.95, 0.84, 0.7), "fog_density": 0.0007, "fog_sun_scatter": 0.3,
		"glow": 0.95, "bloom": 0.14, "saturation": 1.2, "contrast": 1.08, "exposure": 0.88, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(1.0, 1.0, 1.0), "cloud_count": 0,
		"mote_color": Color(1.0, 0.85, 0.55, 0.9),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# The track Wohnzimmer: a late, golden afternoon. Low sun from the west windows, lamps lit.
	Look.COZY_ROOM: {
		"sky_top": Color(1.0, 0.95, 0.86), "sky_horizon": Color(0.99, 0.91, 0.78),
		"ground": Color(0.5, 0.36, 0.26),
		"sun_elevation": 36.0, "sun_azimuth": 236.0, "sun_color": Color(1.0, 0.82, 0.56), "sun_energy": 2.1,
		"fill_color": Color(0.66, 0.76, 1.0), "fill_energy": 0.3,
		"ambient_energy": 0.55, "ambient_color": Color(0.96, 0.92, 0.94), "ambient_sky": 0.4,
		"fog_color": Color(0.98, 0.88, 0.72), "fog_density": 0.0008, "fog_sun_scatter": 0.3,
		"glow": 0.7, "bloom": 0.08, "saturation": 1.15, "contrast": 1.08, "exposure": 0.92, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(1.0, 1.0, 1.0), "cloud_count": 0,
		"mote_color": Color(1.0, 0.88, 0.6, 0.9),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
	# Piratenbad: bright morning sun on wet tiles, a little steam in the air.
	Look.BATH: {
		"sky_top": Color(0.93, 0.98, 1.0), "sky_horizon": Color(0.9, 0.97, 0.98),
		"ground": Color(0.42, 0.6, 0.66),
		"sun_elevation": 46.0, "sun_azimuth": 150.0, "sun_color": Color(1.0, 0.92, 0.76), "sun_energy": 1.75,
		"fill_color": Color(0.6, 0.86, 1.0), "fill_energy": 0.3,
		"ambient_energy": 0.55, "ambient_color": Color(0.86, 0.95, 1.0), "ambient_sky": 0.4,
		"fog_color": Color(0.84, 0.95, 0.98), "fog_density": 0.0012, "fog_sun_scatter": 0.25,
		"glow": 0.65, "bloom": 0.07, "saturation": 1.22, "contrast": 1.08, "exposure": 0.92, "agx_contrast": 1.5,
		"volumetric": 0.0,
		"cloud_color": Color(1.0, 1.0, 1.0), "cloud_glow": Color(1.0, 1.0, 1.0), "cloud_count": 0,
		"mote_color": Color(0.92, 0.98, 1.0, 0.9),
		"leaf_colors": [Color(1.0, 1.0, 1.0)],
		"leaf_amount": 0,
	},
}

## What rain and night change in a look (the rest stays as it is).
const RAINY := {
	"sky_top": Color(0.2, 0.31, 0.5), "sky_middle": Color(0.4, 0.52, 0.68), "sky_horizon": Color(0.74, 0.8, 0.86),
	"clouds": "clouds_day", "sun_glow_size": 1.4,
	# Low, so the rainbow opposite stands high enough to be seen.
	"sun_elevation": 23.0, "sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 0.75,
	"fill_color": Color(0.66, 0.78, 1.0), "fill_energy": 0.3,
	"ambient_energy": 1.0, "ambient_color": Color(0.8, 0.88, 1.0),
	"fog_color": Color(0.62, 0.7, 0.79), "fog_density": 0.006, "fog_sun_scatter": 0.05,
	"saturation": 1.24, "exposure": 1.0,
	"cloud_color": Color(0.74, 0.79, 0.87), "cloud_glow": Color(0.34, 0.41, 0.53),
	"mote_color": Color(0, 0, 0, 0), "leaf_amount": 0,
}
const RAINY_ROOM := {
	"sun_color": Color(0.84, 0.9, 1.0), "fill_color": Color(1.0, 0.78, 0.52), "fill_energy": 0.35,
	"ambient_color": Color(0.8, 0.88, 1.0),
}
const NIGHTLY := {
	"sky_top": Color(0.012, 0.022, 0.1), "sky_middle": Color(0.045, 0.075, 0.25), "sky_horizon": Color(0.15, 0.2, 0.46),
	"clouds": "clouds_day", "sun_glow_size": 0.0, "ground": Color(0.04, 0.06, 0.12),
	"sun_elevation": 40.0, "sun_color": Color(0.58, 0.72, 1.0), "sun_energy": 0.55,
	"fill_color": Color(0.42, 0.5, 1.0), "fill_energy": 0.2,
	"ambient_energy": 0.62, "ambient_color": Color(0.34, 0.44, 0.85), "ambient_sky": 0.25,
	"fog_color": Color(0.09, 0.13, 0.3), "fog_density": 0.0022, "fog_sun_scatter": 0.0,
	"glow": 0.95, "bloom": 0.08, "saturation": 1.25, "exposure": 1.15, "volumetric": 0.0,
	"cloud_color": Color(0.2, 0.25, 0.44), "cloud_glow": Color(0.05, 0.07, 0.17),
	"mote_color": Color(0.85, 1.0, 0.35, 1.0), "leaf_amount": 0,
}
## Sunset, for a day that passes while they play (turn_to_evening): bright enough to see every job.
const DUSKY := {
	"sky_top": Color(0.05, 0.08, 0.33), "sky_middle": Color(0.42, 0.27, 0.56), "sky_horizon": Color(1.0, 0.52, 0.3),
	"sun_glow_size": 2.2, "ground": Color(0.16, 0.13, 0.24),
	"sun_elevation": 15.0, "sun_color": Color(1.0, 0.56, 0.3), "sun_energy": 0.85,
	"fill_color": Color(0.5, 0.5, 1.0), "fill_energy": 0.34,
	"ambient_energy": 0.66, "ambient_color": Color(0.6, 0.55, 0.95), "ambient_sky": 0.3,
	"fog_color": Color(0.55, 0.36, 0.5), "fog_density": 0.0016,
	"glow": 0.85, "bloom": 0.08, "exposure": 1.05,
	"cloud_color": Color(1.0, 0.62, 0.42), "cloud_glow": Color(0.42, 0.24, 0.44),
}
const NIGHTLY_ROOM := {
	"sky_top": Color(0.05, 0.06, 0.14), "sky_horizon": Color(0.09, 0.09, 0.18), "ground": Color(0.06, 0.06, 0.12),
	"sun_color": Color(0.55, 0.68, 1.0), "sun_energy": 0.6,
	"fill_color": Color(1.0, 0.7, 0.42), "fill_energy": 0.22,
	"ambient_energy": 0.3, "ambient_color": Color(0.5, 0.56, 0.95), "ambient_sky": 0.1,
	"fog_color": Color(0.07, 0.08, 0.17), "glow": 0.95, "bloom": 0.1, "exposure": 1.1,
	"mote_color": Color(1.0, 0.82, 0.4, 1.0),
}

@export var look := Look.SUNNY_DAY
## Middle and size of the area the track covers; clouds drift across it.
@export var area_center := Vector3.ZERO
@export var area_size := Vector3(140, 0, 110)

var _clouds: Array[Node3D] = []
var _wind := Vector3(1.6, 0.0, 0.7)
var _cfg: Dictionary
var _env: Environment
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D

## The light of a track: its own, or that of the open world it leads through (WorldTrack).
static func of(track: Node) -> Atmosphere:
	var own := track.get_node_or_null("Atmosphere") as Atmosphere
	return own if own else track.get_node_or_null("World/Atmosphere") as Atmosphere

func _ready() -> void:
	add_to_group(&"atmosphere")
	_cfg = _weathered(LOOKS[look])
	RenderingServer.global_shader_parameter_set(&"wetness", 1.0 if weather == Weather.RAIN and outdoors() and look != Look.ALPINE else 0.0)
	RenderingServer.global_shader_parameter_set(&"night", 1.0 if weather == Weather.NIGHT else 0.0)
	_build_sky_and_environment()
	_build_lights()
	_build_clouds()
	if outdoors() and look != Look.PAPER and not Surf.unseen():
		add_child(Horizon.new(area_center, area_size, -0.18, tree_palette(), 0.5 if look == Look.BEACH_DAY else 1.0))
	var world := get_parent()
	if world:
		world.ready.connect(SurfaceLook.dress.bind(world), CONNECT_ONE_SHOT)
		if not outdoors() and look != Look.SPACE and not Surf.unseen():
			world.ready.connect(_furnish_light.bind(world), CONNECT_ONE_SHOT)

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"wetness", 0.0)
	RenderingServer.global_shader_parameter_set(&"night", 0.0)

## The look with the weather the players picked laid over it.
func _weathered(own: Dictionary) -> Dictionary:
	var cfg := own.duplicate()
	if weather == Weather.NIGHT:
		if look == Look.SPACE:   # dark already: the key light goes down, so lamps and headlights count
			cfg.merge({"sun_energy": 0.45, "ambient_energy": 0.42, "glow": 1.05}, true)
		else:
			cfg.merge(NIGHTLY if outdoors() else NIGHTLY_ROOM, true)
			if look == Look.ALPINE:
				cfg["sun_energy"] = 0.38   # snow throws the moonlight back
	elif weather == Weather.RAIN and look != Look.SPACE:
		if outdoors():
			cfg.merge(RAINY, true)
			if look == Look.ALPINE:   # it snows: brighter, whiter air
				cfg.merge({"fog_color": Color(0.78, 0.84, 0.92), "fog_density": 0.0045, "ambient_energy": 0.8, "sun_energy": 0.6}, true)
		else:
			cfg.merge(RAINY_ROOM, true)
			cfg["sun_energy"] = float(own["sun_energy"]) * 0.42
			cfg["ambient_energy"] = float(own["ambient_energy"]) * 1.15
	return cfg

## What falls from the sky on this track when "Regen" is picked (WeatherFall.Kind).
func falls() -> WeatherFall.Kind:
	if look == Look.SPACE:
		return WeatherFall.Kind.SHOOTING_STARS
	if look == Look.ALPINE or look == Look.CHRISTMAS_EVENING:
		return WeatherFall.Kind.SNOW
	return WeatherFall.Kind.RAIN if outdoors() else WeatherFall.Kind.BUBBLES

## Indoors: what is outside the windows, mirrored light on floor and toys, and the pattern the
## window bars throw into the room.
func _furnish_light(world: Node) -> void:
	var christmas := look == Look.CHRISTMAS_EVENING
	SurfaceLook.dress_windows(world, christmas or weather == Weather.NIGHT, christmas, weather == Weather.RAIN)
	var walls := world.find_child("Walls", true, false) as Node3D
	if walls == null:
		return
	var box := AABB()
	var first := true
	for node in walls.get_children():
		var part := node as MeshInstance3D
		if part:
			var there := part.global_transform * part.get_aabb()
			box = there if first else box.merge(there)
			first = false
	_add_mirror(box)
	if look in [Look.LIVING_ROOM, Look.COZY_ROOM, Look.BATH]:
		_add_window_shadows(box)

func _add_mirror(room: AABB) -> void:
	var probe := ReflectionProbe.new()
	probe.name = "RoomMirror"
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.interior = true
	probe.box_projection = true
	probe.enable_shadows = false
	probe.max_distance = 400.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.blend_distance = 2.0
	probe.size = room.size + Vector3(4, 4, 4)
	probe.position = room.get_center()
	probe.origin_offset = Vector3(0, 14.0 - room.get_center().y, 0)
	add_child(probe)

## The sun shines in as through a row of tall windows: soft bars of shade lie across the floor,
## the furniture and every kart that drives through. Only shadows, nothing to see or to hit.
func _add_window_shadows(room: AABB) -> void:
	var toward := Basis.from_euler(Vector3(-deg_to_rad(_cfg["sun_elevation"]), deg_to_rad(_cfg["sun_azimuth"]), 0.0)) * Vector3.FORWARD
	var high := 74.0
	var shift := toward * (high / absf(toward.y))
	var bars: Array[Rect2] = []
	var pitch := Vector2(19.0, 27.0)
	var lo := Vector2(room.position.x, room.position.z)
	var hi := Vector2(room.end.x, room.end.z)
	var x := lo.x - 10.0
	while x < hi.x + 10.0:
		bars.append(Rect2(x, lo.y - 20.0, 4.5, hi.y - lo.y + 40.0))
		bars.append(Rect2(x + 4.5 + 6.9, lo.y - 20.0, 0.7, hi.y - lo.y + 40.0))
		x += pitch.x
	var z := lo.y - 10.0
	while z < hi.y + 10.0:
		bars.append(Rect2(lo.x - 20.0, z, hi.x - lo.x + 40.0, 6.0))
		bars.append(Rect2(lo.x - 20.0, z + 6.0 + 10.2, hi.x - lo.x + 40.0, 0.7))
		z += pitch.y
	for bar in bars:
		var plate := BoxMesh.new()
		plate.size = Vector3(bar.size.x, 0.2, bar.size.y)
		var node := MeshInstance3D.new()
		node.mesh = plate
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.position = Vector3(bar.get_center().x, high, bar.get_center().y) - Vector3(shift.x, 0.0, shift.z)
		add_child(node)

## Leaf colours that go with this look (Foliage.PALETTES).
func tree_palette() -> String:
	return {Look.GOLDEN_EVENING: "autumn", Look.BEACH_DAY: "beach", Look.JUNGLE: "jungle", Look.ALPINE: "alpine"}.get(look, "summer")

## The day goes by: 0 = the look's own light, 1 = sunset (only outdoors, without rain or night).
func turn_to_evening(u: float) -> void:
	if not outdoors() or weather != Weather.OWN:
		return
	var day: Dictionary = LOOKS[look]
	for key: String in DUSKY:
		_cfg[key] = lerp(day[key], DUSKY[key], u)
	_cfg["clouds"] = "clouds_evening" if u > 0.3 else day["clouds"]
	_env.sky.sky_material = _outdoor_sky()
	_light_up(_env)
	_aim_lights()
	RenderingServer.global_shader_parameter_set(&"night", u * 0.5)

func outdoors() -> bool:
	return int(LOOKS[look]["cloud_count"]) > 0

func _process(delta: float) -> void:
	var half := area_size * 0.5 + Vector3(90, 0, 90)
	for cloud in _clouds:
		cloud.position += _wind * delta
		if cloud.position.x > area_center.x + half.x:
			cloud.position.x -= half.x * 2.0
		if cloud.position.z > area_center.z + half.z:
			cloud.position.z -= half.z * 2.0

# --- Sky, haze, bloom ----------------------------------------------------------------------

func _build_sky_and_environment() -> void:
	var sky := Sky.new()
	sky.sky_material = _space_sky() if look == Look.SPACE else _paper_sky() if look == Look.PAPER else (_outdoor_sky() if outdoors() else _indoor_sky())
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# The sky lights the shade: cool shadows next to warm sunlight give the scene depth.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	# Above Godot's 1.25: deeper colours, less of the washed-out pastel look.
	env.tonemap_agx_contrast = _cfg["agx_contrast"]

	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 3.0
	env.ssao_power = 1.8
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.9

	var wet_road := weather == Weather.RAIN and outdoors() and look != Look.ALPINE
	if (not outdoors() and look != Look.SPACE) or wet_road:
		# Polished floor and toys (or the road in the rain) mirror what stands on them.
		env.ssr_enabled = true
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.4

	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = true
	env.fog_sun_scatter = _cfg["fog_sun_scatter"]
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0

	var volumetric: float = _cfg["volumetric"]
	if volumetric > 0.0:
		# Thin mist that shows the low sun as shafts of light between the trees.
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = volumetric
		env.volumetric_fog_albedo = _cfg["fog_color"]
		env.volumetric_fog_anisotropy = 0.65
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_ambient_inject = 0.3

	env.adjustment_enabled = true
	env.adjustment_saturation = _cfg["saturation"]
	env.adjustment_contrast = _cfg["contrast"]

	var world_env := WorldEnvironment.new()
	world_env.name = "Environment"
	world_env.environment = env
	add_child(world_env)
	_env = env
	_light_up(env)

## What changes with the time of day.
func _light_up(env: Environment) -> void:
	env.ambient_light_energy = _cfg["ambient_energy"]
	env.ambient_light_color = _cfg["ambient_color"]
	env.ambient_light_sky_contribution = _cfg["ambient_sky"]
	env.tonemap_exposure = _cfg["exposure"]
	env.glow_intensity = _cfg["glow"]
	env.glow_bloom = _cfg["bloom"]
	env.fog_light_color = _cfg["fog_color"]
	env.fog_density = _cfg["fog_density"]

## Clouds from a rendered panorama over a deep blue (or evening) sky.
func _outdoor_sky() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/sky.gdshader")
	mat.set_shader_parameter("top", _cfg["sky_top"])
	mat.set_shader_parameter("middle", _cfg["sky_middle"])
	mat.set_shader_parameter("horizon", _cfg["sky_horizon"])
	mat.set_shader_parameter("ground", _cfg["ground"])
	mat.set_shader_parameter("cloud_sun", _cfg["cloud_color"])
	mat.set_shader_parameter("cloud_shade", _cfg["cloud_glow"])
	mat.set_shader_parameter("sun_glow", _cfg["sun_color"])
	mat.set_shader_parameter("glow_size", _cfg["sun_glow_size"])
	mat.set_shader_parameter("clouds", SurfaceLook.texture(_cfg["clouds"]))
	var toward := Basis.from_euler(Vector3(-deg_to_rad(_cfg["sun_elevation"]), deg_to_rad(_cfg["sun_azimuth"]), 0.0)) * Vector3.BACK
	mat.set_shader_parameter("to_sun", toward)
	if weather == Weather.NIGHT:
		mat.set_shader_parameter("stars", 1.0)
		# The moon hangs lower than its light, where the players can see it.
		mat.set_shader_parameter("to_moon", Vector3(toward.x, 0.0, toward.z).normalized() + Vector3(0, 0.27, 0))
	elif weather == Weather.RAIN:
		mat.set_shader_parameter("rainbow", 1.0)
	return mat

## Stars, a milky way and coloured clouds of gas all round, below the road too.
func _space_sky() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/space.gdshader")
	return mat

## A sky scribbled with a wax crayon, with drawn hills; at night dark blue with drawn stars.
func _paper_sky() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/paper_sky.gdshader")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	if weather == Weather.NIGHT:
		var toward := Basis.from_euler(Vector3(-deg_to_rad(_cfg["sun_elevation"]), deg_to_rad(_cfg["sun_azimuth"]), 0.0)) * Vector3.BACK
		mat.set_shader_parameter("stars", 1.0)
		mat.set_shader_parameter("to_moon", Vector3(toward.x, 0.0, toward.z).normalized() + Vector3(0, 0.32, 0))
		mat.set_shader_parameter("paper", Color(0.16, 0.2, 0.42))
		mat.set_shader_parameter("blue", Color(0.07, 0.1, 0.3))
		mat.set_shader_parameter("deep", Color(0.03, 0.05, 0.2))
		mat.set_shader_parameter("hill_near", Color(0.08, 0.24, 0.2))
		mat.set_shader_parameter("hill_far", Color(0.12, 0.22, 0.42))
		mat.set_shader_parameter("line", Color(0.02, 0.08, 0.1))
	elif weather == Weather.RAIN:
		mat.set_shader_parameter("paper", Color(0.8, 0.83, 0.86))
		mat.set_shader_parameter("blue", Color(0.46, 0.56, 0.68))
		mat.set_shader_parameter("deep", Color(0.3, 0.42, 0.6))
	return mat

func _indoor_sky() -> ProceduralSkyMaterial:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = _cfg["sky_top"]
	sky_material.sky_horizon_color = _cfg["sky_horizon"]
	sky_material.sky_curve = 0.11
	sky_material.ground_bottom_color = _cfg["ground"]
	sky_material.ground_horizon_color = _cfg["sky_horizon"]
	sky_material.ground_curve = 0.06
	sky_material.sun_angle_max = 22.0
	sky_material.sun_curve = 0.12
	return sky_material

# --- Sun and fill light --------------------------------------------------------------------

func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_angular_distance = 0.9 if outdoors() else 0.35       # soft shadow edges that widen with distance
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.4
	sun.shadow_opacity = 0.92
	sun.shadow_blur = 1.3
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 95.0
	sun.directional_shadow_fade_start = 0.85
	add_child(sun)

	# A weak, cool light from the opposite side lifts the shaded faces without flattening them.
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_specular = 0.0
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	_sun = sun
	_fill = fill
	_aim_lights()

func _aim_lights() -> void:
	_sun.rotation_degrees = Vector3(-float(_cfg["sun_elevation"]), _cfg["sun_azimuth"], 0.0)
	_sun.light_color = _cfg["sun_color"]
	_sun.light_energy = _cfg["sun_energy"]
	_fill.rotation_degrees = Vector3(-32.0, float(_cfg["sun_azimuth"]) + 165.0, 0.0)
	_fill.light_color = _cfg["fill_color"]
	_fill.light_energy = _cfg["fill_energy"]

# --- Clouds --------------------------------------------------------------------------------

## Drifting balls nobody sees: they only throw the cloud shadows that wander over the track. The
## clouds in the sky are part of the sky picture.

func _build_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + look
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 14
	puff.rings = 7
	var material := StandardMaterial3D.new()
	material.albedo_color = _cfg["cloud_color"]
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = _cfg["cloud_glow"]
	material.emission_energy_multiplier = 0.45
	material.disable_fog = true
	puff.material = material
	var half := area_size * 0.5 + Vector3(90, 0, 90)
	for i in int(_cfg["cloud_count"]):
		var cloud := Node3D.new()
		cloud.name = "Cloud%d" % i
		cloud.position = area_center + Vector3(rng.randf_range(-half.x, half.x), rng.randf_range(34.0, 52.0) + float(_cfg.get("cloud_lift", 0.0)), rng.randf_range(-half.z, half.z))
		var size := rng.randf_range(0.8, 1.5)
		for k in rng.randi_range(4, 6):
			var blob := MeshInstance3D.new()
			blob.mesh = puff
			blob.position = Vector3((k - 2.5) * 3.6 * size, rng.randf_range(-0.6, 1.2), rng.randf_range(-2.2, 2.2))
			blob.scale = Vector3(rng.randf_range(3.5, 6.0), rng.randf_range(2.0, 3.3), rng.randf_range(3.2, 5.2)) * size
			blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			cloud.add_child(blob)
		add_child(cloud)
		_clouds.append(cloud)

# --- Things floating in the air near a camera ----------------------------------------------

## Returns a node to add under a player's camera: glowing dust in the sunlight, and petals
## (day) or autumn leaves (evening) drifting past. They stay in the world as the camera moves on.
func make_camera_weather() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Weather"
	if Surf.unseen():
		return holder
	if (_cfg["mote_color"] as Color).a > 0.0:
		holder.add_child(_make_motes())
	if weather == Weather.RAIN:
		holder.add_child(WeatherFall.new(falls()))
	if int(_cfg["leaf_amount"]) > 0:
		holder.add_child(_make_leaves())
	return holder

func _make_motes() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9.0, 3.0, 9.0)
	process.direction = Vector3(1, 0.2, 0.4)
	process.spread = 180.0
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.35
	process.gravity = Vector3(0.12, 0.03, 0.05)
	process.scale_min = 0.03
	process.scale_max = 0.16 if weather == Weather.NIGHT else 0.085   # fireflies
	process.color = _cfg["mote_color"]
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.5
	process.turbulence_noise_scale = 3.0
	process.alpha_curve = _fade_curve()

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = load("res://assets/fx/dot.png")
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.disable_fog = true
	var quad := QuadMesh.new()
	quad.material = material

	var motes := GPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = 90 if weather == Weather.NIGHT and outdoors() else 260
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.local_coords = false
	motes.process_material = process
	motes.draw_pass_1 = quad
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	motes.position = Vector3(0, -0.5, -9.0)
	return motes

func _make_leaves() -> GPUParticles3D:
	var colors: Array = _cfg["leaf_colors"]
	var ramp := Gradient.new()
	var offsets := PackedFloat32Array()
	var ramp_colors := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / maxf(1.0, colors.size() - 1.0))
		ramp_colors.append(colors[i])
	ramp.offsets = offsets
	ramp.colors = ramp_colors
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(11.0, 2.5, 11.0)
	process.direction = Vector3(1, -0.3, 0.45)
	process.spread = 35.0
	process.initial_velocity_min = 0.6
	process.initial_velocity_max = 1.8
	process.gravity = Vector3(0, -0.55, 0)
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -160.0
	process.angular_velocity_max = 160.0
	process.scale_min = 0.16
	process.scale_max = 0.3
	process.color_initial_ramp = ramp_texture
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.8
	process.turbulence_noise_scale = 2.0
	process.alpha_curve = _fade_curve()

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = load("res://assets/fx/leaf.png")
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.material = material

	var leaves := GPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.amount = int(_cfg["leaf_amount"])
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.local_coords = false
	leaves.process_material = process
	leaves.draw_pass_1 = quad
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	leaves.position = Vector3(-3.0, 3.0, -10.0)
	return leaves

func _fade_curve() -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(0.8, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture
