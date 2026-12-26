class_name DrawnTrack extends RoadBuilder
## Makes a race track of what the family has painted (Drawing), while the game runs: PaintedLine
## makes the line drivable, RoadBuilder lays the road along it (wax on paper, crayons as barriers,
## bridges of card), and the painted pictures stand up beside it. Where they painted little, more
## pictures come by themselves, and things from the pencil case lie about as big as houses.

const ID := "gemalt"
const RACE_METRES := 2400.0      ## a race is about this long: 4 to 5 minutes for a kid
const GROUND := -0.18
const EDGE := HALF_WIDTH + 0.6
const CARDS := 95                ## pictures on the track, the painted ones among them

static var _lines := {}

var line: PaintedLine
var bent := {}                   ## number of a painted picture -> where it stands now (Vector3)

var _rng := RandomNumberGenerator.new()
var _taken: Array[Vector3] = []  ## x, z, radius

func _say(_text: String) -> void:
	pass

## The whole track, ready to race on.
static func build(drawing: Drawing) -> Track:
	return DrawnTrack.new().make(drawing)

static func laps(length: float) -> int:
	return clampi(roundi(RACE_METRES / maxf(length, 1.0)), 3, 6)

## What the race and the menu need to know about a painted track.
static func def_for(drawing: Drawing) -> TrackDef:
	var def := TrackDef.new()
	def.id = ID
	def.display_name = "Unsere Strecke"
	def.drawing = drawing
	var painted := line_of(drawing)
	def.laps = laps(painted.length())
	var far := 1.0
	for p in painted.points:
		far = maxf(far, maxf(absf(p.x), absf(p.y)))
	for p in painted.points:
		def.outline.append(p / far)
	return def

## The drivable line of a drawing. The last few are remembered: the show, the race and the menu ask.
static func line_of(drawing: Drawing) -> PaintedLine:
	var key := hash(drawing.line)
	if not _lines.has(key):
		if _lines.size() > 8:
			_lines.clear()
		_lines[key] = PaintedLine.from(drawing.line)
	return _lines[key]

## Worked out somewhere else (DrawGame does it beside the picture, which would stand still for so long).
static func remember(drawing: Drawing, painted: PaintedLine) -> void:
	_lines[hash(drawing.line)] = painted

func make(drawing: Drawing) -> Track:
	line = line_of(drawing)
	var cfg := {"id": ID, "points": Array(line.points), "point_heights": Array(line.heights), "zones": [[0.0, "buntstift"]]}
	if line.jump_s > 0.0:
		cfg["jump"] = line.jump_s
		cfg["jump_height"] = 1.15
	if lay_out(cfg) != OK:
		# Cannot happen (tools/drawn_track_check.gd tries hundreds); a round track is better than none.
		push_warning("The painted line could not be built; a round one instead.")
		line = PaintedLine.from(PackedVector2Array())
		cfg = {"id": ID, "points": Array(line.points), "zones": [[0.0, "buntstift"]]}
		lay_out(cfg)
	_paint(drawing.color)
	_rng.seed = hash(drawing.line)
	var root := _new_track(cfg)
	var lo := Vector3(INF, 0, INF)
	var hi := -lo
	for p in _pos:
		lo = lo.min(p)
		hi = hi.max(p)
	var center := (lo + hi) * 0.5
	center.y = 0.0
	var size := Vector3(hi.x - lo.x, 0, hi.z - lo.z)
	TrackKit.add_atmosphere(root, Atmosphere.Look.PAPER, center, size)
	TrackKit.add_ground_collider(root)
	PaperWorld.add_sheet(root, GROUND, 1.0)
	_add_walls(root)
	_add_road(root)
	_add_floor(root)
	var curve := _racing_line()
	_add_line(root, curve)
	_add_pictures(root, drawing, lo, hi)
	_add_things(root, lo, hi)
	_add_start(root)
	var rows := _rows()
	TrackKit.add_stars(root, curve, rows[0])
	TrackKit.add_pads(root, curve, rows[1], ROAD_Y, _bank_at_s)
	var life := PaperLife.new()
	life.name = "PaperLife"
	life.middle = center
	life.reach = maxf(size.x, size.z) * 0.5
	root.add_child(life)
	return root

