class_name TrackDef extends Resource
## One selectable track. The files in data/tracks/ are written by the track builders in tools/.

@export var id := ""
@export var display_name := ""
@export var sort_order := 100
@export_file("*.tscn") var scene_path := ""
## Laps for a race on this track.
@export var laps := 5
## The shape of the track for the menu button: points in a -1..1 box, in driving order.
@export var outline := PackedVector2Array()
## A track the family has painted ("Strecke malen"): built from this when the race starts, no scene.
var drawing: Drawing

## The picture on the menu button: assets/ui/tracks/<id>.jpg (null: none made yet).
func picture() -> Texture2D:
	var path := "res://assets/ui/tracks/%s.jpg" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
