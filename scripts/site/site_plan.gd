class_name SitePlan extends RefCounted
## What is built on the Große Baustelle and where: seven projects, each a row of phases. A phase says
## which work it is (scripts/site/works), who drives what, and one line for whoever can read.
## Coordinates in metres, the field is -48 .. 48, the gate is in the south (+z).

const ROAD_HALF := 3.5
## (No const: Godot makes zeros of the points of nested arrays then.)
static var ROADS: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(0, 45), Vector2(0.5, 36), Vector2(-1.5, 26), Vector2(-1.5, 16), Vector2(0, 8), Vector2(0, 0)]),
	PackedVector2Array([Vector2(-41, 1), Vector2(-28, 0), Vector2(-14, -0.5), Vector2(0, 0), Vector2(14, -0.5), Vector2(28, 0), Vector2(41, 1)]),
]
const HOUSE := Vector3(-27, 0, 13)
const TOWER := Vector3(27, 0, 13)
const LAKE := Vector3(20, 0, -25)
const LAKE_R := 11.0
const LAKE_DEEP := 1.6
const WATER := -0.35                 ## height of the full lake
const HILL_Z := -25.0
const HILL_LIP := -1.0
const HILL_FOOT := -25.0
const HILL_HIGH := 3.8
const BRIDGE_X := 26.0
const BRIDGE_HIGH := 2.4
const HOUSE_HEAP := Vector3(-27, 0, 30)
const TOWER_HEAP := Vector3(27, 0, 30)
const SUPPLY := Vector3(-38, 0, -37)
const GRAVEL := Vector3(40, 0, -39)
const PLAY := Vector3(30, 0, 30)     ## the playground, where the heap of the tower was
const PLAY_NEAR := 8.5
const SANDPIT := Vector3(23, 0, 30)
const SANDPIT_R := 5.4
const PLAY_HILL := Vector3(38, 0, 37)
## Where the toys play: in the sand, round the pool, on the little hill.
const SEATS: Array[Vector3] = [Vector3(21, 0, 29), Vector3(24.5, 0, 31.5), Vector3(38, 0, 36.5), Vector3(22, 0, 32.5), Vector3(29.5, 0, 24), Vector3(34, 0, 30), Vector3(25, 0, 28), Vector3(30, 0, 32)]
const GROUND := -0.1                 ## top of a concrete floor

## Humps of earth in the way of the road [x, z, radius, m³], and the holes they fit into.
const HUMPS := [[-1.5, 33.0, 3.0, 9.0], [0.5, 20.0, 3.2, 10.0], [-1.0, 9.0, 3.0, 8.0], [-11.0, 0.5, 3.2, 10.0], [-24.0, -0.5, 3.0, 9.0], [-36.0, 0.5, 2.8, 8.0], [10.0, -0.5, 3.0, 9.0], [22.0, 0.5, 3.2, 10.0], [35.0, 0.0, 3.0, 9.0]]
const DENTS := [[-0.5, 27.0, 2.9, 0.9], [-1.5, 14.0, 2.9, 0.9], [-18.0, 0.0, 3.0, 0.9], [-30.5, 0.0, 2.8, 0.9], [5.0, 0.0, 2.8, 0.8], [16.0, 0.0, 3.0, 0.9], [29.0, 0.0, 2.9, 0.9]]

