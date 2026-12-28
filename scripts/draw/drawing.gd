class_name Drawing extends RefCounted
## What the family has painted on the giant sheet ("Strecke malen"): the line that becomes the road
## and the pictures beside it, in metres on the paper. DrawnTrack makes a race track of it.

const PICTURE := "res://assets/crayon/%s.png"
## The pictures to paint, in the order they come, with the height of the card in metres.
const TALL := {
	"baum": 7.4, "blume": 4.4, "haus": 8.0, "dino": 7.0, "tanne": 8.4, "katze": 4.6, "rakete": 8.2,
	"pilz": 4.0, "auto": 4.6, "schnecke": 3.8, "eis": 5.4, "herz": 4.6,
}
## Half its width, so it keeps off the road.
const HALF := {
	"baum": 2.9, "blume": 1.6, "haus": 3.6, "dino": 3.1, "tanne": 2.8, "katze": 2.0, "rakete": 2.6,
	"pilz": 1.8, "auto": 2.1, "schnecke": 1.8, "eis": 1.7, "herz": 1.9,
}

var line := PackedVector2Array()       ## from the flag round to the flag
var color := Color("e8402f")
var pictures: Array[Dictionary] = []   ## {"kind", "at": Vector2, "turn": radians}
var number := 0                        ## the how many-th track the family painted

static func kinds() -> Array:
	return TALL.keys()

func add_picture(kind: String, at: Vector2, turn: float) -> void:
	pictures.append({"kind": kind, "at": at, "turn": turn})

## For the settings file.
func to_dict() -> Dictionary:
	return {"line": line, "color": color, "pictures": pictures, "number": number}

static func from_dict(data: Dictionary) -> Drawing:
	var d := Drawing.new()
	d.line = data.get("line", PackedVector2Array())
	d.color = data.get("color", d.color)
	d.number = data.get("number", 0)
	for p: Dictionary in data.get("pictures", []):
		if TALL.has(p.get("kind", "")) and p.get("at") is Vector2:
			d.add_picture(p["kind"], p["at"], float(p.get("turn", 0.0)))
	return d

## A made-up drawing for the checks and pictures: a bean, an eight, a flower with loops, a tangle.
static func sample(number: int) -> Drawing:
	var d := Drawing.new()
	d.color = [Color("e8402f"), Color("2f7fe8"), Color("8e44d8"), Color("2fa84a")][posmod(number, 4)]
	for k in 120:
		var t := TAU * k / 120.0
		var p := Vector2.ZERO
		match posmod(number, 4):
			0: p = Vector2(-42.0 * sin(t) - 9.0 * sin(2.0 * t + 0.6), 25.0 * cos(t) + 8.0 * sin(3.0 * t))
			1: p = Vector2(-44.0 * sin(t), 27.0 * sin(2.0 * t + 0.35) * 0.9)
			2: p = Vector2(-30.0 * sin(t) - 18.0 * sin(-2.0 * t), 22.0 * cos(t) + 15.0 * cos(-2.0 * t))
			3: p = Vector2(-34.0 * sin(t) + 14.0 * cos(4.0 * t), 20.0 * cos(t) + 11.0 * sin(3.0 * t + 1.0))
		d.line.append(p)
	var all := kinds()
	for k in 14:
		var at := d.line[k * 8] * (1.3 if k % 3 else 0.72)
		d.add_picture(all[k % all.size()], at, k * 0.5)
	return d
