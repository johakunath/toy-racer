class_name MissionDef extends Resource
## One mission of the Kiez-Einsatz (rescue missions in Spielzeugstadt): who calls, from where,
## which vehicle helps, and what there is to do. A new mission is one .tres file in data/missions/;
## new code only when its job is a new kind (RescueJob.KINDS).

@export var id := ""
@export var display_name := ""
@export var sort_order := 100
## The number on the phone: 112 (fire, ambulance) or 110 (police).
@export var phone := "112"
## Who can help: a kart id (data/karts) or a toy vehicle's driver id (data/drivers).
@export var vehicle := "feuerwehr"
## The toy that calls (assets/models/toys/<caller>.glb) and how tall it stands, in metres.
@export var caller := "loewe"
@export var caller_height := 5.0
## The kind of job (RescueJob.KINDS).
@export var job := "hose"
## Where it happens, on the ground (x, z), and which way the scene looks (radians, 0 = south).
@export var place := Vector2.ZERO
@export var place_yaw := 0.0
## The way starts at `place`'s doorstep: this far in front of the scene (metres).
@export var arrive_distance := 14.0
## Where the vehicle leaves from, and comes home to.
@export var home := Vector2.ZERO
@export var home_yaw := 0.0

func scene_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, place_yaw), Vector3(place.x, 0.0, place.y))

func home_transform(side := 0.0) -> Transform3D:
	var turn := Basis(Vector3.UP, home_yaw)
	return Transform3D(turn, Vector3(home.x, 0.0, home.y) + turn.x * side)
