class_name WorldDef extends Resource
## One open world for the "Entdecken" mode (free driving, lost things, friends, bedtime).
## Add a world by adding one .tres file in data/worlds/; its scene is written by a builder in tools/.

@export var id := ""
@export var display_name := ""
@export var sort_order := 100
@export_file("*.tscn") var scene_path := ""
## A world with a game of its own (the Sandkasten) names that game's scene; empty = Entdecken.
@export_file("*.tscn") var mode_scene := ""
## Icon name in assets/icons/ for the menu button.
@export var icon := "home"
## Picture of the world for the menu button (16:9, made with tools/look_shot.tscn).
@export var picture: Texture2D
## The way into other worlds (PictureDoor): world id -> Vector4(x, y, z, degrees its front is turned).
@export var doors: Dictionary[String, Vector4] = {}
## The world has a light switch of its own (Kinderzimmer): "Nacht" starts with the lamp off.
@export var own_night := false