const PROJECTS := [
	{"id": "road", "icon": "site_road", "name": "Die Straße", "hello": "Heute bauen wir eine Straße!", "done": "Die Straße ist fertig!", "eye": Vector3(22, 19, 45), "at": Vector3(0, 0, 10), "phases": [
		{"work": "push", "zone": "road", "cars": ["raupe", "raupe"], "line": "Schiebt die Erdhaufen in die Löcher!"},
		{"work": "roll", "zone": "road", "cars": ["walze", "walze"], "line": "Walzt die ganze Straße glatt und schwarz!"},
		{"work": "crane", "build": "lamps", "cars": ["kran", "kran"], "line": "Holt die Laternen und stellt sie an die Straße!"},
		{"work": "gates", "gates": "road", "cars": ["kipper", "feuerwehr"], "line": "Probefahrt! Fahrt durch alle Tore!"}]},
	{"id": "house", "icon": "site_house", "name": "Das Haus", "hello": "Hier soll ein Haus stehen!", "done": "Das Haus ist fertig!", "eye": Vector3(-14, 10, -10), "at": Vector3(-27, 3.5, 13), "phases": [
		{"work": "earth", "pit": "house_pit", "heap": "house_heap", "to": "hill", "cars": ["bagger", "kipper"], "line": "Baggert eine Grube für das Haus!"},
		{"work": "earth", "heap": "house_heap", "to": "hill", "cars": ["kipper", "kipper"], "line": "Fahrt die Erde weg! Aus ihr wird ein Berg."},
		{"work": "pour", "zone": "house_floor", "cars": ["betonmischer", "betonmischer"], "line": "Füllt die Grube mit Beton!"},
		{"work": "crane", "build": "house", "cars": ["kran", "kran"], "line": "Holt die Teile und baut das Haus auf!"}]},
	{"id": "tower", "icon": "site_tower", "name": "Der Turm", "hello": "Und jetzt ein Turm, höher als alle Häuser!", "done": "Der Turm ist fertig!", "eye": Vector3(4, 13, -13), "at": Vector3(27, 11, 13), "phases": [
		{"work": "earth", "pit": "tower_pit", "heap": "tower_heap", "to": "hill", "cars": ["kipper", "bagger"], "line": "Ein Turm braucht eine tiefe Grube. Baggert!"},
		{"work": "earth", "heap": "tower_heap", "to": "hill", "cars": ["kipper", "kipper"], "line": "Bringt die Erde zum Berg!"},
		{"work": "pour", "zone": "tower_floor", "cars": ["betonmischer", "betonmischer"], "line": "Füllt die Grube mit Beton!"},
		{"work": "crane", "build": "tower", "cars": ["kran", "kran"], "line": "Stapelt die Stockwerke aufeinander!"}]},
	{"id": "lake", "icon": "site_lake", "name": "Der See", "hello": "Die Enten wünschen sich einen See!", "done": "Der See ist fertig!", "eye": Vector3(20, 15, 1), "at": Vector3(20, -1, -25), "phases": [
		{"work": "earth", "pit": "lake", "to": "hill", "cars": ["bagger", "bagger"], "line": "Baggert ein großes Loch für den See!"},
		{"work": "spread", "zone": "shore", "cars": ["kipper", "kipper"], "line": "Kippt Sand ans Ufer: Das wird der Strand!"},
		{"work": "water", "cars": ["feuerwehr", "feuerwehr"], "line": "Wasser marsch! Spritzt den See voll!"}]},
	{"id": "hill", "icon": "site_hill", "name": "Die Sprungschanze", "hello": "Aus der ganzen Erde wird eine Sprungschanze!", "done": "Die Sprungschanze ist fertig!", "eye": Vector3(8, 13, -1), "at": Vector3(-6, 1, -25), "phases": [
		{"work": "earth", "heap": "supply", "to": "hill", "until_full": true, "cars": ["kipper", "kipper"], "line": "Dem Berg fehlt noch Erde. Bringt sie her!"},
		{"work": "roll", "zone": "jump_road", "cars": ["walze", "walze"], "line": "Walzt eine Straße auf den Berg!"},
		{"work": "jump", "cars": ["raupe", "bagger"], "line": "Fahrt den Berg hoch und springt in den See!"}]},
	{"id": "bridge", "icon": "site_bridge", "name": "Die Brücke", "hello": "Die Tiere wollen über den See!", "done": "Die Brücke ist fertig!", "eye": Vector3(45, 9, -13), "at": Vector3(25, 1, -25), "phases": [
		{"work": "earth", "heap": "gravel", "to": "ramps", "until_full": true, "cars": ["kipper", "kipper"], "line": "Kippt zwei Rampen für die Brücke auf!"},
		{"work": "crane", "build": "bridge", "cars": ["kran", "kran"], "line": "Setzt die Brücke zusammen!"},
		{"work": "gates", "gates": "bridge", "cars": ["feuerwehr", "kipper"], "line": "Fahrt als Erste über die Brücke!"}]},
	{"id": "playground", "icon": "site_playground", "name": "Der Spielplatz", "hello": "Zum Schluss: ein Spielplatz für alle Tiere!", "done": "Der Spielplatz ist fertig. Alle Tiere spielen!", "eye": Vector3(14, 12, 47), "at": Vector3(31, 1.5, 29), "phases": [
		{"work": "earth", "pit": "sandpit", "to": "play_hill", "cars": ["bagger", "bagger"], "line": "Baggert einen Sandkasten!"},
		{"work": "spread", "zone": "sandpit", "cars": ["kipper", "kipper"], "line": "Kippt Sand in den Sandkasten!"},
		{"work": "crane", "build": "playground", "cars": ["kran", "kran"], "line": "Stellt die Spielgeräte auf!"},
		{"work": "fetch", "cars": ["kipper", "feuerwehr"], "line": "Holt die Tiere ab! Sie winken euch."}]},
]

