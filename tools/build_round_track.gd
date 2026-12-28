extends SceneTree
## Builds a track with round, flowing curves. Unlike the tile track, nothing here is a grid:
## the road is drawn along one smooth line through a track's points, and the same line is
## the racing line. Road, kerbs, barriers, walls, trees and the menu outline all come from it.
##
##   godot --headless --path . --script res://tools/build_round_track.gd
##
##   godot --headless --path . --script res://tools/build_round_track.gd -- --track=riesenrunde
##
## Writes scenes/tracks/<id>.tscn (+ _road.res) and data/tracks/<id>.tres for each track in TRACKS.
## To change a track: move, add or remove points, run again, run the checks.

## Each track: points of the road's centre in metres (x to the east, y to the south), in
## driving order. The first point is the start/finish line; the line runs smoothly through all.
## Stars and turbo arrows: [metres after the start line, [sideways offsets in metres]].
## Hills: [metres where the hill starts, where it ends, height in metres] (smooth, at most ~8 %);
## with a fourth number [start, end, height, ramp] the hill has a flat top and climbs over `ramp`
## metres at each end (a bench, a bridge).
## Bridges: the road may cross itself where one part is at least BRIDGE_CLEARANCE higher than the
## other. The raised part becomes a wooden deck on legs (no embankment), the walls under it stay
## low, and the legs keep off the road below. Zones with "deck": true are decks wherever raised.
## Tube slide ("tube", tools/track_play.gd): karts on its side of the road at "from" are swallowed
## and come out at "to" (Track.tubes, TubeRide).
## Jump: metres after the start line where the ramp's lip is (a striped ramp, then a long
## downhill landing that catches every kart at every speed). Corners bank by themselves.
const TRACKS := [
	{
		"id": "kurvenkurs", "name": "Kurvenkurs", "sort": 10, "laps": 5, "look": Atmosphere.Look.SUNNY_DAY,
		"points": [
			Vector2(0, 0), Vector2(26, 0), Vector2(44, -5), Vector2(55, -19), Vector2(53, -36),
			Vector2(40, -47), Vector2(24, -46), Vector2(12, -37), Vector2(0, -33), Vector2(-12, -40),
			Vector2(-22, -52), Vector2(-38, -54), Vector2(-50, -44), Vector2(-53, -28), Vector2(-45, -14),
			Vector2(-32, -6), Vector2(-18, -1),
		],
		"stars": [[58.0, [-1.8, 0.0, 1.8]], [124.0, [-1.4]], [186.0, [-1.8, 0.0, 1.8]], [240.0, [1.6]]],
		"pads": [[12.0, [-1.4, 1.4]], [106.0, [0.0]], [200.0, [1.2]], [220.0, [-9.5]]],
		"hills": [[112.0, 182.0, 2.2]],
		"jump": 24.0,
		"grass": true, "zones": [[0.0, "feldweg"]],
		"bare": [[Vector2(-20, -21), Vector2(7.5, 9.5)], [Vector2(-60, 5), Vector2(13, 10)], [Vector2(60, 17), Vector2(16, 11)], [Vector2(28, -61.5), 6.0]],
		"farm": {"barn": [Vector2(-20, -21), 0.0], "silo": Vector2(-31.5, -25), "mill": [Vector2(-3, -19), 0.25],
			"corn": [Vector2(-60, 5), Vector2(13, 10)], "scarecrow": Vector2(-43, 3.5), "field": [Vector2(60, 17), Vector2(16, 11)],
			"mud": [Vector2(28, -61.5), 6.0], "coop": [Vector2(-10.5, -8.5), 0.7], "wagon": [Vector2(43, 11), 0.5],
			"fences": [[Vector2(24, 9.0), Vector2(-16, -70), false], [9.0, Vector2(28, -61.5), true], [Vector2(11, 8), Vector2(68, -57), true]],
			"bales": [[Vector2(-3, -44), 0.4, 0], [Vector2(-7.5, -46.5), 1.2, 1], [Vector2(4, -41.5), -0.3, 2], [Vector2(63, -36), 0.9, 0], [Vector2(65, -31), 0.3, 1],
				[Vector2(33, -9), 0.2, 2], [Vector2(-60.5, -21), 1.4, 0], [Vector2(-61, -40), 0.5, 2], [Vector2(-50, -58), 1.0, 1], [Vector2(-34, 3), 0.9, 1], [Vector2(-10, -12.5), 0.3, 0]],
			"sunflowers": [[Vector2(-28.5, -10), Vector2(-28.5, -17), 4], [Vector2(-59, -17), Vector2(-61, -34), 7], [Vector2(37, 5), Vector2(41, 3), 2], [Vector2(-46, -60.5), Vector2(-54, -54), 4]],
			"animals": [["cow", Vector2(-30, -65), 0.5, 1.0], ["cow", Vector2(-19, -64), -0.4, 1.0], ["cow", Vector2(-7, -66), 0.9, 1.05], ["cow", Vector2(-24, -73), 1.8, 1.0],
				["sheep", Vector2(10, -45), 0.3, 1.0], ["sheep", Vector2(17, -51), -0.6, 1.05], ["sheep", Vector2(4.5, -47.5), 0.9, 0.95], ["sheep", Vector2(10, -54), 2.2, 1.0], ["sheep", Vector2(6.8, -50.5), -1.2, 0.7],
				["pig", Vector2(26, -59), 0.4, 1.0], ["pig", Vector2(30.5, -60.5), -0.3, 1.1], ["pig", Vector2(28, -64.5), 1.6, 1.0], ["pig", Vector2(22, -62.5), 0.9, 0.7],
				["horse", Vector2(63, -54), -0.7, 1.0], ["horse", Vector2(71, -55), -1.0, 1.05], ["horse", Vector2(-20, -11.4), 0.0, 0.95],
				["hen", Vector2(-7.5, -8), 0.6, 1.0], ["hen", Vector2(-12.5, -8.8), -0.5, 0.95], ["hen", Vector2(-15, -7.5), 0.2, 1.0], ["hen", Vector2(-9, -11), 2.0, 0.6], ["hen", Vector2(-8, -12), 1.2, 0.6]]}, "water": [[Vector2(13, -16), 7.0]],  # tools/track_nature.gd
		"moment": {"kind": "train", "at": 68.0, "left": 18.0, "right": 20.0, "clearance": 5.0},
		# A side lane on the inside of the west bend after the hill, round brick towers.
		"fork": {"from": 194.0, "to": 248.0, "side": -1.0, "offset": 9.5, "lane": 2.6, "ease": 17.0},
	},
	{
		# The long one: a big loop with an S, a wide hairpin and a long home straight.
		"id": "riesenrunde", "name": "Riesenrunde", "sort": 30, "laps": 5, "look": Atmosphere.Look.SUNNY_DAY,
		"points": [
			Vector2(0, 0), Vector2(30, 0), Vector2(60, 0), Vector2(85, -4), Vector2(100, -18),
			Vector2(102, -38), Vector2(92, -52), Vector2(75, -56), Vector2(60, -50), Vector2(45, -58),
			Vector2(30, -70), Vector2(22, -88), Vector2(30, -104), Vector2(48, -112), Vector2(66, -110),
			Vector2(80, -120), Vector2(84, -138), Vector2(72, -152), Vector2(52, -156), Vector2(30, -150),
			Vector2(10, -140), Vector2(-8, -128), Vector2(-24, -120), Vector2(-42, -124), Vector2(-58, -134),
			Vector2(-74, -130), Vector2(-84, -114), Vector2(-82, -94), Vector2(-70, -80), Vector2(-54, -74),
			Vector2(-44, -60), Vector2(-48, -42), Vector2(-60, -28), Vector2(-58, -12), Vector2(-44, -2),
			Vector2(-24, 1),
		],
		"stars": [[40.0, [-1.8, 0.0, 1.8]], [140.0, [-1.4]], [205.0, [-1.8, 0.0, 1.8]], [300.0, [1.6]],
			[395.0, [-1.4]], [480.0, [-1.8, 0.0, 1.8]]],
		"pads": [[16.0, [-1.4, 1.4]], [112.0, [-10.0]], [120.0, [1.2]], [235.0, [0.0]], [325.0, [0.0]], [420.0, [-1.2]],
			[505.0, [-1.4, 1.4]]],
		"hills": [[150.0, 230.0, 2.6], [330.0, 400.0, 1.8]],
		"jump": 46.0,
		"grass": true, "water": [[Vector2(-3, -93), 13.0]],  # tools/track_nature.gd
		"moment": {"kind": "tunnel", "from": 404.0, "to": 440.0},
		# A fairground on the big meadows, beside and over the road (tools/track_fair.gd).
		"bare": [[Vector2(62, -27), 12.0], [Vector2(34, -23), 9.6], [Vector2(57, -133), 7.6], [Vector2(-45, -100), 15.0],
			[Vector2(73, -84), 7.0], [Vector2(108, -137), 11.6], [Vector2(37, -174), 7.4], [Vector2(127, -27), Vector2(8.5, 11.5)], [Vector2(-82, -26), 8.6], [Vector2(-21, -138), 4.0]],
		"fair": {
			"wheel": [Vector2(62, -27), -1.17], "carousel": Vector2(34, -23), "chairs": Vector2(57, -133), "tent": [Vector2(-45, -100), 0.2],
			"coaster": [Vector3(-18, 1.6, -20), Vector3(-6, 1.6, -18.5), Vector3(6, 3.0, -20), Vector3(13, 8.5, -28), Vector3(11, 13.5, -42), Vector3(4, 10.5, -55), Vector3(3, 5.0, -68),
				Vector3(12, 7.8, -78), Vector3(26, 9.6, -81), Vector3(41, 7.0, -85), Vector3(53, 4.5, -78), Vector3(51, 7.6, -67), Vector3(38, 9.6, -61), Vector3(24, 6.5, -53), Vector3(8, 4.2, -49),
				Vector3(-8, 6.4, -48), Vector3(-24, 8.4, -52), Vector3(-34, 6.0, -44), Vector3(-35, 3.0, -32), Vector3(-29, 1.7, -23)],
			"booths": [[66.0, 1.0, 5.0, "popcorn"], [176.0, 1.0, 4.6, "balls"], [250.0, -1.0, 4.6, "ice_cream"], [356.0, 1.0, 4.6, "popcorn"], [474.0, 1.0, 4.8, "ice_cream"], [508.0, -1.0, 4.8, "balls"]],
			"garlands": [66.0, 78.0, 160.0, 172.0, 262.0, 274.0, 372.0, 384.0, 470.0, 482.0, 494.0],
			"props": [["ice_cream", Vector2(112, -10), 1.0, 2.6], ["popcorn", Vector2(-70, -46), 1.0, 1.2]],
			# More rides on the outside of the bends (tools/track_rides.gd).
			"rides": {"tower": Vector2(73, -84), "octopus": Vector2(108, -137), "helter": Vector2(37, -174), "scooter": [Vector2(127, -27), PI * 0.5],
				"ship": [Vector2(-82, -26), 0.0], "lukas": [Vector2(-21, -138), 0.25], "tents": 27.0},
			"balloons": [Vector4(20, 34, -120, 1.3), Vector4(120, 26, -70, 1.2), Vector4(-90, 30, -60, 1.35), Vector4(-20, 40, 50, 1.4), Vector4(95, 38, 30, 1.2)],
		},
		# A side lane on the inside of the long left bend after the jump, round brick towers.
		"fork": {"from": 82.0, "to": 150.0, "side": -1.0, "offset": 10.0, "lane": 2.6, "ease": 22.0},
	},
	{
		# Over the furniture: up a giant ruler lying on stacks of books, along the sofa, off its
		# armrest into a heap of cushions, over the play rug, up a wooden bridge onto the coffee
		# table, off its end, back through the cave under it and under the bridge, round the
		# jack-in-the-box. (tools/track_room.gd)
		"id": "wohnzimmer", "name": "Wohnzimmer", "sort": 15, "laps": 3, "look": Atmosphere.Look.COZY_ROOM,
		"print_points": true,
		"points": [
			Vector2(0.0, 0.0), Vector2(10.5, 0.0), Vector2(21.5, 0.0), Vector2(32.5, 0.1), Vector2(43.5, -0.1), Vector2(54.5, -0.7), Vector2(65.5, -1.0),
			Vector2(76.5, -1.1), Vector2(87.4, -1.8), Vector2(96.8, -6.7), Vector2(102.6, -15.6), Vector2(103.8, -26.4), Vector2(103.0, -37.4), Vector2(101.6, -48.3),
			Vector2(101.5, -59.2), Vector2(102.9, -70.1), Vector2(103.8, -81.1), Vector2(102.4, -91.8), Vector2(96.4, -100.7), Vector2(86.8, -105.3), Vector2(75.9, -105.4),
			Vector2(65.0, -103.7), Vector2(54.3, -101.3), Vector2(43.4, -100.3), Vector2(32.5, -101.5), Vector2(22.0, -104.8), Vector2(11.3, -106.7), Vector2(0.3, -106.8),
			Vector2(-10.6, -105.5), Vector2(-21.6, -104.4), Vector2(-32.6, -104.0), Vector2(-43.6, -104.0), Vector2(-54.6, -104.0), Vector2(-65.6, -103.9), Vector2(-75.9, -100.9),
			Vector2(-83.3, -93.2), Vector2(-85.9, -82.8), Vector2(-86.0, -71.8), Vector2(-85.0, -61.0), Vector2(-79.5, -51.8), Vector2(-70.1, -46.8), Vector2(-59.2, -46.0),
			Vector2(-48.7, -46.0), Vector2(-37.7, -46.0), Vector2(-26.7, -46.0), Vector2(-15.7, -46.0), Vector2(-4.7, -46.0), Vector2(6.3, -46.0), Vector2(17.3, -46.0),
			Vector2(28.3, -46.0), Vector2(39.3, -46.0), Vector2(50.3, -46.0), Vector2(61.4, -46.1), Vector2(72.3, -45.4), Vector2(81.3, -40.1), Vector2(84.4, -30.2),
			Vector2(80.2, -20.7), Vector2(70.7, -16.3), Vector2(59.8, -16.6), Vector2(49.2, -19.4), Vector2(40.1, -25.3), Vector2(32.2, -32.9), Vector2(24.7, -41.0),
			Vector2(17.2, -49.0), Vector2(9.8, -57.2), Vector2(3.2, -66.0), Vector2(-4.5, -73.3), Vector2(-14.9, -73.8), Vector2(-23.0, -67.3), Vector2(-25.5, -56.9),
			Vector2(-25.5, -46.0), Vector2(-27.2, -35.3), Vector2(-34.7, -28.1), Vector2(-45.3, -26.9), Vector2(-56.2, -27.0), Vector2(-65.7, -22.5), Vector2(-69.2, -12.9),
			Vector2(-64.8, -3.6), Vector2(-55.0, 0.1), Vector2(-44.0, 0.1), Vector2(-33.0, -0.0), Vector2(-22.0, -0.0), Vector2(-11.0, -0.0),
		],
		"stars": [[36.0, [-1.8, 0.0, 1.8]], [150.0, [-1.4, 1.4]], [246.0, [-1.8, 0.0, 1.8]], [408.0, [1.4]], [512.0, [-1.4, 1.4]],
			[640.0, [-1.8, 0.0, 1.8]], [746.0, [0.0]], [800.0, [-1.4]]],
		"pads": [[14.0, [-1.4, 1.4]], [104.0, [0.0]], [286.0, [0.0]], [434.0, [-1.2]], [662.0, [0.0]], [866.0, [0.0]]],
		# Up the ruler to the sofa and down behind its armrest; up the bridge to the table and down behind it.
		"hills": [[112.0, 362.0, 6.0, 72.0, 33.0], [444.0, 579.0, 5.4, 46.0, 32.0]],
		"jump": 329.0, "jump_height": 1.7, "jump_style": "plain", "more_jumps": [[547.0, 1.4]],
		"zones": [[0.0, "holz"], [112.0, "lineal"], [184.0, "decke"], [329.0, "luft"], [340.0, "kissen_gelb"], [348.0, "kissen_blau"],
			[355.5, "kissen_rot"], [363.0, "teppich"], [440.0, "holzbruecke"], [488.0, "laeufer"], [547.0, "luft"], [556.0, "kissen_blau"],
			[563.0, "kissen_gelb"], [570.0, "kissen_rot"], [577.5, "spielecke"], [716.0, "holz"]],
		"room": {"ruler": [112.0, 184.0], "lip": 329.0},
	},
	{
		# Outside in our garden: a figure 8. The road climbs onto the garden bench and crosses
		# the other half of the 8 on it; that half passes under the bench. Watering-can jump,
		# puddle, hose and molehill bumps, sprinkler, tulip tunnel, garden gnomes.
		# Two 24 m loops, straights crossing at the middle (s 16 below, s 186 on the bench).
		"id": "gartenrunde", "name": "Gartenrunde", "sort": 40, "laps": 5, "look": Atmosphere.Look.SUNNY_DAY,
		"points": [
			Vector2(-12.8, -9.6), Vector2(0, 0), Vector2(12.8, 9.6), Vector2(25.6, 19.2), Vector2(34.3, 23.3),
			Vector2(43.9, 23.7), Vector2(52.8, 20.3), Vector2(59.8, 13.6), Vector2(63.5, 4.8), Vector2(63.5, -4.8),
			Vector2(59.8, -13.6), Vector2(52.8, -20.3), Vector2(43.9, -23.7), Vector2(34.3, -23.3), Vector2(25.6, -19.2),
			Vector2(12.8, -9.6), Vector2(0, 0), Vector2(-12.8, 9.6), Vector2(-25.6, 19.2), Vector2(-34.3, 23.3),
			Vector2(-43.9, 23.7), Vector2(-52.8, 20.3), Vector2(-59.8, 13.6), Vector2(-63.5, 4.8), Vector2(-63.5, -4.8),
			Vector2(-59.8, -13.6), Vector2(-52.8, -20.3), Vector2(-43.9, -23.7), Vector2(-34.3, -23.3), Vector2(-25.6, -19.2),
		],
		"stars": [[72.0, [-1.8, 0.0, 1.8]], [128.0, [-1.4]], [186.0, [-1.8, 0.0, 1.8]], [262.0, [1.4]], [300.0, [-1.6]]],
		"pads": [[6.0, [-1.4, 1.4]], [96.0, [0.0]], [176.0, [0.0]], [280.0, [-1.2]]],
		# The bench: up at the end of the right loop, 3 m high over the crossing, down into the left loop.
		"hills": [[136.0, 238.0, 3.0, 36.0], [114.0, 126.0, 0.4], [101.5, 106.5, 0.25]],
		"jump": 40.0, "jump_height": 1.6,
		"zones": [[0.0, "rennbahn"], [24.0, "kanne"], [41.0, "rennbahn"], [134.0, "bank"], [240.0, "rennbahn"]],
		"grass": true,
		# Fruit trees round the lawn, none on the terrace, in the hedge or by the sprinkler.
		"trees": {"max": 70, "z": [-38.0, 36.0], "pines": false, "clear": [[Vector2(40, 0), 12.0], [Vector2(-40, 0), 14.5], [Vector2(0, 31), 11.0], [Vector2(0, -32), 11.0]]},
		"garden": {
			"can": 40.0, "hose": 104.0, "molehill": 120.0, "tulips": [244.0, 270.0], "puddle": [64.0, 0.6],
			"sprinkler": Vector2(40, 0), "bench": -1.0,
			"gnomes": [[290.0, 1.0, 2.5], [300.0, 1.0, 5.0], [312.0, -1.0, 3.0], [8.0, -1.0, 3.5], [88.0, 1.0, 3.0],
				[150.0, -1.0, 4.0]],
			"terrace": [-44.0, -90.0, 90.0], "hedge": [44.0, -90.0, 90.0],
			"house": -70.0, "fence": [91.0, -44.0, 50.0, 50.0], "patch": [Vector2(-42, 0), 12.0],
			"beds": [[Vector2(40, -9), Vector2(5.5, 3.0), ["tulip_red", "tulip_yellow", "daisy"]], [Vector2(40, 9), Vector2(5.5, 3.0), ["tulip_pink", "daisy", "tulip_yellow"]],
				[Vector2(78, 20), Vector2(4.5, 6.0), ["tulip_red", "daisy", "tulip_pink"]], [Vector2(-79, -20), Vector2(4.5, 6.0), ["tulip_yellow", "daisy", "tulip_red"]]],
			"things": [["toadstool", Vector2(74, -26), 0.0, 0.9], ["toadstool", Vector2(77, -24), 1.0, 0.5], ["toadstool", Vector2(-20, 34), 0.0, 0.7], ["hedgehog", Vector2(20, 33), 2.6, 0.9],
				["toadstool", Vector2(-76, 24), 0.0, 1.0], ["frog", Vector2(-20, -30), 0.6, 0.9], ["ladybird", Vector2(52, 4), -1.0, 0.8]],
			"swing": [Vector2(0, 31), PI], "picnic": [Vector2(0, -32), 0.0],
		},
	},
	{
		# The playground: up the climbing net to a 6 m tower, there a choice between the open yellow
		# slide (left) and the blue tube slide with a looping (right). Seesaw jump, under the swings,
		# round the big tree, over the wobbly bridge.
		"id": "spielplatz", "name": "Spielplatz-Runde", "sort": 45, "laps": 5, "look": Atmosphere.Look.SUNNY_DAY,
		"print_points": true,
		"points": [
			Vector2(0.0, 0.0), Vector2(11.0, -0.0), Vector2(22.0, 0.0), Vector2(33.0, 0.0), Vector2(44.0, 0.0), Vector2(55.0, -0.0), Vector2(65.9, -0.7),
			Vector2(76.3, -3.9), Vector2(84.8, -10.6), Vector2(90.4, -19.7), Vector2(92.6, -30.3), Vector2(90.9, -41.0), Vector2(85.6, -50.4), Vector2(77.4, -57.5),
			Vector2(67.5, -62.0), Vector2(57.1, -65.7), Vector2(46.6, -68.7), Vector2(35.8, -70.8), Vector2(24.9, -72.4), Vector2(14.0, -73.6), Vector2(3.0, -74.8),
			Vector2(-7.9, -76.0), Vector2(-18.8, -77.2), Vector2(-29.8, -78.4), Vector2(-40.7, -79.6), Vector2(-51.7, -80.5), Vector2(-62.2, -82.5), Vector2(-70.5, -89.1),
			Vector2(-74.5, -98.9), Vector2(-73.2, -109.3), Vector2(-66.8, -117.8), Vector2(-57.0, -122.0), Vector2(-46.1, -123.2), Vector2(-35.2, -123.8), Vector2(-23.7, -124.5),
			Vector2(-12.7, -124.9), Vector2(-1.7, -125.1), Vector2(9.3, -124.6), Vector2(20.2, -123.2), Vector2(30.7, -120.5), Vector2(38.5, -113.6), Vector2(40.8, -103.4),
			Vector2(38.6, -92.7), Vector2(35.2, -82.3), Vector2(31.5, -71.9), Vector2(29.5, -61.3), Vector2(32.2, -51.4), Vector2(40.9, -45.8), Vector2(51.4, -43.6),
			Vector2(59.4, -37.5), Vector2(60.7, -27.5), Vector2(54.5, -19.6), Vector2(44.2, -17.3), Vector2(33.3, -18.2), Vector2(22.6, -20.4), Vector2(11.9, -23.2),
			Vector2(1.3, -26.2), Vector2(-9.3, -28.9), Vector2(-20.2, -30.5), Vector2(-31.2, -31.0), Vector2(-42.0, -30.5), Vector2(-51.4, -25.9), Vector2(-55.7, -16.6),
			Vector2(-52.8, -6.8), Vector2(-44.3, -1.0), Vector2(-33.5, 0.1), Vector2(-22.5, 0.0), Vector2(-11.5, 0.0),
		],
		"stars": [[48.0, [-1.8, 0.0, 1.8]], [172.0, [-1.3, 1.3]], [330.0, [-1.8, 0.0, 1.8]], [462.0, [1.4]], [540.0, [-1.4]], [664.0, [-1.8, 0.0, 1.8]]],
		"pads": [[12.0, [-1.4, 1.4]], [229.0, [0.0]], [352.0, [0.0]], [572.0, [-1.2]], [694.0, [0.0]]],
		# Up the net (s 102) onto the tower, over the road that runs out under it, down the slide to
		# s 255; the wobbly bridge over the pond.
		"hills": [[102.0, 255.0, 6.0, 48.0], [576.0, 640.0, 2.0, 20.0]],
		"jump": 392.0, "jump_height": 1.7, "jump_style": "seesaw",
		"zones": [[0.0, "gummi"], [102.0, "kletternetz"], [208.0, "rutsche"], [257.0, "gummi_gruen"], [380.0, "wippe"],
			[392.0, "gummi_gruen"], [574.0, "kletternetz"], [597.0, "wackelbruecke"], [619.0, "kletternetz"], [641.0, "gummi"]],
		"gaps": [[202.0, 211.0, 1.0], [259.0, 273.0, 1.0]],
		"tube": {"from": 199.0, "to": 274.0, "side": 1.0, "grab": 0.9, "seconds": 5.6, "view": Vector3(-1.0, 3.4, 8.6)},
		"grass": true, "water": [[Vector2(1.4, -26.2), 8.0, true]],
		"bare": [[Vector2(-4, -51), Vector2(20, 8.6)], [Vector2(-40, -56), 7.4], [Vector2(62, -51), 7.4], [Vector2(76, -34), 6.8],
			[Vector2(48, -31), 2.2], [Vector2(6, -112), 4.0], [Vector2(-6, -112), 4.0], [Vector2(-18, -112), 4.0],
			[Vector2(107, -3), Vector2(8, 9)], [Vector2(-63, -55), Vector2(6, 10.5)], [Vector2(-22, -138.5), Vector2(16, 2.5)], [Vector2(-47, -103), 9.0],
			[Vector2(15, -112.5), 4.6], [Vector2(25.5, -108), 4.6], [Vector2(-30, -14.5), Vector2(8.5, 6.6)], [Vector2(-92, -87), 7.0], [Vector2(-75, -28), 8.6],
			[Vector2(50, 14.6), Vector2(15, 6.8)]],
		"trees": {"max": 230, "clear": [[Vector2(28, -88), 13.0], [Vector2(9, -95), 14.0], [Vector2(-8, -93), 13.0], [Vector2(-24, -88), 11.0]]},
		"play": {
			"net": [104.0, 148.0], "roofs": [[155.0, Color("e3241b"), Color("ffc400")], [203.0, Color("1f6fe0"), Color("ff7412")]],
			"slide": [209.0, 257.0], "swings": 498.0, "bridge": [597.0, 618.75],
			"tube_way": {"radius": 5.6, "down": [Vector3(27.2, 5.2, -83.2), Vector3(10.9, 2.7, -91.0)], "out": [Vector3(11.5, 2.6, -96.0), Vector3(-4.7, 1.5, -94.8), Vector3(-18.6, 0.7, -87.2)]},
			"sandbox": [Vector2(-4, -51), Vector2(20, 8.6)], "tree": Vector2(48, -31), "bench": [Vector2(2, -11), 0.0],
			"dome": Vector2(76, -34), "seesaw": [Vector2(62, -51), 0.5], "carousel": Vector2(-40, -56),
			"springers": [[Vector2(6, -112), 0.6], [Vector2(-6, -112), 0.2], [Vector2(-18, -112), -0.3]],
			"mats": [[Vector2(-40, -56), 7.2, Color("2f7fe8"), Color("ffc81e")], [Vector2(62, -51), 7.2, Color("2fb84a"), Color("ff7412")],
				[Vector2(76, -34), 6.6, Color("8e44d8"), Color("ff8fb0")], [Vector2(6, -112), 3.8, Color("ff7412"), Color("ffc81e")],
				[Vector2(-6, -112), 3.8, Color("2f7fe8"), Color("8fd3ff")], [Vector2(-18, -112), 3.8, Color("2fb84a"), Color("ffc81e")]],
			# The lawns round it (tools/track_park.gd); all of them are in "bare" too.
			"park": {
				"castle": [Vector2(108, -3), -PI * 0.5], "ship": [Vector2(-63, -55), 0.12], "marbles": [Vector2(-22, -138.5), 0.0],
				"splash": Vector2(-47, -103), "trampolines": [Vector2(15, -112.5), Vector2(25.5, -108)], "balls": Vector2(-29, -14.5),
				"rocket": [Vector2(-92, -87), 1.45], "kiosk": [Vector2(-75, -28), PI * 0.5], "football": [Vector2(50, 14.6), Vector2(13, 6.2)],
				"song": [336.0, 2.44], "kites": [[Vector2(79, 11), 15.0], [Vector2(-90, -52), 13.0]],
				"fence": 24.0, "fence_gaps": [[Vector2(108, -3), 11.0], [Vector2(-92, -87), 8.0], [Vector2(-79, -28), 9.0]],
			},
		},
	},
	{
		# The beach: along the waves, out on the pier round the lighthouse, up onto the sandcastle,
		# round its corner on the wall, off the end over the moat, round the big umbrella, back in
		# through the gate under the wall road, through the courtyard and out over the drawbridge.
		# (tools/track_beach.gd)
		"id": "sandburg_strand", "name": "Sandburg-Strand", "sort": 47, "laps": 5, "look": Atmosphere.Look.BEACH_DAY,
		"print_points": true,
		"points": [
			Vector2(0.0, 0.0), Vector2(11.0, -0.0), Vector2(22.0, 0.2), Vector2(32.9, 1.3), Vector2(43.5, 4.2), Vector2(53.0, 9.5), Vector2(61.6, 16.4),
			Vector2(69.7, 23.8), Vector2(78.1, 30.9), Vector2(86.6, 37.8), Vector2(95.7, 43.9), Vector2(106.0, 45.7), Vector2(115.6, 41.5), Vector2(121.3, 32.2),
			Vector2(120.7, 21.8), Vector2(115.0, 12.6), Vector2(107.7, 4.5), Vector2(101.3, -4.4), Vector2(97.7, -14.6), Vector2(95.7, -25.4), Vector2(93.2, -36.1),
			Vector2(89.7, -46.6), Vector2(86.9, -57.1), Vector2(86.1, -68.1), Vector2(85.9, -79.1), Vector2(83.9, -89.5), Vector2(76.0, -96.6), Vector2(65.4, -98.0),
			Vector2(54.4, -98.0), Vector2(43.4, -98.0), Vector2(32.4, -98.0), Vector2(21.4, -98.0), Vector2(10.4, -98.0), Vector2(-0.6, -98.0), Vector2(-11.5, -98.6),
			Vector2(-20.6, -103.5), Vector2(-24.2, -113.1), Vector2(-20.5, -122.5), Vector2(-11.4, -127.4), Vector2(0.0, -128.0), Vector2(11.0, -128.0), Vector2(22.0, -128.0),
			Vector2(33.0, -128.0), Vector2(43.7, -126.7), Vector2(51.6, -120.3), Vector2(53.9, -110.0), Vector2(54.0, -99.0), Vector2(53.8, -88.0), Vector2(50.5, -78.1),
			Vector2(41.8, -72.7), Vector2(31.0, -72.0), Vector2(19.9, -72.0), Vector2(8.4, -71.9), Vector2(-2.5, -71.3), Vector2(-13.3, -69.2), Vector2(-23.3, -64.9),
			Vector2(-31.5, -57.8), Vector2(-37.1, -48.5), Vector2(-40.2, -38.0), Vector2(-40.5, -27.2), Vector2(-37.6, -16.7), Vector2(-31.3, -8.0), Vector2(-22.1, -2.4),
			Vector2(-11.5, -0.3),
		],
		"stars": [[34.0, [-1.8, 0.0, 1.8]], [126.0, [-1.4, 1.4]], [262.0, [1.4]], [402.0, [-1.8, 0.0, 1.8]], [520.0, [-1.4]], [630.0, [-1.8, 0.0, 1.8]]],
		"pads": [[14.0, [-1.4, 1.4]], [92.0, [0.0]], [296.0, [0.0]], [470.0, [-1.2]], [572.0, [0.0]]],
		# The pier, a dune, the ramp up to the wall (its way down starts at the lip), dunes behind the
		# umbrella and in the west, and two drawbridges.
		"hills": [[50.0, 168.0, 1.2, 16.0], [168.0, 184.0, 0.8], [186.0, 362.0, 4.2, 44.0, 30.0],
			[422.0, 439.0, 0.75], [439.0, 456.0, 0.8], [481.5, 501.5, 0.8], [541.0, 561.0, 0.8],
			[584.0, 601.0, 0.75], [601.0, 618.0, 0.8], [618.0, 635.0, 0.75]],
		"jump": 332.0, "jump_height": 1.75, "jump_style": "wall", "leg_foot": -2.4,
		"zones": [[0.0, "strand"], [51.0, "steg"], [167.0, "duene"], [187.0, "steg"], [235.0, "mauer"], [332.0, "luft"], [341.0, "steg"],
			[362.0, "duene"], [482.0, "zugbruecke"], [498.0, "burghof"], [542.0, "zugbruecke"], [560.0, "duene"], [650.0, "strand"]],
		"beach": {
			"castle": Rect2(27.0, -103.4, 64.4, 49.4), "moat": 8.6, "island": Vector3(103.5, 27.0, 7.0),
			"wall": [233.0, 332.0], "keep": Vector2(69, -71), "small_keep": Vector2(38, -85),
			"umbrella": Vector2(-9, -113), "crab": [Vector2(66, 0), 0.75],
			# What fills the dunes and the water (tools/track_cove.gd).
			"cove": {
				"wreck": [Vector2(-8, -50), PI * 0.5], "chest": [Vector2(-25, -52), -2.4], "serpent": [Vector2(-2, -140), 0.0], "tiki": [Vector2(-45, -115), 1.45],
				"volley": [Vector2(-61, -34), PI * 0.5], "cafe": [Vector2(110, -46), -PI * 0.5], "kites": [Vector3(-66, -72, 15), Vector3(122, -80, 17), Vector3(60, -146, 16)],
				"fish": [78.0, 83.0, 88.0], "whale": [Vector2(152, 66), Vector2(140, 36)], "galleon": [Vector2(158, 92), -0.9],
				"ducks": [Vector2(22.7, -86), Vector2(22.7, -62), Vector2(34, -49.7), Vector2(95.8, -62), Vector2(95.8, -86), Vector2(64, -107.7)], "shark": [Vector2(42, -49.7), Vector2(86, -49.7)],
				"flat": [Vector3(-8, -50, 12), Vector3(-25, -52, 4), Vector3(2, -140, 6), Vector3(12, -140, 7), Vector3(22, -140, 7), Vector3(31, -140, 7), Vector3(-45, -115, 11), Vector3(-61, -34, 10.5), Vector3(-68.4, -34, 7), Vector3(110, -46, 9)],
			},
		},
	},
	{
		# Dinosaur country. A smoking volcano: the road winds 1 1/4 times up round it (12 m), along the
		# rim above the lava, and jumps off over its own road. Then down through a dinosaur's skeleton
		# (tail first, out between its teeth), past the nest with the giant eggs, through the river and
		# between the legs of a long-neck. Land, skeleton and nest: tools/track_dino.gd.
		"id": "dino_vulkan", "name": "Dino-Vulkan", "sort": 48, "laps": 4, "look": Atmosphere.Look.JUNGLE,
		"print_points": true,
		"points": [
			Vector2(-18.0, 0.0), Vector2(-7.0, -0.0), Vector2(4.0, -0.0), Vector2(15.0, -0.0), Vector2(26.0, 0.0), Vector2(37.0, 0.0), Vector2(48.0, -0.5),
			Vector2(58.9, -1.8), Vector2(70.1, -4.3), Vector2(80.4, -8.2), Vector2(89.7, -14.0), Vector2(97.0, -22.0), Vector2(102.0, -31.7), Vector2(104.8, -42.3),
			Vector2(106.2, -53.2), Vector2(104.9, -64.0), Vector2(100.4, -74.4), Vector2(93.1, -82.4), Vector2(83.7, -87.8), Vector2(73.0, -89.7), Vector2(62.3, -88.0),
			Vector2(52.9, -82.8), Vector2(45.9, -74.5), Vector2(42.4, -64.3), Vector2(43.1, -53.1), Vector2(48.0, -43.5), Vector2(56.2, -36.7), Vector2(66.6, -33.9),
			Vector2(77.1, -35.8), Vector2(85.6, -42.1), Vector2(90.3, -51.7), Vector2(91.8, -62.6), Vector2(92.6, -74.0), Vector2(92.9, -85.0), Vector2(91.4, -95.8),
			Vector2(86.3, -105.1), Vector2(77.4, -111.1), Vector2(66.8, -113.2), Vector2(55.8, -113.0), Vector2(44.9, -111.6), Vector2(33.6, -109.4), Vector2(22.9, -106.8),
			Vector2(12.2, -104.2), Vector2(1.4, -102.1), Vector2(-9.5, -100.4), Vector2(-20.4, -99.1), Vector2(-31.2, -97.1), Vector2(-41.4, -93.4), Vector2(-49.9, -86.0),
			Vector2(-54.6, -76.4), Vector2(-55.4, -65.6), Vector2(-51.5, -55.8), Vector2(-43.0, -49.6), Vector2(-32.3, -48.0), Vector2(-21.4, -49.0), Vector2(-10.6, -50.7),
			Vector2(0.9, -51.3), Vector2(11.1, -48.5), Vector2(17.4, -40.6), Vector2(15.8, -30.8), Vector2(7.5, -24.8), Vector2(-3.2, -23.3), Vector2(-14.1, -24.2),
			Vector2(-24.9, -26.4), Vector2(-36.1, -28.9), Vector2(-46.7, -28.1), Vector2(-55.0, -22.0), Vector2(-56.5, -12.2), Vector2(-50.5, -3.9), Vector2(-40.5, -0.4),
			Vector2(-29.5, 0.0),
		],
		"point_heights": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0.13, 0.42, 0.74, 1.1, 1.53, 2.02, 2.54, 3.12, 3.67,
			4.25, 4.88, 5.54, 6.21, 6.89, 7.57, 8.36, 9.19, 10, 10.73, 11.3, 11.64, 11.88, 12, 12, 12, 12, 11.79,
			11.29, 10.61, 9.8, 8.94, 8.08, 7.29, 6.46, 5.64, 4.83, 4.08, 3.41, 2.8, 2.21, 1.69, 1.21, 0.82, 0.44, 0.11,
			0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		"stars": [[46.0, [-1.8, 0.0, 1.8]], [150.0, [-1.4, 1.4]], [290.0, [1.4]], [400.0, [-1.8, 0.0, 1.8]], [540.0, [-1.4]], [650.0, [-1.8, 0.0, 1.8]], [735.0, [1.4]]],
		"pads": [[8.0, [-1.4, 1.4]], [98.0, [0.0]], [232.0, [0.0]], [335.0, [-1.2, 1.2]], [450.0, [0.0]], [572.0, [1.2]], [712.0, [0.0]]],
		# Two small bridges over the river.
		"hills": [[17.0, 39.0, 1.0], [656.0, 678.0, 1.0]],
		"jump": 352.0, "jump_height": 1.5, "jump_style": "plain",
		"zones": [[0.0, "dschungel"], [18.0, "zugbruecke"], [38.0, "dschungel"], [104.0, "vulkan"], [352.0, "luft_vulkan"], [369.5, "vulkan"],
			[386.0, "knochen"], [518.0, "dschungel"], [588.0, "furt"], [612.0, "dschungel"], [657.0, "zugbruecke"], [677.0, "dschungel"]],
		"dino": {
			"volcano": Vector2(69.5, -61.0), "lava": 7.2, "climb": [95.0, 384.0], "bones": [386.0, 518.0], "ford": [588.0, 612.0],
			"river": [Vector2(26, -185), Vector2(22, -150), Vector2(15, -120), Vector2(13, -98), Vector2(8, -78), Vector2(-6, -65), Vector2(-13, -51), Vector2(-12, -37),
				Vector2(-4, -23), Vector2(4, -11), Vector2(10, 0), Vector2(12, 14), Vector2(8, 32), Vector2(9, 52)],
			"lake": Vector3(9, 48, 15), "stream": [Vector2(67.5, -28.5), Vector2(66.5, -23.0), Vector2(62.5, -18.0), Vector2(60.5, -12.5)],
			"nest": Vector2(-37.5, -73.0),
		},
	},
	{
		# Down the mountain, a race from A to B: start on the snowy summit, ski jump, ice cave, a spiral
		# round a needle of rock over its own stone viaduct, forest, plank bridge over the waterfall,
		# meadow with cows and a side lane, village, jump into the lake. The line goes on to a cable car
		# that carries everybody back up ("lift"). Mountain and everything on it: tools/track_alpine.gd.
		"id": "bergab", "name": "Bergab-Abenteuer", "sort": 47, "laps": 1, "look": Atmosphere.Look.ALPINE,
		"points": [
			Vector2(-66.0, -168.0), Vector2(-55.0, -168.0), Vector2(-44.0, -168.0), Vector2(-33.0, -168.0), Vector2(-22.0, -167.9), Vector2(-11.0, -168.1), Vector2(-0.0, -168.5),
			Vector2(11.0, -169.0), Vector2(22.0, -169.5), Vector2(33.0, -169.9), Vector2(43.9, -169.4), Vector2(54.8, -167.8), Vector2(65.7, -166.6), Vector2(76.7, -165.8),
			Vector2(87.0, -162.7), Vector2(94.7, -155.4), Vector2(98.3, -145.4), Vector2(96.9, -134.8), Vector2(90.8, -126.1), Vector2(81.4, -121.0), Vector2(70.8, -118.2),
			Vector2(59.9, -117.4), Vector2(49.1, -119.3), Vector2(38.6, -122.4), Vector2(28.1, -125.7), Vector2(17.4, -127.8), Vector2(6.4, -127.7), Vector2(-4.5, -126.2),
			Vector2(-15.1, -123.5), Vector2(-25.6, -120.3), Vector2(-36.3, -117.7), Vector2(-47.1, -115.7), Vector2(-58.1, -114.6), Vector2(-69.0, -114.1), Vector2(-80.0, -113.1),
			Vector2(-90.8, -113.2), Vector2(-101.1, -110.5), Vector2(-108.8, -103.2), Vector2(-112.3, -93.2), Vector2(-110.8, -82.6), Vector2(-104.8, -73.8), Vector2(-95.3, -69.3),
			Vector2(-84.4, -68.6), Vector2(-73.5, -69.3), Vector2(-62.7, -71.5), Vector2(-52.2, -74.6), Vector2(-41.3, -78.2), Vector2(-30.7, -81.2), Vector2(-19.9, -83.1),
			Vector2(-8.9, -83.9), Vector2(2.0, -83.4), Vector2(12.9, -81.6), Vector2(23.3, -78.2), Vector2(33.5, -74.2), Vector2(43.8, -70.2), Vector2(54.2, -66.7),
			Vector2(64.9, -64.4), Vector2(75.8, -63.1), Vector2(86.8, -62.3), Vector2(97.8, -62.0), Vector2(108.6, -60.8), Vector2(118.1, -55.9), Vector2(124.5, -47.4),
			Vector2(126.3, -36.8), Vector2(124.4, -26.1), Vector2(121.2, -15.6), Vector2(118.1, -5.0), Vector2(115.4, 5.6), Vector2(112.4, 16.2), Vector2(108.2, 26.2),
			Vector2(100.7, 33.8), Vector2(90.6, 37.3), Vector2(80.0, 36.1), Vector2(71.1, 30.3), Vector2(65.6, 21.1), Vector2(64.8, 10.5), Vector2(68.8, 0.6),
			Vector2(76.7, -6.6), Vector2(87.0, -9.4), Vector2(97.5, -7.5), Vector2(106.0, -1.0), Vector2(110.8, 8.5), Vector2(110.9, 19.2), Vector2(106.2, 28.8),
			Vector2(97.8, 35.3), Vector2(87.4, 37.5), Vector2(77.0, 35.0), Vector2(69.0, 28.0), Vector2(63.5, 18.6), Vector2(58.4, 8.8), Vector2(52.7, -0.5),
			Vector2(45.1, -8.3), Vector2(35.4, -14.3), Vector2(25.5, -19.1), Vector2(15.0, -21.7), Vector2(4.1, -21.3), Vector2(-6.7, -19.2), Vector2(-17.2, -15.9),
			Vector2(-27.7, -12.7), Vector2(-38.5, -11.9), Vector2(-49.4, -13.2), Vector2(-59.9, -16.4), Vector2(-69.8, -21.1), Vector2(-80.0, -25.1), Vector2(-90.7, -27.3),
			Vector2(-101.4, -27.1), Vector2(-112.2, -27.1), Vector2(-122.2, -23.4), Vector2(-129.4, -15.5), Vector2(-132.4, -5.3), Vector2(-130.6, 5.2), Vector2(-124.3, 13.8),
			Vector2(-114.9, 19.0), Vector2(-104.2, 21.6), Vector2(-93.4, 23.8), Vector2(-82.8, 26.6), Vector2(-72.2, 29.4), Vector2(-61.3, 31.2), Vector2(-50.4, 31.9),
			Vector2(-39.5, 31.1), Vector2(-28.6, 29.2), Vector2(-17.8, 27.6), Vector2(-6.8, 26.8), Vector2(4.1, 27.9), Vector2(14.6, 31.0), Vector2(24.6, 35.5),
			Vector2(34.1, 41.0), Vector2(43.4, 46.9), Vector2(52.7, 52.7), Vector2(62.4, 58.0), Vector2(72.5, 62.2), Vector2(83.1, 65.0), Vector2(94.0, 65.9),
			Vector2(105.0, 66.2), Vector2(115.6, 68.3), Vector2(124.2, 74.6), Vector2(128.9, 84.1), Vector2(128.7, 94.7), Vector2(123.3, 104.4), Vector2(114.3, 110.2),
			Vector2(103.6, 111.7), Vector2(92.7, 111.0), Vector2(81.9, 108.9), Vector2(71.4, 105.8), Vector2(61.1, 102.0), Vector2(50.9, 97.8), Vector2(40.6, 93.9),
			Vector2(30.2, 90.5), Vector2(19.5, 88.0), Vector2(8.6, 86.5), Vector2(-2.4, 86.1), Vector2(-13.3, 86.9), Vector2(-24.2, 88.7), Vector2(-35.1, 90.2),
			Vector2(-46.0, 90.8), Vector2(-57.0, 91.0), Vector2(-68.0, 90.9), Vector2(-78.7, 92.3), Vector2(-87.4, 98.4), Vector2(-91.7, 108.0), Vector2(-90.4, 118.5),
			Vector2(-84.1, 126.9), Vector2(-74.3, 130.9), Vector2(-63.4, 131.8), Vector2(-52.4, 132.2), Vector2(-41.4, 132.7), Vector2(-30.4, 133.2), Vector2(-19.4, 133.7),
			Vector2(-8.4, 134.0), Vector2(2.6, 134.0), Vector2(13.6, 134.0), Vector2(24.6, 134.0), Vector2(35.6, 134.0), Vector2(46.6, 134.0), Vector2(57.6, 134.0),
			Vector2(68.6, 134.0), Vector2(79.6, 134.0), Vector2(90.6, 134.0), Vector2(101.6, 133.6), Vector2(112.6, 133.1), Vector2(123.6, 133.0), Vector2(134.6, 132.9),
			Vector2(145.4, 132.0), Vector2(154.9, 127.3), Vector2(161.2, 118.2), Vector2(163.2, 107.5), Vector2(163.4, 96.5), Vector2(162.8, 85.5), Vector2(161.4, 74.6),
			Vector2(159.4, 63.8), Vector2(156.3, 53.3), Vector2(150.8, 43.9), Vector2(143.5, 35.8), Vector2(135.7, 28.0), Vector2(128.1, 20.0), Vector2(120.6, 12.0),
			Vector2(113.1, 3.9), Vector2(105.6, -4.1), Vector2(98.1, -12.2), Vector2(90.8, -20.3), Vector2(83.5, -28.6), Vector2(76.5, -37.1), Vector2(69.7, -45.7),
			Vector2(62.9, -54.4), Vector2(56.2, -63.1), Vector2(49.3, -71.7), Vector2(42.2, -80.1), Vector2(35.0, -88.4), Vector2(27.7, -96.6), Vector2(20.3, -104.8),
			Vector2(12.8, -112.8), Vector2(5.2, -120.8), Vector2(-2.6, -128.5), Vector2(-10.6, -136.1), Vector2(-18.8, -143.4), Vector2(-27.2, -150.5), Vector2(-35.7, -157.4),
			Vector2(-44.4, -164.3), Vector2(-53.1, -170.9), Vector2(-62.0, -177.4), Vector2(-71.3, -183.3), Vector2(-81.1, -188.1), Vector2(-91.7, -191.1), Vector2(-102.5, -191.3),
			Vector2(-112.0, -186.9), Vector2(-115.6, -178.1), Vector2(-109.9, -170.4), Vector2(-99.5, -168.1), Vector2(-88.5, -168.0), Vector2(-77.5, -168.0),
		],
		"point_heights": [
			104, 104, 104, 103.93, 103.71, 103.36, 102.77, 102.07, 101.44, 100.8, 100.1, 99.36, 98.64, 97.96, 97.3, 96.65, 96.01, 95.37,
			94.73, 94.09, 93.44, 92.78, 92.09, 91.44, 90.9, 90.36, 89.75, 89.09, 88.4, 87.69, 86.99, 86.3, 85.69, 85.14, 84.54, 83.88,
			83.17, 82.46, 81.75, 81.07, 80.44, 79.9, 79.45, 78.94, 78.24, 77.49, 76.78, 76.11, 75.42, 74.75, 74.13, 73.55, 73, 72.42,
			71.79, 71.12, 70.4, 69.59, 68.64, 67.72, 66.94, 66.23, 65.49, 64.63, 63.46, 61.99, 61.06, 60.53, 60.05, 59.42, 58.67, 57.92,
			57.16, 56.41, 55.66, 54.9, 54.15, 53.4, 52.64, 51.89, 51.14, 50.38, 49.63, 48.88, 48.12, 47.37, 46.61, 45.95, 45.54, 45.22,
			44.84, 44.27, 43.57, 42.95, 42.34, 41.71, 41.07, 40.42, 39.75, 39.04, 38.31, 37.59, 36.86, 36.08, 35.25, 34.48, 33.76, 33.05,
			32.38, 31.73, 31.12, 30.53, 29.99, 29.5, 29.06, 28.66, 28.28, 27.91, 27.54, 27.19, 26.83, 26.42, 25.93, 25.39, 24.83, 24.22,
			23.57, 22.89, 22.19, 21.48, 20.81, 20.12, 19.39, 18.72, 18.12, 17.57, 17.05, 16.53, 16, 15.48, 14.93, 14.35, 13.8, 13.27,
			12.73, 12.17, 11.62, 11.08, 10.59, 10.15, 9.73, 9.32, 8.9, 8.47, 8.03, 7.62, 7.24, 6.87, 6.52, 6.18, 5.87, 5.59,
			5.34, 5.14, 4.91, 4.62, 4.29, 3.93, 3.53, 3.05, 2.51, 1.92, 1.31, 0.73, 0.31, 0.07, 0.354498, 0.6, 0.6, 0.6,
			0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.09, 1.84, 8.78, 16.27, 23.7, 34.38, 50.21, 65.09, 72.27, 74.58, 76.03, 77.1,
			78.01, 78.95, 80.11, 81.38, 82.64, 83.91, 85.27, 86.77, 88.49, 90.56, 92.94, 95.51, 98.15, 100.74, 103.2, 105.84, 108.68, 111.29,
			113.17, 113.93, 114, 114, 114, 113.94, 113.69, 113.24, 112.34, 110.54, 107.14, 104.38, 104.01, 104,
		],
		"stars": [[70.0, [-1.8, 0.0, 1.8]], [232.0, [-1.4, 1.4]], [430.0, [0.0]], [640.0, [-1.8, 0.0, 1.8]], [878.0, [-1.2, 1.2]], [1065.0, [1.4]],
			[1236.0, [-1.8, 0.0, 1.8]], [1455.0, [-1.4, 1.4]], [1602.0, [0.0, -9.0]], [1768.0, [-1.8, 0.0, 1.8]]],
		"pads": [[8.0, [-1.4, 1.4]], [178.0, [0.0]], [352.0, [-1.2, 1.2]], [590.0, [0.0]], [716.0, [-1.4, 1.4]], [1010.0, [0.0]],
			[1140.0, [1.2]], [1330.0, [0.0]], [1530.0, [-1.4]], [1720.0, [0.0]], [1846.0, [-1.4, 1.4]]],
		"jump": 282.0, "jump_height": 2.1, "jump_style": "plain",
		"more_jumps": [[1396.0, 1.5], [1882.0, 1.4]],
		"finish": 1962.0,
		"lift": {"from": 2042.0, "to": 2519.0, "seconds": 16.0, "view": Vector3(13.0, 5.5, 12.0)},
		"fork": {"from": 1535.0, "to": 1642.0, "side": -1.0, "offset": 9.0, "lane": 2.2, "ease": 30.0},
		"zones": [[0.0, "piste"], [270.0, "piste"], [492.0, "eis"], [562.0, "piste"], [722.0, "pflaster"], [738.0, "viadukt"], [848.0, "pflaster"],
			[985.0, "bergwald"], [1278.0, "bergbruecke"], [1311.0, "bergwald"], [1345.0, "almweg"], [1655.0, "bergbruecke"], [1685.0, "almweg"],
			[1800.0, "bergbruecke"], [1829.0, "pflaster"], [1893.0, "see"], [1938.0, "pflaster"], [2048.0, "seilbahn"], [2515.0, "piste"]],
		"alpine": {
			"needle": Vector3(88, 86, 14), "cave": [492.0, 562.0], "viaduct": [738.0, 848.0],
			"bridges": [[1278.0, 1311.0], [1655.0, 1685.0], [1800.0, 1829.0]],
			"brook": [Vector3(-43, 35.2, -5), Vector3(-44, 34.6, 2), Vector3(-44.5, 33.6, 5), Vector3(-44.8, 28, 7), Vector3(-45, 22.4, 8.6), Vector3(-45, 21.2, 13), Vector3(-46, 20.6, 32),
				Vector3(-44, 16.5, 48), Vector3(-38, 11.6, 62), Vector3(-33, 7, 78), Vector3(-32, 4.6, 90), Vector3(-31, 2.7, 106), Vector3(-30, 1.5, 120), Vector3(-30, 0.9, 133),
				Vector3(-24, 0.35, 148), Vector3(-8, 0.05, 160), Vector3(12, -0.05, 168)],
			"fall": [Vector3(-44.6, 33.4, 5.5), Vector3(-45, 21.2, 11.5)],
			"lake": Vector4(70, 172, 62, 42),
			"snowmen": [[22.0, -7.4, 1.15], [104.0, 8.6, 1.35], [262.0, -8.2, 1.2], [268.0, -10.6, 0.8], [462.0, 8.4, 1.3], [612.0, -8.6, 1.2], [668.0, 7.8, 1.0], [2526.0, 7.6, 1.2]],
			"sledges": [[Vector2(-14, -160), Vector2(-22, -135)], [Vector2(26, -160), Vector2(20, -138)], [Vector2(-40, -108), Vector2(-46, -84)]],
			"huts": [[Vector2(46, 78), 0.35, Vector3(9.0, 6.4, 8.0), Color("2f8f4a")], [Vector2(-70, 58), 2.4, Vector3(8.0, 6.0, 7.0), Color("c8281f")],
				[Vector2(-4, 112), 0.1, Vector3(9.0, 7.0, 8.0), Color("c8281f")], [Vector2(18, 110), -0.12, Vector3(8.0, 6.4, 7.6), Color("1d6fe0")],
				[Vector2(4, 152), 3.1, Vector3(9.0, 6.8, 8.0), Color("2f8f4a")], [Vector2(118, 154), -2.6, Vector3(9.0, 7.0, 8.0), Color("c8281f")],
				[Vector2(22, -146), 0.5, Vector3(8.0, 6.0, 7.0), Color("c8281f"), true]],
			"church": Vector2(42, 112),
			"fences": [[1350.0, 1385.0, 5.4], [1420.0, 1500.0, 5.6], [1690.0, 1790.0, -5.6]],
			"trough": Vector2(16, 62), "churns": [Vector2(40, 85), Vector2(41.2, 85.6), Vector2(39.4, 86.2)],
			"animals": [["cow", Vector2(4, 58), 0.8, 1.0], ["cow", Vector2(12, 68), -1.2, 1.1], ["cow", Vector2(26, 60), 2.2, 1.0], ["cow", Vector2(-10, 66), 1.6, 0.95], ["cow", Vector2(66, 82), -0.6, 1.05],
				["cow", Vector2(76, 90), 2.8, 1.0], ["sheep", Vector2(-58, 74), 0.4, 1.0], ["sheep", Vector2(-54, 78), 1.9, 0.9], ["sheep", Vector2(-62, 80), -1.0, 1.0], ["sheep", Vector2(-52, 70), 3.0, 0.85]],
			"bunting": [[1842.0], [1872.0], [1950.0], [1974.0]],
			"pier": [Vector2(112, 160), Vector2(100, 172)],
		},
	},
	{
		# A rainbow road through toy space, laid like a cloverleaf: it crosses over itself three times and
		# goes round a planet in every leaf (the sleeping moon, Mars, Saturn). Two long jumps, the second
		# over Saturn's ring. Station, rocket pad and star gates: tools/track_space.gd.
		"id": "sternenbahn", "name": "Sternenbahn", "sort": 49, "laps": 5, "look": Atmosphere.Look.SPACE,
		"points": [
			Vector2(14.2, -1.0), Vector2(25.2, -3.1), Vector2(35.2, -6.3), Vector2(45.5, -10.9), Vector2(55.1, -16.8), Vector2(63.6, -24.1), Vector2(70.8, -32.7),
			Vector2(76.1, -42.6), Vector2(78.8, -53.5), Vector2(77.9, -64.7), Vector2(73.2, -74.8), Vector2(65.7, -82.0), Vector2(55.5, -86.7), Vector2(44.4, -88.5),
			Vector2(33.2, -87.6), Vector2(22.3, -84.6), Vector2(12.1, -80.1), Vector2(2.6, -74.1), Vector2(-6.1, -67.0), Vector2(-13.9, -58.9), Vector2(-20.9, -50.0),
			Vector2(-26.3, -41.0), Vector2(-31.1, -30.9), Vector2(-34.8, -20.2), Vector2(-37.2, -9.3), Vector2(-38.3, 1.9), Vector2(-37.8, 13.2), Vector2(-35.8, 24.2),
			Vector2(-31.9, 34.7), Vector2(-25.9, 44.2), Vector2(-18.3, 51.5), Vector2(-8.3, 56.5), Vector2(2.8, 57.5), Vector2(13.6, 54.4), Vector2(22.6, 47.8),
			Vector2(29.6, 39.0), Vector2(34.4, 28.9), Vector2(37.2, 18.0), Vector2(38.3, 6.8), Vector2(37.9, -4.4), Vector2(36.2, -14.8), Vector2(33.1, -25.6),
			Vector2(28.9, -36.0), Vector2(23.5, -45.9), Vector2(17.1, -55.1), Vector2(9.7, -63.6), Vector2(1.4, -71.1), Vector2(-7.8, -77.6), Vector2(-17.8, -82.8),
			Vector2(-27.7, -86.3), Vector2(-38.7, -88.2), Vector2(-50.0, -87.9), Vector2(-60.7, -84.8), Vector2(-70.0, -78.5), Vector2(-76.4, -69.4), Vector2(-78.9, -58.5),
			Vector2(-77.7, -47.3), Vector2(-73.5, -36.9), Vector2(-67.0, -27.7), Vector2(-59.6, -20.4), Vector2(-50.4, -13.8), Vector2(-40.5, -8.5), Vector2(-30.0, -4.5),
			Vector2(-19.1, -1.8), Vector2(-7.9, -0.3), Vector2(3.0, -0.0),
		],
		"point_heights": [0, 0.06, 0.18, 0.74, 2.01, 3.47, 4.63, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
			4.81, 4.22, 3.36, 2.45, 1.49, 0.67, 0.13, 0.04, 0.73, 1.97, 3.4, 4.6, 5.18, 5.26, 5.32, 5.36, 5.39, 5.4,
			5.32, 5.12, 4.83, 4.5, 4.12, 3.45, 2.61, 1.72, 0.92, 0.3, 0.01, 0.15, 0.69, 1.44, 2.35, 3.27, 4.04, 4.52,
			4.67, 4.76, 4.8, 4.66, 4.37, 4.2, 4.2, 4.2, 3.74, 2.17, 0.56, 0.03],
		"stars": [[52.0, [-1.8, 0.0, 1.8]], [118.0, [-1.4, 1.4]], [170.0, [1.4]], [268.0, [-1.8, 0.0, 1.8]], [345.0, [-1.4]], [452.0, [1.4]], [505.0, [-1.8, 0.0, 1.8]], [570.0, [-1.4]], [672.0, [-1.4, 1.4]]],
		"pads": [[8.0, [-1.4, 1.4]], [92.0, [0.0]], [210.0, [-1.2, 1.2]], [312.0, [0.0]], [374.0, [-1.2, 1.2]], [478.0, [0.0]], [548.0, [1.2]], [609.0, [-1.2, 1.2]], [700.0, [0.0]]],
		"jump": 391.0, "jump_height": 2.0, "jump_style": "plain", "more_jumps": [[626.0, 1.7]],
		"zones": [[0.0, "regenbogen"], [391.0, "luft_sterne"], [408.5, "regenbogen"], [626.0, "luft_sterne"], [643.0, "regenbogen"]],
		"space": {
			"moon": Vector4(52, 3.5, -56, 1.0), "mars": Vector4(0, 1.0, 30.5, 1.0), "saturn": Vector4(-56, 9.0, -55, 1.0),
			"rocket": Vector2(2, -34), "station": [-34.0, 14.0], "gates": [[214.0, 0], [228.0, 1], [242.0, 2], [256.0, 3], [486.0, 9]],
			# Little islands beside the road where the aliens wave: [s, side, metres from the line, who].
			"islands": [[60.0, 1.0, 8.6, "alien_green"], [84.0, -1.0, 8.4, "alien_blue"], [108.0, 1.0, 8.8, "alien_purple"], [150.0, 1.0, 8.6, "alien_green"],
				[206.0, 1.0, 9.0, "alien_blue"], [296.0, 1.0, 8.8, "alien_purple"], [330.0, 1.0, 8.6, "alien_green"], [352.0, 1.0, 9.4, "alien_blue"],
				[368.0, 1.0, 8.6, "alien_purple"], [420.0, 1.0, 9.0, "alien_green"], [470.0, 1.0, 8.8, "alien_blue"], [548.0, 1.0, 8.8, "alien_purple"],
				[584.0, 1.0, 8.6, "alien_green"], [652.0, 1.0, 9.0, "alien_blue"]],
		},
	},
	{
		# Pirates in the bathroom: up a towel onto the rim of the bathtub, over a plank onto the pirate ship,
		# off its bow into a heap of sponges, through the drum of the washing machine, over the step stool
		# and through three rolls of toilet paper. Room, ship and machine: tools/track_bath.gd.
		"id": "piratenbad", "name": "Piratenbad", "sort": 50, "laps": 4, "look": Atmosphere.Look.BATH,
		"points": [
			Vector2(0.0, 0.0), Vector2(11.0, 0.0), Vector2(22.0, 0.0), Vector2(33.0, 0.0), Vector2(44.0, -0.0), Vector2(55.0, -0.3), Vector2(66.0, -0.3),
			Vector2(77.0, 0.0), Vector2(87.5, -2.0), Vector2(95.9, -8.6), Vector2(100.5, -18.2), Vector2(101.9, -29.0), Vector2(102.6, -40.0), Vector2(102.9, -51.0),
			Vector2(103.0, -62.0), Vector2(103.0, -73.0), Vector2(103.0, -84.0), Vector2(103.0, -95.0), Vector2(102.3, -105.9), Vector2(97.7, -115.4), Vector2(88.8, -120.9),
			Vector2(78.0, -122.0), Vector2(67.0, -122.0), Vector2(56.0, -122.0), Vector2(45.4, -120.1), Vector2(37.2, -113.5), Vector2(33.8, -103.5), Vector2(33.5, -92.5),
			Vector2(33.5, -81.5), Vector2(33.5, -70.5), Vector2(33.5, -59.5), Vector2(33.5, -48.5), Vector2(33.0, -37.6), Vector2(28.5, -27.7), Vector2(19.1, -23.0),
			Vector2(8.3, -22.1), Vector2(-2.5, -23.3), Vector2(-10.8, -29.4), Vector2(-13.8, -39.5), Vector2(-14.0, -50.4), Vector2(-14.0, -61.5), Vector2(-14.0, -72.5),
			Vector2(-14.2, -83.5), Vector2(-14.6, -94.4), Vector2(-17.3, -104.7), Vector2(-25.0, -111.6), Vector2(-35.5, -112.9), Vector2(-46.4, -111.7), Vector2(-56.3, -110.2),
			Vector2(-65.1, -109.1), Vector2(-74.3, -104.3), Vector2(-79.0, -95.2), Vector2(-78.6, -84.4), Vector2(-75.8, -73.9), Vector2(-70.2, -64.5), Vector2(-63.6, -55.8),
			Vector2(-59.2, -46.0), Vector2(-60.5, -35.6), Vector2(-65.3, -25.8), Vector2(-67.5, -15.6), Vector2(-64.2, -5.8), Vector2(-55.4, -0.7), Vector2(-44.5, 0.1),
			Vector2(-33.5, 0.0), Vector2(-22.5, 0.0), Vector2(-11.5, 0.0),
		],
		"point_heights": [0, 0, 0, 0, 0, 0, 0, 0.45, 1.53, 2.94, 4.35, 5.49, 6, 6, 6, 6, 6, 6,
			6, 6, 6, 6, 6, 6, 6, 6.35, 6.89, 7, 7, 7, 7, 6.31, 3.68, 0.93, 0, 0,
			0.16, 1.26, 2.41, 2.6, 2.6, 2.6, 1.87, 0.56, 0, 0.06, 1.6, 2.8, 2.8, 2.78, 1.7, 0.3, 0, 0,
			0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		"stars": [[40.0, [-1.8, 0.0, 1.8]], [150.0, [-1.4, 1.4]], [246.0, [-1.8, 0.0, 1.8]], [306.0, [1.4]], [394.0, [-1.4, 1.4]], [470.0, [-1.8, 0.0, 1.8]], [568.0, [1.4]], [622.0, [-1.8, 0.0, 1.8]]],
		"pads": [[14.0, [-1.4, 1.4]], [96.0, [0.0]], [180.0, [-1.2, 1.2]], [286.0, [0.0]], [408.0, [0.0]], [498.0, [-1.2, 1.2]], [580.0, [0.0]], [666.0, [0.0]]],
		"jump": 331.0, "jump_height": 1.7, "jump_style": "plain", "more_jumps": [[529.0, 1.5]],
		"zones": [[0.0, "mosaik"], [66.0, "handtuch"], [162.0, "wannenrand"], [268.0, "planke"], [331.0, "luft_wasser"], [348.0, "schwamm"], [372.0, "mosaik"],
			[414.0, "trommel"], [452.0, "mosaik"], [492.0, "hocker"], [529.0, "luft_wasser"], [544.0, "badematte"], [584.0, "klopapier"], [624.0, "mosaik"]],
		"bath": {
			"towels": [66.0, 162.0], "ship": [290.0, 331.0], "stool": [508.0, 529.0],
			"rolls": [588.0, 600.0, 612.0], "sponges": 348.0,
		},
	},
	{
		# Christmas in the living room: a present canyon on the start straight, the road spirals
		# 1 1/4 times up round the Christmas tree like a garland (3.4 m per turn, so the top turn
		# runs over the first one), jumps off the branches onto the sofa, down the armrest, round
		# the room and over the toy train's level crossing.
		"id": "weihnachtsrunde", "name": "Weihnachtsrunde", "sort": 50, "laps": 5, "look": Atmosphere.Look.CHRISTMAS_EVENING,
		"world": "xmas", "print_points": true,
		"points": [
			Vector2(-20, 6), Vector2(-2, 6), Vector2(16, 6), Vector2(30, 6), Vector2(45, 6), Vector2(52, 4.1),
			Vector2(57.1, -1), Vector2(59, -8), Vector2(57.1, -15), Vector2(52, -20.1), Vector2(45, -22), Vector2(38, -20.1),
			Vector2(32.9, -15), Vector2(31, -8), Vector2(32.9, -1), Vector2(38, 4.1), Vector2(45, 6), Vector2(52, 4.1),
			Vector2(57.1, -1), Vector2(59, -8), Vector2(59, -22), Vector2(59, -34), Vector2(59, -46), Vector2(59, -56),
			Vector2(56, -68), Vector2(47, -77), Vector2(34, -81), Vector2(14, -81), Vector2(-8, -81), Vector2(-26, -78),
			Vector2(-37, -68), Vector2(-40, -52), Vector2(-40, -34), Vector2(-40, -18), Vector2(-37, -6), Vector2(-30, 2.5),
		],
		"point_heights": [0, 0, 0, 0, 0, 0.28, 0.57, 0.85, 1.13, 1.42, 1.7, 1.98, 2.27, 2.55, 2.83, 3.12, 3.4, 3.68,
			3.97, 4.25, 4.6, 3.9, 2.6, 2.4, 1.4, 0.4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		"stars": [[30.0, [-1.8, 0.0, 1.8]], [120.0, [-1.2]], [250.0, [1.4]], [300.0, [-1.8, 0.0, 1.8]], [360.0, [1.2]]],
		"pads": [[8.0, [-1.4, 1.4]], [92.0, [0.0]], [298.0, [0.0]], [340.0, [-1.2, 1.2]]],
		"jump": 186.0, "jump_height": 1.4,
		# The candy-cane looping on the long straight along the north wall (a ride: LoopRide):
		# A round circle 17 m high seen from the side; it winds sideways so the way out runs beside
		# the way in. A ride of 4 s.
		"looping": {"at": 284.0, "radius": 8.5, "shift": 0.0, "lead": 9.0, "seconds": 4.6, "view_side": -1.0},
		"zones": [[0.0, "holz"], [52.0, "tanne"], [188.0, "sofa"], [228.0, "teppich"], [330.0, "holz"]],
		"xmas": {
			"tree": Vector2(45, -8), "presents": [6.0, 40.0], "sofa": 1.0, "crossing": 345.0,
			"cookies": Vector2(13, -58), "cat": Vector2(-76, -60),
		},
		"xmas_room": {   # tools/track_xmas_room.gd
			"village": Vector2(1, -25), "castle": Vector2(39, -50), "fire": -66.0, "globe": Vector2(-72, -17), "wreath": Vector2(-37, 24),
			"snowmen": Vector2(75, 6), "horse": Vector2(-64, -58), "pyramid": Vector2(76, -80), "machine": [Vector2(34, -65.5), PI],
			"wall_gifts": [[Vector2(61, -88), 4.2, 0.0], [Vector2(56, -89.6), 3.4, 0.0], [Vector2(60, -88.4), 2.6, 4.3], [Vector2(50.5, -90), 3.8, 0.0], [Vector2(65.5, -88.5), 3.2, 0.0], [Vector2(79, -66), 4.6, 0.0], [Vector2(82.5, -61), 3.4, 0.0], [Vector2(79.5, -65.4), 2.8, 4.7]],
			"guards": [[Vector2(-49, -74), 1.2], [Vector2(-52, -66), 1.4], [Vector2(-49, -27), 1.4], [Vector2(-49, -33), 1.4], [Vector2(18, -72), 0.2], [Vector2(-8, -72), 0.0]],
			"stars": [Vector3(-14, 27, -58), Vector3(22, 24, -40), Vector3(-68, 25, 8), Vector3(72, 24, -30), Vector3(8, 23, 24), Vector3(70, 28, -70)],
		},
	},
]

func _process(_delta: float) -> bool:
	# "-- --track=<id>" builds one track; without it, all of them.
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--track="):
			only = arg.substr(8)
	var err := OK
	for cfg: Dictionary in TRACKS:
		if only == "" or only == cfg["id"]:
			var e := RoundTrack.new().build(cfg)
			if e != OK:
				err = e
	quit(0 if err == OK else 1)
	return true