## The road in the colour he painted with.
func _paint(color: Color) -> void:
	var style: Dictionary = STYLES["buntstift"].duplicate()
	style["kerb_a"] = color
	style["barrier"] = color
	_styles = [style]

# --- Beside the road -------------------------------------------------------------------------

## Is there room for something of radius r: off the road and its ramps, apart from its neighbours?
func _free(at: Vector3, r: float, gap := 0.7) -> bool:
	for i in range(0, _count, 2):
		var ramp := 0.0 if _deck[i] else maxf(_h[i], 0.0) * SKIRT_SLOPE
		if Vector2(at.x - _pos[i].x, at.z - _pos[i].z).length() < EDGE + ramp + r + gap:
			return false
	for t in _taken:
		if Vector2(at.x - t.x, at.z - t.y).length() < t.z + r:
			return false
	return true

## A painted picture stands where it was painted; from the road it moves to the side.
func _beside(at: Vector3, r: float) -> Vector3:
	if _free(at, r):
		return at
	for ring in range(1, 9):
		for k in 12:
			var to := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * (k + 0.5 * (ring % 2)) / 12.0) * ring * 1.8
			if _free(to, r):
				return to
	return Vector3.INF

func _add_pictures(root: Node3D, drawing: Drawing, lo: Vector3, hi: Vector3) -> void:
	var cards: Array = []
	for k in drawing.pictures.size():
		var picture := drawing.pictures[k]
		var kind: String = picture["kind"]
		var spot := line.to_track(picture["at"])
		var at := _beside(Vector3(spot.x, GROUND, spot.y), Drawing.HALF[kind])
		if at == Vector3.INF:
			continue
		bent[k] = at
		_put(cards, kind, at, picture["turn"], 1.15)
	# More of them where there is room: mostly trees and flowers, close to the road and farther out.
	var usual: Array[String] = ["baum", "baum", "tanne", "tanne", "blume", "blume", "blume", "pilz", "baum", "haus", "katze", "schnecke", "eis", "auto", "dino", "herz", "rakete"]
	for attempt in 900:
		if cards.size() >= CARDS:
			break
		var kind := usual[_rng.randi() % usual.size()]
		var at := Vector3.ZERO
		if attempt % 3 != 0:
			var i := _rng.randi() % _count
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			at = _pos[i] + _right[i] * side * (EDGE + Drawing.HALF[kind] + _rng.randf_range(0.9, 9.0))
		else:
			at = Vector3(_rng.randf_range(lo.x - 38.0, hi.x + 38.0), 0, _rng.randf_range(lo.z - 38.0, hi.z + 38.0))
		at.y = GROUND
		if _free(at, Drawing.HALF[kind] + 0.4):
			_put(cards, kind, at, _rng.randf() * TAU, _rng.randf_range(0.8, 1.15))
	PaperWorld.add_cards(root, cards)

func _put(cards: Array, kind: String, at: Vector3, turn: float, size: float) -> void:
	_taken.append(Vector3(at.x, at.z, Drawing.HALF[kind] * size))
	cards.append(PaperWorld.card_at(kind, at, turn, size))

func _add_things(root: Node3D, lo: Vector3, hi: Vector3) -> void:
	var kinds: Array[String] = ["mug", "pencil", "crayon", "rubber", "sharpener", "ruler", "glue", "boat", "crayon", "clip", "pencil", "mug", "boat", "crayon", "clip"]
	for kind in kinds:
		var room: float = PaperWorld.ROOM[kind]
		for attempt in 40:
			var at := Vector3(_rng.randf_range(lo.x - 34.0, hi.x + 34.0), GROUND, _rng.randf_range(lo.z - 34.0, hi.z + 34.0))
			if not _free(at, room, 1.4):
				continue
			var node := PaperWorld.thing(kind, _rng)
			node.position = at
			node.rotation.y = _rng.randf() * TAU
			node.name = "%s%d" % [node.name, _taken.size()]
			root.add_child(node)
			_taken.append(Vector3(at.x, at.z, room))
			break