## The same place in words, for the saved file: numbers would shift when a project or phase is added.
static func names_of(p: int, q: int) -> Dictionary:
	return {
		"project_id": PROJECTS[p]["id"] if p < PROJECTS.size() else "",
		"phase_id": _phase_id(PROJECTS[p]["phases"][q]) if p < PROJECTS.size() else "",
		"last_built": PROJECTS[p - 1]["id"] if p > 0 else "",
	}

## Where a saved state belongs in today's plan: project and phase as numbers, and whether it is the `same`
## phase as then. When everything was built and the plan has grown since, the new project comes next.
static func place_of(state: Dictionary) -> Dictionary:
	var p := clampi(int(state.get("project", 0)), 0, PROJECTS.size())
	var q := int(state.get("phase", 0))
	if not state.has("project_id"):
		var known := p < PROJECTS.size() and q >= 0 and q < (PROJECTS[p]["phases"] as Array).size()
		return {"project": p, "phase": q if known else 0, "same": known}
	var here := project(state["project_id"])
	if here >= 0:
		var phases: Array = PROJECTS[here]["phases"]
		for k in phases.size():
			if _phase_id(phases[k]) == state.get("phase_id"):
				return {"project": here, "phase": k, "same": true}
		return {"project": here, "phase": 0, "same": false}
	var last := project(str(state.get("last_built", "")))
	return {"project": last + 1 if last >= 0 else p, "phase": 0, "same": false}

## What is done, and to what: no project does the same work twice in the same place.
static func _phase_id(spec: Dictionary) -> String:
	var parts: Array[String] = [spec["work"]]
	for key: String in ["pit", "heap", "zone", "build", "gates"]:
		if spec.has(key):
			parts.append(str(spec[key]))
	return " ".join(parts)

static func project(id: String) -> int:
	for k in PROJECTS.size():
		if PROJECTS[k]["id"] == id:
			return k
	return -1

static func to_road(x: float, z: float) -> float:
	var best := INF
	var p := Vector2(x, z)
	for line in ROADS:
		for k in line.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p))
	return best

## The earth as they find it: nearly flat, grass in the corners, humps and dents where the road will be.
static func lay_out(earth: Earth) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.05
	for iz in Earth.N:
		for ix in Earth.N:
			var i := earth.index(ix, iz)
			var x := ix * Earth.CELL - Earth.SIDE * 0.5
			var z := iz * Earth.CELL - Earth.SIDE * 0.5
			var rim := clampf((47.0 - maxf(absf(x), absf(z))) / 4.0, 0.0, 1.0)
			earth.h[i] = noise.get_noise_2d(x, z) * 0.16 * rim
			earth.set_top(i, Earth.Top.GRASS, 1.0 if noise.get_noise_2d(x * 0.8 + 300, z * 0.8) > 0.12 or rim < 0.7 else 0.0)
			if ix < 2 or iz < 2 or ix >= Earth.N - 2 or iz >= Earth.N - 2:
				earth.hard[i] = 1
	for dent: Array in DENTS:
		earth.dig(Vector3(dent[0], 0, dent[1]), dent[2], dent[3])
	for hump: Array in HUMPS:
		earth.heap(Vector3(hump[0], 0, hump[1]), hump[2], hump[3])
	_cone(earth, SUPPLY, 150.0)
	_cone(earth, GRAVEL, 235.0)
	earth.moved = 0.0

static func _cone(earth: Earth, at: Vector3, volume: float) -> void:
	var r := pow(volume * 3.0 / (PI * 0.5), 1.0 / 3.0)
	for iz in Earth.N:
		for ix in Earth.N:
			var d := earth._far(ix, iz, at)
			if d < r:
				var i := earth.index(ix, iz)
				earth.h[i] += (r - d) * 0.5
				earth.set_top(i, Earth.Top.GRASS, 0.0)
				earth.set_top(i, Earth.Top.FRESH, 0.7)

