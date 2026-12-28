class_name Racer extends RefCounted
## One participant of a race: a kart plus whoever drives it (device or AI),
## the assist layer in between, and the race bookkeeping.

var kart: Kart
var source: InputSource
var assist := Assist.new()
var progress: TrackProgress

var is_human := false
var player_index := -1          ## 0 or 1 for humans, -1 for AI
var ai_number := 0              ## 0, 1, 2 for AI karts
var control_mode := Game.ControlMode.FULL
var color := Color.WHITE
var display_name := ""
var driver: DriverDef
var kart_def: KartDef
## Body colour of a paintable kart (KartDef.paint_key): the player's colour, or the AI's own.
var paint := Color(0, 0, 0, 0)

var place := 1
var finished := false
var finish_time := 0.0
var lap_times: Array[float] = []
## Who this racer is across the races of a cup: the player, or the computer driver's number.
func cup_key() -> String:
	return "p%d" % player_index if is_human else "ai%d" % ai_number

## Times this racer drove through a side lane (the checks report it).
var side_lanes := 0
var _in_side_lane := false
var _lap_started_at := 0.0
var _last_s := 0.0
var _loop_wait := 0.0  ## after a looping: no new ride until this runs out (the top is behind the entry)

## Reads the driver, applies the assists, hands the result to the kart.
func tick(track: Track, racing: bool, delta: float) -> void:
	# On a looping's rail the kart's place stays where it clicked on: the loop's far side is
	# behind the entry, and that must not make it look like it fell back (places, catch-up).
	if not kart.riding():
		progress.update(kart.ground_position(), kart.forward())
	elif kart.ride is TubeRide:
		# Down a tube slide the place moves on along the road beside it.
		progress.index = track.index_at((kart.ride as TubeRide).line_s())
		progress.lateral = 0.0
	# Over a jump ramp's lip: the kart takes off.
	var s := progress.s()
	if racing:
		for lip in track.jump_lips:
			var ahead := fposmod(s - lip + 0.3, track.length)
			var before := fposmod(_last_s - lip + 0.3, track.length)
			if ahead < 3.0 and before > track.length - 3.0:
				kart.ramp_launch()
		# At a looping's entry: the kart clicks onto the rail and rides it (LoopRide).
		_loop_wait = maxf(_loop_wait - delta, 0.0)
		for loop in track.loops:
			var at: float = loop["at"] - float(loop.get("lead", 0.0))
			var ahead := fposmod(s - at + 0.5, track.length)
			var before := fposmod(_last_s - at + 0.5, track.length)
			if ahead < 4.0 and before > track.length - 4.0 and not kart.riding() and _loop_wait <= 0.0:
				var ride := LoopRide.from_track(track, loop, clampf(progress.lateral, -track.half_width, track.half_width))
				_loop_wait = ride.seconds + 1.5
				kart.start_ride(ride)
				if kart.riding() and not kart.ride_ended.is_connected(_on_ride_ended):
					kart.ride_ended.connect(_on_ride_ended, CONNECT_ONE_SHOT)
		# At a tube slide's mouth: whoever drives on its side slides down inside.
		for tube in track.tubes:
			var ahead := fposmod(s - float(tube["from"]), track.length)
			var before := fposmod(_last_s - float(tube["from"]), track.length)
			if ahead < 5.0 and before > track.length - 5.0 and not kart.riding() and TubeRide.takes(tube, progress.lateral):
				kart.start_ride(TubeRide.from_tube(tube, progress.lateral))
				if kart.riding() and not kart.ride_ended.is_connected(_on_ride_ended):
					kart.ride_ended.connect(_on_ride_ended, CONNECT_ONE_SHOT)
		if kart.in_ramp_air():
			# Fly along the road, drifting back toward it when near a wall.
			var safe := track.half_width - 1.8
			var s_ahead := s + kart.speed() * 0.25
			var back := clampf(clampf(progress.lateral, -safe, safe) - progress.lateral, -1.0, 1.0) * 0.3
			kart.ramp_guide((track.tangent_at(s_ahead) + track.right_at(s_ahead) * back).normalized(), delta)
	_last_s = s
	var raw := source.read(control_mode)
	var final := assist.apply(raw, self, track, racing, delta)
	kart.intent.copy_from(final)

## Off the looping: the place follows the kart again at once (not a frame later).
func _on_ride_ended() -> void:
	progress.update(kart.ground_position(), kart.forward())

## How many laps (or parts of the way) the HUD counts.
func display_laps() -> int:
	return stages if stages > 0 else laps

## Laps of this race, set by the race (kept here so test tools can load this script
## before the Game autoload exists).
var laps := 3
## On a track from A to B the HUD counts parts of the way instead of laps (0: laps).
var stages := 0

## Lap shown to the player: 1 on the first lap.
func display_lap() -> int:
	if stages > 0:
		var share := progress.distance() / progress.track.finish_s
		return stages if progress.laps_done() >= laps else clampi(int(share * stages) + 1, 1, stages)
	return clampi(progress.lap + 1, 1, laps)

func note_lap(race_time: float) -> void:
	lap_times.append(race_time - _lap_started_at)
	_lap_started_at = race_time
