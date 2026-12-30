class_name SiteWork extends RefCounted
## One phase of a project: what the vehicles do to the site, how far it has come, and where the next
## bit of work waits for each player. SiteGame ticks it.
##
## A child does the work: nothing here goes on without a key. Aiming is the machine's business.

var game: SiteGame
var phase: Dictionary
var world: SiteWorld
var earth: Earth
var whole := 1.0                 ## how much there was to do at the beginning (kept over evenings)

func setup(p_game: SiteGame, p_phase: Dictionary) -> SiteWork:
	game = p_game
	phase = p_phase
	world = game.site
	earth = world.earth
	return self

func zone(id: String) -> SiteZone:
	return world.zones[id] as SiteZone

## The first time this phase starts (not when an evening goes on in the middle of it).
func measure() -> float:
	return 1.0

func begin() -> void:
	pass

## His tool, every physics tick.
func work(_rig: SiteRig, _delta: float) -> void:
	pass

func tick(_delta: float) -> void:
	pass

## Where he is needed next (INF: nowhere).
func target(_rig: SiteRig) -> Vector3:
	return Vector3.INF

## Where the other player works (INF: he is alone).
func other(rig: SiteRig) -> Vector3:
	for r: SiteRig in game.rigs:
		if r != rig:
			return r.spot(2.0)
	return Vector3.INF

## True: no way round anything, straight to the target (up the hill).
func straight(_rig: SiteRig) -> bool:
	return false

## What to do, for whoever can read ("" = the phase's own line stays).
func line(_rig: SiteRig) -> String:
	return ""

## 0 .. 1, for the tube at the top.
func progress() -> float:
	return 0.0

func is_done() -> bool:
	return progress() >= 1.0

func finish() -> void:
	pass

## The zone that gets its last centimetres now (SiteGame lets it settle).
func settling() -> SiteZone:
	return null

## His tool works while he drives: no key to press, only to steer.
func while_driving() -> bool:
	return false

## Pieces the crane has set so far (kept over evenings).
func count() -> int:
	return 0