static func zones(earth: Earth) -> Dictionary:
	var out := {}
	out["road"] = SiteZone.new(earth).by_plan(func(x: float, z: float) -> float: return 0.0 if to_road(x, z) < ROAD_HALF and absf(z) < 45.5 else SiteZone.OUT)
	out["house_pit"] = _pit(earth, HOUSE, Vector2(8.4, 6.4), 1.25)
	out["house_floor"] = _box(earth, HOUSE, Vector2(8.2, 6.2), GROUND)
	out["house_heap"] = _round(earth, HOUSE_HEAP, 9.0)
	out["tower_pit"] = _pit(earth, TOWER, Vector2(6.6, 6.6), 1.7)
	out["tower_floor"] = _box(earth, TOWER, Vector2(6.4, 6.4), GROUND)
	out["tower_heap"] = _round(earth, TOWER_HEAP, 9.0)
	out["supply"] = _round(earth, SUPPLY, 9.0)
	out["gravel"] = _round(earth, GRAVEL, 7.9)
	out["lake"] = SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		var inside := LAKE_R - Vector2(x - LAKE.x, z - LAKE.z).length()
		return maxf(-LAKE_DEEP, -inside * 0.45) if inside > 0.0 else SiteZone.OUT)
	out["sandpit"] = SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		var inside := SANDPIT_R - Vector2(x - SANDPIT.x, z - SANDPIT.z).length()
		return maxf(-0.85, -inside * 0.5) if inside > 0.0 else SiteZone.OUT)
	var mound := SiteZone.new(earth)
	mound.only_up = true
	out["play_hill"] = mound.by_plan(func(x: float, z: float) -> float:
		var y := (5.4 - Vector2(x - PLAY_HILL.x, z - PLAY_HILL.z).length()) * 0.42
		return minf(y, 1.7) if y > 0.05 else SiteZone.OUT)
	out["shore"] = SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		var d := Vector2(x - LAKE.x, z - LAKE.z).length()
		return 0.0 if d > LAKE_R - 2.4 and d < LAKE_R + 2.0 else SiteZone.OUT)
	var hill := SiteZone.new(earth)
	hill.only_up = true
	out["hill"] = hill.by_plan(func(x: float, z: float) -> float:
		var y := hill_y(x, z)
		return y if y > 0.05 else SiteZone.OUT)
	out["jump_road"] = SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		return hill_y(x, z) if absf(z - HILL_Z) < 3.4 and x > HILL_FOOT - 6.0 and x < HILL_LIP + 0.5 else SiteZone.OUT)
	var ramps := SiteZone.new(earth)
	ramps.only_up = true
	out["ramps"] = ramps.by_plan(func(x: float, z: float) -> float:
		var s := absf(z - LAKE.z)
		var y := clampf((18.8 - s) * BRIDGE_HIGH / 6.6, -9.0, BRIDGE_HIGH) if s > 10.4 else BRIDGE_HIGH - (10.4 - s) * 0.54
		y -= maxf(0.0, absf(x - BRIDGE_X) - 2.8) * 0.54
		return y if y > -LAKE_DEEP and (y > 0.05 or Vector2(x - LAKE.x, z - LAKE.z).length() < LAKE_R) else SiteZone.OUT)
	return out

## The jump: a long way up from the west, a lip, and down toward the lake.
static func hill_y(x: float, z: float) -> float:
	var y := (x - HILL_FOOT) / (HILL_LIP - HILL_FOOT) * HILL_HIGH if x < HILL_LIP else HILL_HIGH - (x - HILL_LIP) * 0.54
	return maxf(0.0, y - maxf(0.0, absf(z - HILL_Z) - 4.2) * 0.52)

static func _pit(earth: Earth, at: Vector3, half: Vector2, deep: float) -> SiteZone:
	return SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		var inside := minf(half.x - absf(x - at.x), half.y - absf(z - at.z))
		return maxf(-deep, -inside * 0.54) if inside > 0.0 else SiteZone.OUT)

static func _box(earth: Earth, at: Vector3, half: Vector2, y: float) -> SiteZone:
	return SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		return y if absf(x - at.x) < half.x and absf(z - at.z) < half.y else SiteZone.OUT)

static func _round(earth: Earth, at: Vector3, r: float) -> SiteZone:
	return SiteZone.new(earth).by_plan(func(x: float, z: float) -> float:
		return 0.0 if Vector2(x - at.x, z - at.z).length() < r else SiteZone.OUT)
