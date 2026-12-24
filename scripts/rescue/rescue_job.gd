class_name RescueJob extends Node3D
## What there is to do at a mission's scene. The node stands at the scene (x to the right as seen
## from the street, z toward the street). Built when the town loads, so smoke and callers can be
## seen from afar. The Kiez-Einsatz (Rescue) parks the vehicles, shows the big stage and calls
## tick() until `finished`. A job never fails and never waits for a press: it always gets done.

## job id in MissionDef -> script
const KINDS := {"hose": "res://scripts/rescue/hose_job.gd"}
const TOY := "res://assets/models/toys/%s.glb"
const MODEL := "res://assets/models/rescue/%s.glb"

var mission: MissionDef
var stage: RescueStage
var explorers: Array[Explorer] = []
var steer: Array[float] = []       ## what each player holds right now: -1 left .. +1 right
var finished := false

static func make(def: MissionDef) -> RescueJob:
	var job := (load(KINDS[def.job]) as GDScript).new() as RescueJob
	job.mission = def
	job.name = "Job_%s" % def.id
	job.transform = def.scene_transform()
	return job

## Builds the scene in the town (called once, before the floor map is made).
func build() -> void:
	pass

## Someone has called: the trouble starts (it can be seen from the street).
func alarm() -> void:
	pass

## The picture in the phone's bubble: [camera at, looking at] in the job's space.
func picture() -> Array[Vector3]:
	return [Vector3(0, 5, 20), Vector3(0, 4, 0)]

## Where player `index` of `count` parks for the job, in the job's space.
func parking(_index: int, _count: int) -> Transform3D:
	return Transform3D.IDENTITY

## The vehicles are parked, the stage is open.
func start() -> void:
	pass

func tick(_delta: float) -> void:
	finished = true

## The vehicles drive home: what is left of the scene.
func leave() -> void:
	pass

## What is going on right now, for the checks' pictures.
func moment() -> String:
	return ""

# --- Helpers ---------------------------------------------------------------------------------

func model(id: String, size := 1.0, at := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var node := (load(MODEL % id) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	node.position = at
	(parent if parent else self as Node3D).add_child(node)
	ToyLook.apply(node, ToyLook.Kind.KART)
	return node

func to_scene(p: Vector3) -> Vector3:
	return global_transform * p