## Two pencils stand beside the start line and carry the sign.
func _add_start(root: Node3D) -> void:
	var gate := Node3D.new()
	gate.name = "StartGate"
	var forward := _pos[1] - _pos[_count - 1]
	gate.transform = Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), _pos[0] + Vector3(0, GROUND, 0))
	var parts := ToyParts.new(0.4, 0.4)
	for side: float in [-1.0, 1.0]:
		PaperWorld._pencil(parts, Transform3D(Basis.IDENTITY, Vector3(side * 5.0, 0, 0)), PaperWorld.WAX[2 if side < 0.0 else 1], 9.4, 0.62)
	parts.box(Vector3(0, 6.1, 0), Vector3(9.2, 2.0, 0.24), Surf.of(PaperWorld.PAPER_COLOR, Surf.PAPER))
	for k in 12:
		var tone := RoadBuilder.C_BLACK if k % 2 == 0 else RoadBuilder.C_KERB_RED
		parts.box(Vector3(-4.23 + k * 0.77, 7.0, 0), Vector3(0.77, 0.3, 0.3), Surf.of(tone, Surf.PAPER))
		parts.box(Vector3(-4.23 + k * 0.77, 5.2, 0), Vector3(0.77, 0.3, 0.3), Surf.of(tone, Surf.PAPER))
	gate.add_child(parts.build())
	for side: float in [-1.0, 1.0]:
		var word := Label3D.new()
		word.text = "START" if side > 0.0 else "ZIEL"
		word.font_size = 190
		word.pixel_size = 0.0088
		word.modulate = Color("2f7fe8")
		word.outline_modulate = Color("17307a")
		word.outline_size = 26
		word.shaded = false
		word.double_sided = false
		word.position = Vector3(0, 6.08, side * 0.14)
		word.rotation.y = 0.0 if side > 0.0 else PI
		gate.add_child(word)
	root.add_child(gate)

## Boost stars and turbo arrows, spread over the lap and away from the jump: [stars, pads].
func _rows() -> Array:
	var stars: Array = []
	var pads: Array = []
	var spots := maxi(int(_length / 46.0), 6)
	for k in spots:
		var s := 26.0 + (_length - 52.0) * k / (spots - 1.0)
		if line.jump_s > 0.0 and s > line.jump_s - 22.0 and s < line.jump_s + 26.0:
			continue
		if k % 2 == 0:
			stars.append([s, [-1.5, 1.5] if k % 4 == 0 else [0.0]])
		elif _bend_after(s) < 0.045:
			# Turbo arrows only where the road runs straight on: never into a corner.
			pads.append([s, [[-1.4], [0.0], [1.4]][k % 3]])
	if pads.is_empty():
		# All corners: the straightest bit there is gets one, in the middle.
		var best := -1.0
		for s in range(20, int(_length) - 26, 2):
			if line.jump_s > 0.0 and s > line.jump_s - 22.0 and s < line.jump_s + 26.0:
				continue
			if stars.any(func(row: Array) -> bool: return absf(row[0] - s) < 7.0):
				continue
			if best < 0.0 or _bend_after(s) < _bend_after(best):
				best = s
		if best > 0.0:
			pads.append([best, [0.0]])
	return [stars, pads]

## The tightest bend (1/m) in the 18 m after `s`.
func _bend_after(s: float) -> float:
	var bend := 0.0
	for ahead in 24:
		bend = maxf(bend, absf(_curv[(int(s / STEP) + ahead) % _count]))
	return bend
