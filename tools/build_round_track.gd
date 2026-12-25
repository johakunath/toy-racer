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

## Looks of the road per zone ("zones": [[metres from the start, style], ...]; default "rennbahn").
const STYLES := {
	# Mountain (tools/track_alpine.gd): a groomed piste, blue ice, a stone viaduct, forest and
	# meadow tracks, plank bridges, and the lift: no road at all, only the line the cabins follow.
	"piste": {"road": Color("eef4ff"), "line": Color.TRANSPARENT, "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f6ff"),
		"barrier": Color("f4f8ff"), "skirt": Color("eef4ff"), "deck": true, "legs": false, "solid": true, "deck_color": Color("dfe9f8"), "mat": MAT_SNOW, "barrier_mat": MAT_SNOW_WALL},
	"eis": {"road": Color("8fd6f4"), "line": Color.TRANSPARENT, "kerb_a": Color("dff5ff"), "kerb_b": Color("5fb8ee"),
		"barrier": Color("7fd0f5"), "skirt": Color("bfe6fa"), "deck": true, "legs": false, "solid": true, "deck_color": Color("a6dcf6"), "mat": MAT_ICE, "barrier_mat": MAT_ICE},
	"viadukt": {"road": Color("b9b2a6"), "line": Color.TRANSPARENT, "kerb_a": Color("d8d0c2"), "kerb_b": Color("9c9488"),
		"barrier": Color("a49c90"), "skirt": Color("8a8378"), "deck": true, "legs": false, "deck_color": Color("8f887c"), "mat": MAT_COBBLES, "barrier_mat": MAT_WALL_STONE, "deck_mat": MAT_WALL_STONE},
	"pflaster": {"road": Color("b9b2a6"), "line": Color.TRANSPARENT, "kerb_a": Color("d8d0c2"), "kerb_b": Color("9c9488"),
		"barrier": Color("a49c90"), "skirt": Color("8a8378"), "deck": true, "legs": false, "solid": true, "deck_color": Color("8f887c"), "mat": MAT_COBBLES, "barrier_mat": MAT_WALL_STONE},
	"bergwald": {"road": Color("9a6c44"), "line": Color.TRANSPARENT, "kerb_a": Color("c98a4a"), "kerb_b": Color("8a5a30"),
		"barrier": Color("7a4c28"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "deck_color": Color("6b4a2e"), "mat": MAT_FOREST_TRACK, "barrier_mat": MAT_LOG},
	"almweg": {"road": Color("b08a5c"), "line": Color.TRANSPARENT, "kerb_a": Color("e3241b"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("a0692f"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "deck_color": Color("7a5a38"), "mat": MAT_FOREST_TRACK, "barrier_mat": MAT_LOG},
	"bergbruecke": {"road": Color("b9803f"), "line": Color.TRANSPARENT, "kerb_a": Color("8a5a2c"), "kerb_b": Color("d9a35c"),
		"barrier": Color("8a5a2c"), "skirt": Color("8a5a2c"), "deck": true, "legs": false, "deck_color": Color("7a4c24"), "mat": MAT_WOOD, "barrier_mat": MAT_LOG},
	"luft_schnee": {"road": Color("eef4ff"), "line": Color.TRANSPARENT, "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f6ff"),
		"barrier": Color("f4f8ff"), "skirt": Color("eef4ff"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_SNOW},
	"see": {"road": Color("d9b77c"), "line": Color.TRANSPARENT, "kerb_a": Color("e3241b"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "open": true, "bare_edge": true, "mat": MAT_SAND},
	"seilbahn": {"road": Color("ffffff"), "line": Color.TRANSPARENT, "kerb_a": Color("ffffff"), "kerb_b": Color("ffffff"),
		"barrier": Color("ffffff"), "skirt": Color("ffffff"), "deck": true, "legs": false, "open": true, "bare_edge": true, "flat": true, "lift": true},
	"rennbahn": {"road": Color("4a4c5a"), "line": Color("e9ecf5"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a")},
	# Farm: a trodden field track between long rolls of straw.
	"feldweg": {"road": Color("a87848"), "line": Color.TRANSPARENT, "kerb_a": Color("c8281f"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("e8bf55"), "skirt": Color("3fb44a"), "mat": MAT_FIELD_TRACK, "barrier_mat": MAT_STRAW},
	# Living room: a blue toy road on the wooden floor ...
	"holz": {"road": Color("2a6ae0"), "line": Color("f3f4f8"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e3241b"), "skirt": Color("c9874a"), "mat": MAT_PLASTIC},
	# ... a printed play-rug road ...
	"teppich": {"road": Color("4a4c5a"), "line": Color("f3f4f8"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2f7fe8"), "skirt": Color("e8483f"), "mat": MAT_RUG},
	# ... and an orange toy track in the play corner.
	"spielecke": {"road": Color("ff7412"), "line": Color("fff3c4"), "kerb_a": Color("8e44d8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb84a"), "skirt": Color("3b8beb"), "mat": MAT_PLASTIC},
	# ... a giant ruler, the red blanket on the sofa, cushions to land on ...
	"lineal": {"road": Color("f0c878"), "line": Color("a8703c"), "kerb_a": Color("d9a04e"), "kerb_b": Color("f0c878"),
		"barrier": Color("e3241b"), "skirt": Color("c9874a"), "deck": true, "legs": false, "mat": MAT_WOOD},
	"decke": {"road": Color("b8323a"), "line": Color("ffe9c4"), "kerb_a": Color("f2b632"), "kerb_b": Color("f7efe0"),
		"barrier": Color("f2b632"), "skirt": Color("505256"), "deck": true, "legs": false, "flat": true, "mat": MAT_FABRIC},
	"kissen_gelb": {"road": Color("f2a71e"), "line": Color("fff6dc"), "kerb_a": Color("fff1c8"), "kerb_b": Color("f2a71e"),
		"barrier": Color("ffc84a"), "skirt": Color("d98f12"), "block": true, "mat": MAT_FABRIC},
	"kissen_blau": {"road": Color("1f93a8"), "line": Color("e8fbff"), "kerb_a": Color("d2f3f5"), "kerb_b": Color("1f93a8"),
		"barrier": Color("45b6c4"), "skirt": Color("167383"), "block": true, "mat": MAT_FABRIC},
	"kissen_rot": {"road": Color("dc3f63"), "line": Color("fff0f3"), "kerb_a": Color("ffd6df"), "kerb_b": Color("dc3f63"),
		"barrier": Color("f2708c"), "skirt": Color("b02c4c"), "block": true, "mat": MAT_FABRIC},
	# ... the wooden toy-train bridge and the runner on the coffee table.
	"holzbruecke": {"road": Color("e6b878"), "line": Color("fff1d2"), "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb84a"), "skirt": Color("c9874a"), "deck": true, "slats": Color("9a6532"), "mat": MAT_WOOD},
	"laeufer": {"road": Color("23707c"), "line": Color("ffe9c4"), "kerb_a": Color("ffb400"), "kerb_b": Color("f7efe0"),
		"barrier": Color("ffb400"), "skirt": Color("4a2c1a"), "deck": true, "legs": false, "flat": true, "mat": MAT_FABRIC},
	# Garden: the wooden garden bench (slats along the road, a deck on legs wherever raised) ...
	"bank": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("8a5a2e"), "kerb_b": Color("e7b86a"),
		"barrier": Color("2f9e4a"), "skirt": Color("3fb44a"), "deck": true, "slats": Color("8a5a2e"), "mat": MAT_WOOD},
	# Christmas: a green garland road spiralling up the tree, on toy-track legs ...
	"tanne": {"road": Color("1f8a3e"), "line": Color("ffd23a"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ffd23a"), "skirt": Color("1f8a3e"), "deck": true, "lights": true, "flat": true, "mat": MAT_GARLAND},
	# ... and the sofa under a red blanket: a solid block down to the floor.
	"sofa": {"road": Color("c8102e"), "line": Color("f3f4f8"), "kerb_a": Color("f3f4f8"), "kerb_b": Color("c8102e"),
		"barrier": Color("505256"), "skirt": Color("505256"), "block": true, "mat": MAT_FABRIC},
	# Playground: soft red rubber with white lines ...
	"gummi": {"road": Color("b03a30"), "line": Color("f6f2e6"), "kerb_a": Color("2f7fe8"), "kerb_b": Color("ffc81e"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a"), "mat": MAT_RUBBER},
	"gummi_gruen": {"road": Color("2f8f7a"), "line": Color("f6f2e6"), "kerb_a": Color("ff7412"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff7412"), "skirt": Color("3fb44a"), "mat": MAT_RUBBER},
	# ... wooden boards under the climbing net and on the tower ...
	"kletternetz": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e3241b"), "skirt": Color("3fb44a"), "deck": true, "mat": MAT_WOOD},
	# ... the big yellow slide ...
	"rutsche": {"road": Color("f0a400"), "line": Color("ffe28a"), "kerb_a": Color("f7ad0c"), "kerb_b": Color("ee8a00"),
		"barrier": Color("ff7a00"), "skirt": Color("3fb44a"), "deck": true, "mat": MAT_PLASTIC},
	# ... and the parts whose floor comes from tools/track_play.gd: the seesaw's plank and the
	# loose boards of the wobbly bridge ("open" leaves the road out; karts still roll on it).
	"wippe": {"road": Color("ff7412"), "line": Color("f6f2e6"), "kerb_a": Color("ff7412"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("8e44d8"), "skirt": Color("3fb44a"), "deck": true, "open": true, "mat": MAT_PLASTIC},
	"wackelbruecke": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("8a5a2e"), "kerb_b": Color("e7b86a"),
		"barrier": Color("8a5a2e"), "skirt": Color("3fb44a"), "deck": true, "open": true, "bare_edge": true, "mat": MAT_WOOD},
	# Beach: damp sand by the water, a loose sand track over the dunes ...
	"strand": {"road": Color("b07f44"), "line": Color("fff6dc"), "kerb_a": Color("12a5b8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff5a3c"), "skirt": Color("e2b567"), "skirt_mat": MAT_SAND, "mat": MAT_DAMP_SAND},
	"duene": {"road": Color("c18f4e"), "line": Color("fff6dc"), "kerb_a": Color("ff8a1e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("12a5b8"), "skirt": Color("e2b567"), "skirt_mat": MAT_SAND, "mat": MAT_SAND},
	# ... the top of the castle wall and its courtyard (walls: tools/track_beach.gd) ...
	"mauer": {"road": Color("b98a48"), "line": Color("fff0c8"), "kerb_a": Color("b9853c"), "kerb_b": Color("e9c987"),
		"barrier": Color("d8a856"), "skirt": Color("d8a856"), "deck": true, "legs": false, "mat": MAT_DAMP_SAND},
	"burghof": {"road": Color("ad7c40"), "line": Color("fff0c8"), "kerb_a": Color("e3241b"), "kerb_b": Color("ffd23a"),
		"barrier": Color("d8a856"), "skirt": Color("d8a856"), "skirt_mat": MAT_SAND, "mat": MAT_DAMP_SAND},
	# ... wooden piers and drawbridges over the moat, and nothing at all under the jump.
	"steg": {"road": Color("c08d55"), "line": Color("f6e7c8"), "kerb_a": Color("12a5b8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e8dcc0"), "skirt": Color("e2b567"), "deck": true, "mat": MAT_WOOD},
	"zugbruecke": {"road": Color("a8703c"), "line": Color("f6e7c8"), "kerb_a": Color("6b4423"), "kerb_b": Color("c98a4b"),
		"barrier": Color("8a5a2e"), "skirt": Color("e2b567"), "deck": true, "legs": false, "mat": MAT_WOOD},
	"luft": {"road": Color("dcab60"), "line": Color("f6e7c8"), "kerb_a": Color("dcab60"), "kerb_b": Color("dcab60"),
		"barrier": Color("dcab60"), "skirt": Color("e2b567"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_SAND},
	# Dinosaur country: a trodden clay path, black lava rock with glowing cracks on the volcano ...
	"dschungel": {"road": Color("a9683a"), "line": Color("fff0c8"), "kerb_a": Color("ffb21e"), "kerb_b": Color("f6efd8"),
		"barrier": Color("2f8f4a"), "skirt": Color("3fb44a"), "mat": MAT_SAND},
	"vulkan": {"road": Color("4a4852"), "line": Color("ffc07a"), "kerb_a": Color("ff6a1e"), "kerb_b": Color("35323c"),
		"barrier": Color("e8481c"), "skirt": Color("3a3640"), "deck": true, "legs": false, "deck_color": Color("3a3640"), "solid": true, "mat": MAT_BASALT},
	"luft_vulkan": {"road": Color("4a4852"), "line": Color("ffc07a"), "kerb_a": Color("ff6a1e"), "kerb_b": Color("35323c"),
		"barrier": Color("e8481c"), "skirt": Color("3a3640"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_BASALT},
	# ... boards laid over old bones, and a ford where the river (tools/track_dino.gd) runs over the road.
	"knochen": {"road": Color("d9b98a"), "line": Color("fffaf0"), "kerb_a": Color("fff6e2"), "kerb_b": Color("c79a66"),
		"barrier": Color("fbf0d8"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "deck_color": Color("a87c4e"), "mat": MAT_WOOD},
	"furt": {"road": Color("a9683a"), "line": Color("fff0c8"), "kerb_a": Color("ffb21e"), "kerb_b": Color("f6efd8"),
		"barrier": Color("2f8f4a"), "skirt": Color("3fb44a"), "open": true, "bare_edge": true, "mat": MAT_SAND},
	# Glowing glass in six colours between neon tubes, floating in space ("float": nothing below it).
	"regenbogen": {"road": Color("ffffff"), "line": Color("fff6d8"), "kerb_a": Color("ffd23c"), "kerb_b": Color("4a3aa8"),
		"barrier": Color("1f9dff"), "skirt": Color("2a2060"), "deck": true, "float": true, "legs": false, "deck_color": Color("2c2468"), "mat": MAT_RAINBOW, "barrier_mat": MAT_NEON, "deck_mat": MAT_RAINBOW},
	"luft_sterne": {"road": Color("ffffff"), "line": Color("fff6d8"), "kerb_a": Color("ffd23c"), "kerb_b": Color("4a3aa8"),
		"barrier": Color("38c8ff"), "skirt": Color("2a2060"), "deck": true, "float": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_RAINBOW},
	# Bathroom: deep blue mosaic on the floor, a striped towel, the enamel of the tub, ship's planks ...
	"mosaik": {"road": Color("1f5fa8"), "line": Color("f6fbff"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff6a3c"), "skirt": Color("d5e9ee"), "mat": MAT_MOSAIC},
	"handtuch": {"road": Color("e8452e"), "line": Color("fff6e8"), "kerb_a": Color("fff6e8"), "kerb_b": Color("ffd23a"),
		"barrier": Color("fff1dc"), "skirt": Color("e8452e"), "deck": true, "legs": false, "deck_color": Color("fff1dc"), "solid": true, "mat": MAT_TOWEL},
	"wannenrand": {"road": Color("8fd3e0"), "line": Color("ffffff"), "kerb_a": Color("12a5b8"), "kerb_b": Color("ffffff"),
		"barrier": Color("ffb400"), "skirt": Color("f3f6f8"), "deck": true, "legs": false, "deck_color": Color("f3f6f8"), "mat": MAT_ENAMEL},
	"planke": {"road": Color("b9773c"), "line": Color("ffe9b8"), "kerb_a": Color("d8261c"), "kerb_b": Color("f6e7c8"),
		"barrier": Color("7a4a26"), "skirt": Color("8a5a2e"), "deck": true, "legs": false, "deck_color": Color("8a5a2e"), "mat": MAT_WOOD},
	"luft_wasser": {"road": Color("b9773c"), "line": Color("ffe9b8"), "kerb_a": Color("d8261c"), "kerb_b": Color("f6e7c8"),
		"barrier": Color("7a4a26"), "skirt": Color("8a5a2e"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_WOOD},
	# ... sponge, the rubber mat in the washing machine, a step stool, a fluffy mat and toilet paper.
	"schwamm": {"road": Color("ffc83a"), "line": Color("fff6dc"), "kerb_a": Color("ff8a3c"), "kerb_b": Color("fff1c8"),
		"barrier": Color("58c0a0"), "skirt": Color("ffc83a"), "block": true, "skirt_mat": MAT_SPONGE, "mat": MAT_SPONGE},
	"trommel": {"road": Color("5a6478"), "line": Color("eaf2fa"), "kerb_a": Color("ffc81e"), "kerb_b": Color("2a3040"),
		"barrier": Color("38b8e0"), "skirt": Color("c3ccd8"), "deck": true, "legs": false, "deck_color": Color("c3ccd8"), "solid": true, "mat": MAT_RUBBER},
	"hocker": {"road": Color("e0a55a"), "line": Color("fff6dc"), "kerb_a": Color("2fb0a0"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb0a0"), "skirt": Color("c9874a"), "deck": true, "deck_color": Color("c9874a"), "mat": MAT_WOOD},
	"badematte": {"road": Color("2fae9a"), "line": Color("eafff8"), "kerb_a": Color("eafff8"), "kerb_b": Color("ff8fa8"),
		"barrier": Color("ff8fa8"), "skirt": Color("2fae9a"), "block": true, "mat": MAT_TOWEL},
	"klopapier": {"road": Color("f1efe9"), "line": Color("9fc4e8"), "kerb_a": Color("ff8fa8"), "kerb_b": Color("ffffff"),
		"barrier": Color("7fb8f0"), "skirt": Color("d5e9ee"), "mat": MAT_TISSUE},
	# ... and the blue watering can's ramp.
	"kanne": {"road": Color("2f7fe8"), "line": Color("f3f4f8"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("1f5fc0"), "skirt": Color("3fb44a"), "mat": MAT_PLASTIC},
}
const C_CUSHION := Color("e0245e")
const C_PIPING := Color("ffd2e2")
const C_ISLAND := Color("2fb84a")

const HALF_WIDTH := 3.6      # centre line to the wall face (what the karts can use)
const ASPHALT := 3.0         # centre line to where the kerb starts
const ROAD_Y := -0.15        # kart models sit 0.15 m below the physics floor (Kenney kit)
const STEP := 0.75           # one slice of road every 0.75 m
const TREE_CLEARANCE := 10.5 # trees keep this far from the centre line, so cameras see past them
const BANK_PER_CURVATURE := 2.6  # bank angle (rad) per 1/m of smoothed curvature: tight corners bank ~8°
const MAX_BANK := 0.16           # radians (~9°)
const BANK_SMOOTH := 10          # slices averaged on each side, so banking eases in and out
const JUMP_RISE := 12.0          # metres of ramp up to the lip
const JUMP_HEIGHT := 1.3         # metres
const JUMP_FALL := 18.0          # metres of downhill landing after the lip
const SKIRT_SLOPE := 1.5         # embankment: metres outward per metre of height
const CHEVRON_CURVATURE := 1.0 / 24.0  # corners tighter than this get arrow boards
const BRIDGE_CLEARANCE := 2.6    # where the road crosses itself, one part must be this much higher
const FAR_ALONG := 30.0          # metres along the line: closer slices are the same bit of road
const DECK_THICK := 0.4          # a deck's underside this far below its road surface
const DECK_LEG := 0.45           # legs: square, this thick
const C_DECK := Color("9a6532")
const C_LEG := Color("6b4423")

## What a face of the road mesh is made of (its UV2.x), read by assets/shaders/road.gdshader.
const MAT_WOOD := 1
const MAT_FABRIC := 2
const MAT_PLASTIC := 3
const MAT_RUG := 4
const MAT_GARLAND := 5
const MAT_LINE := 10
const MAT_KERB := 11
const MAT_BARRIER := 12
const MAT_BANK := 13
const MAT_DECK := 14
const MAT_SIGN := 15
const MAT_FABRIC_SIDE := 16
const MAT_PLAIN := 17
const MAT_RUBBER := 20
const MAT_SAND := 21
const MAT_DAMP_SAND := 22
const MAT_BASALT := 23
const MAT_RAINBOW := 24
const MAT_NEON := 25
const MAT_MOSAIC := 26
const MAT_TOWEL := 27
const MAT_ENAMEL := 28
const MAT_SPONGE := 29
const MAT_TISSUE := 30
const MAT_FIELD_TRACK := 31
const MAT_STRAW := 32
const MAT_LOG := 18
const MAT_FOREST_TRACK := 19
const MAT_SNOW := 33
const MAT_ICE := 34
const MAT_SNOW_WALL := 35
const MAT_COBBLES := 36
const MAT_WALL_STONE := 37

const C_KERB_RED := Color("e3241b")
const C_KERB_WHITE := Color("f3f4f8")
const C_GRASS := Color("3fb44a")
const C_BLACK := Color("2a2b33")
const C_RAMP := Color("ffc81e")

## Barrier cross-section: [metres outward from the wall face, metres above the road].
const BARRIER: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.0, 0.32), Vector2(0.07, 0.43), Vector2(0.19, 0.47),
	Vector2(0.37, 0.47), Vector2(0.49, 0.43), Vector2(0.56, 0.32), Vector2(0.56, -0.1),
]

var _id := ""
var _points: Array = []
var _pos := PackedVector3Array()
var _right := PackedVector3Array()
var _count := 0
var _h := PackedFloat32Array()     # height of the centre line per slice (physics floor)
var _bank := PackedFloat32Array()  # tan(bank angle) per slice: + = left side higher
var _curv := PackedFloat32Array()  # smoothed signed curvature per slice, + = bends right
var _ramp_from := -1               # slices of the jump ramp (striped)
var _ramp_to := -1
var _land_to := -1                 # last slice of the landing slope
var _leg_foot := 0.0               # how far down the legs of decks go (into water, on the beach)
var _jump_style := "stripes"       # or "cushion": the whole jump is a sofa cushion
var _style_of := PackedInt32Array()  # zone style per slice, index into _styles
var _styles: Array[Dictionary] = []
var _fork := {}                    # the side lane, if the track has one (see Track.forks)
var _fork_side := 0.0
var _lane_w := 0.0
var _fork_c := PackedFloat32Array()  # lane centre offset from the line per slice (0 = no lane)
var _barrier_normals: Array[Vector2] = []
var _gaps: Array = []                 # barrier gaps ("gaps" in the track's config)
var _deck := PackedByteArray()        # 1 = a wooden deck on legs here (raised, no embankment)
var _base := PackedFloat32Array()     # height of the line from "point_heights" (0 without)
var _mat := -1                        # what the next faces are made of (MAT_...); -1 = the road's own
var _uv_across := Vector2(NAN, NAN)   # UV.x of the next ribbon's two edges; NAN = metres from the line
var _far := 40                        # slices: FAR_ALONG
## Layout faults found while building (also counted by TrackNature): the build then fails.
var _problems := 0

func _process(_delta: float) -> bool:
	# "-- --track=<id>" builds one track; without it, all of them.
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--track="):
			only = arg.substr(8)
	var err := OK
	for cfg: Dictionary in TRACKS:
		if only == "" or only == cfg["id"]:
			var e := _build(cfg)
			if e != OK:
				err = e
	quit(0 if err == OK else 1)
	return true

func _build(cfg: Dictionary) -> Error:
	_id = cfg["id"]
	_problems = 0
	_points = cfg["points"]
	_gaps = cfg.get("gaps", [])
	_leg_foot = cfg.get("leg_foot", ROAD_Y - 0.03)
	_pos = PackedVector3Array()
	_right = PackedVector3Array()
	# --- The line ---
	var curve := Curve3D.new()
	curve.bake_interval = 0.2
	var n := _points.size()
	# "point_heights": one height per point (a spiral, a sofa); the road climbs smoothly between them.
	var ph: Array = cfg.get("point_heights", [])
	if not ph.is_empty() and ph.size() != n:
		push_error("point_heights needs one height per point (%d, not %d)." % [n, ph.size()])
		return ERR_INVALID_DATA
	var lift := func(k: int) -> float: return 0.0 if ph.is_empty() else float(ph[posmod(k, n)])
	for i in n + 1:
		var p: Vector2 = _points[i % n]
		var prev: Vector2 = _points[(i - 1 + n) % n]
		var next: Vector2 = _points[(i + 1) % n]
		var handle := (next - prev) / 6.0
		var hy: float = (float(lift.call(i + 1)) - float(lift.call(i - 1))) / 6.0
		curve.add_point(Vector3(p.x, lift.call(i), p.y), Vector3(-handle.x, -hy, -handle.y), Vector3(handle.x, hy, handle.y))
	var length := curve.get_baked_length()
	if cfg.get("print_points", false):
		# Metres along the lap of every point, to place stars, zones and things by point.
		var where := PackedStringArray()
		for k in n:
			var p: Vector2 = _points[k]
			where.append("%d:%.0f" % [k, curve.get_closest_offset(Vector3(p.x, lift.call(k), p.y))])
		print("%s points at s: %s" % [cfg["id"], " ".join(where)])
	_count = int(round(length / STEP))
	_pos.resize(_count)
	_right.resize(_count)
	_base = PackedFloat32Array()
	_base.resize(_count)
	for i in _count:
		_pos[i] = curve.sample_baked(length * i / _count, true)
		_base[i] = _pos[i].y
		_pos[i].y = 0.0
	var min_radius := INF
	var tight_at := 0.0
	var cable: Dictionary = cfg.get("lift", {})
	var lift_from: float = cable.get("from", -1.0)
	var lift_to: float = cable.get("to", -1.0)
	for i in _count:
		var a := _pos[(i - 1 + _count) % _count]
		var b := _pos[(i + 1) % _count]
		var dir := (b - a).normalized()
		_right[i] = dir.cross(Vector3.UP).normalized()
	for i in _count:
		var d0 := (_pos[i] - _pos[(i - 3 + _count) % _count]).normalized()
		var d1 := (_pos[(i + 3) % _count] - _pos[i]).normalized()
		var turn := absf(d0.signed_angle_to(d1, Vector3.UP))
		if lift_from > 0.0 and i * STEP > lift_from and i * STEP < lift_to:
			continue
		if turn > 0.0001 and 3.0 * STEP / turn < min_radius:
			min_radius = 3.0 * STEP / turn
			tight_at = i * STEP
	if min_radius < HALF_WIDTH + 1.5:
		push_error("A corner is tighter than the road is wide.")
		return ERR_INVALID_DATA
	print("%s line: length=%.1f m  slices=%d  tightest radius=%.1f m (at s %.0f)" % [_id, length, _count, min_radius, tight_at])

	_zones(cfg, length)
	_setup_fork(cfg, length)
	_profile(cfg, length)
	_far = int(FAR_ALONG / STEP)
	if not _check_gaps():
		return ERR_INVALID_DATA
	_find_decks()

	var root := Track.new()
	root.name = "Track"
	root.half_width = HALF_WIDTH
	if not _fork.is_empty():
		root.forks = [_fork]
	if cfg.has("looping"):
		root.loops = [cfg["looping"]]
	root.finish_s = cfg.get("finish", 0.0)

	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for p in _pos:
		lo = Vector3(minf(lo.x, p.x), 0, minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), 0, maxf(hi.z, p.z))
	var center := (lo + hi) * 0.5
	var size := hi - lo

	TrackBuildCommon.add_atmosphere(root, cfg["look"], center, size)
	TrackBuildCommon.add_ground_collider(root)
	_add_walls(root)
	_add_road(root)
	if cfg.has("room"):
		TrackRoom.add(root, self, cfg)
	elif cfg.get("world", "") == "xmas":
		LivingRoom.build(root, ROAD_Y - 0.03, [Color("efd9b4"), Color("d3a583")], [1, 2])
		TrackXmas.add(root, self, cfg)
		TrackXmasRoom.add(root, self, cfg)
	elif cfg.has("beach"):
		TrackBeach.add(root, self, cfg)
		_add_life(root, center, size)
	elif cfg.has("bath"):
		TrackBath.add(root, self, cfg)
	elif cfg.has("space"):
		TrackSpace.add(root, self, cfg)
		_add_life(root, center, size)
	elif cfg.has("alpine"):
		TrackAlpine.add(root, self, cfg)
	elif cfg.has("dino"):
		TrackDino.add(root, self, cfg)
		_add_life(root, center, size)
	else:
		_add_grass(root, center)
		TrackNature.add(root, self, cfg)
		TrackGarden.add(root, self, cfg)
		TrackPlay.add(root, self, cfg)
		TrackFair.add(root, self, cfg)
		TrackFarm.add(root, self, cfg)
		_add_trees(root, lo, hi, cfg.get("trees", {}), cfg.get("bare", []) + TrackFair.no_trees(cfg) + TrackFarm.no_trees(cfg))
		if not cfg.has("farm"):  # hay stands there
			_add_world_marks(root, cfg, length)  # brick towers on a side lane's island
		_add_life(root, center, size)
	_add_gate(root, 0, "Gate")
	if cfg.has("finish"):
		_add_gate(root, int(round(float(cfg["finish"]) / STEP)), "FinishGate")
	_add_moment(root, cfg)

	# The racing line follows the hills: one point every 3 m on the floor's centre line.
	var line := Curve3D.new()
	line.bake_interval = 0.2
	# Smooth handles (like the original line), so curvature has no spikes at the points.
	var picks: Array[int] = []
	for i in range(0, _count, 4):
		picks.append(i)
	var m := picks.size()
	for j in m + 1:
		var p := _pos[picks[j % m]]
		var handle := (_pos[picks[(j + 1) % m]] - _pos[picks[(j - 1 + m) % m]]) / 6.0
		line.add_point(p, -handle, handle)
	curve = line
	_add_floor(root)

	var path := Path3D.new()
	path.name = "RacingLine"
	path.curve = curve
	root.add_child(path)
	path.owner = root
	var star_count := TrackBuildCommon.add_stars(root, curve, cfg["stars"])
	var pad_count := TrackBuildCommon.add_pads(root, curve, cfg["pads"], ROAD_Y, _bank_at_s)

	var err := TrackBuildCommon.save_scene(root, _id)
	if err == OK:
		err = TrackBuildCommon.write_track_def(_id, cfg["name"], cfg["sort"], curve, cfg["laps"], cfg.get("finish", 0.0))
	print("track written: res://scenes/tracks/%s.tscn  stars=%d  pads=%d  err=%d" % [_id, star_count, pad_count, err])
	root.free()
	if err == OK and _problems > 0:
		print("%s: %d layout fault(s), see the errors above." % [_id, _problems])
		err = ERR_INVALID_DATA
	return err

# --- Height, banking ------------------------------------------------------------------------

## Fills the heights (hills, jump) and banking of every slice and lifts the centre line.
func _profile(cfg: Dictionary, length: float) -> void:
	_h.resize(_count)
	_bank.resize(_count)
	_curv.resize(_count)
	var raw := PackedFloat32Array()
	raw.resize(_count)
	for i in _count:
		var d0 := _pos[i] - _pos[(i - 3 + _count) % _count]
		var d1 := _pos[(i + 3) % _count] - _pos[i]
		d0.y = 0.0
		d1.y = 0.0
		raw[i] = d0.normalized().signed_angle_to(d1.normalized(), Vector3.DOWN) / (3.0 * STEP)
	for i in _count:
		var sum := 0.0
		for k in range(-BANK_SMOOTH, BANK_SMOOTH + 1):
			sum += raw[(i + k + _count) % _count]
		_curv[i] = sum / (2 * BANK_SMOOTH + 1)
	var lip: float = cfg.get("jump", -1000.0)
	var jump_h: float = cfg.get("jump_height", JUMP_HEIGHT)
	var jump_fall := JUMP_FALL * maxf(1.0, jump_h / JUMP_HEIGHT)  # a higher jump lands on a longer slope
	var more: Array = cfg.get("more_jumps", [])  # [[s of the lip, height], ...] beside the first one
	_jump_style = cfg.get("jump_style", "stripes")
	_ramp_from = -1
	_ramp_to = -1
	_land_to = -1
	for i in _count:
		var s := length * i / _count
		var h := _base[i]
		for hill: Array in cfg.get("hills", []):
			var s0: float = hill[0]
			var s1: float = hill[1]
			if s >= s0 and s <= s1:
				if hill.size() > 3:
					# A flat top, climbing over `ramp` metres at each end (a fifth number: another way down).
					var ramp: float = hill[3]
					var up := clampf((s - s0) / ramp, 0.0, 1.0)
					var down := clampf((s1 - s) / (float(hill[4]) if hill.size() > 4 else ramp), 0.0, 1.0)
					h += float(hill[2]) * 0.5 * (1.0 - cos(PI * minf(up, down)))
				else:
					h += float(hill[2]) * 0.5 * (1.0 - cos(TAU * (s - s0) / (s1 - s0)))
		if s >= lip - JUMP_RISE and s <= lip:
			var u := (s - (lip - JUMP_RISE)) / JUMP_RISE
			h += jump_h * u * u
			if _ramp_from < 0:
				_ramp_from = i
			_ramp_to = i
		elif s > lip and s <= lip + jump_fall:
			var u := (s - lip) / jump_fall
			h += jump_h * (1.0 - u) * (1.0 - u)
			_land_to = i
		var by_a_jump := s > lip - JUMP_RISE - 8.0 and s < lip + jump_fall + 4.0
		for other: Array in more:
			var at: float = other[0]
			var high: float = other[1]
			var fall := JUMP_FALL * maxf(1.0, high / JUMP_HEIGHT)
			if s >= at - JUMP_RISE and s <= at:
				h += high * pow((s - at + JUMP_RISE) / JUMP_RISE, 2.0)
			elif s > at and s <= at + fall:
				h += high * pow(1.0 - (s - at) / fall, 2.0)
			by_a_jump = by_a_jump or (s > at - JUMP_RISE - 8.0 and s < at + fall + 4.0)
		if h > _base[i] and _fork_c.size() > 0 and _fork_c[i] > 0.0:
			push_error("A hill or jump runs into the side lane (keep the fork on flat road).")
			_problems += 1
		# No banking on the start straight (grid, gate), on the jump and around a fork.
		var calm := s < 12.0 or s > length - 32.0 or by_a_jump
		if not _fork.is_empty() and s > float(_fork["from"]) - 12.0 and s < float(_fork["to"]) + 12.0:
			calm = true
		if _st(i).get("flat", false):
			calm = true  # a spiral: every turn exactly one rise higher than the one below
		var angle := 0.0 if calm else clampf(_curv[i] * BANK_PER_CURVATURE, -MAX_BANK, MAX_BANK)
		_bank[i] = tan(angle)
		_h[i] = h
	# Ease the bank in and out once more, then lift the road so its low edge never dips
	# under the flat ground.
	var eased := PackedFloat32Array()
	eased.resize(_count)
	for i in _count:
		var sum := 0.0
		for k in range(-BANK_SMOOTH, BANK_SMOOTH + 1):
			sum += _bank[(i + k + _count) % _count]
		eased[i] = sum / (2 * BANK_SMOOTH + 1)
	_bank = eased
	var top := 0.0
	for i in _count:
		_h[i] += (HALF_WIDTH + 0.6) * absf(_bank[i])
		_pos[i].y = _h[i]
		top = maxf(top, _h[i])
	print("%s profile: highest point %.1f m, steepest bank %.1f°" % [_id, top, rad_to_deg(atan(_max_abs(_bank)))])

static func _max_abs(values: PackedFloat32Array) -> float:
	var m := 0.0
	for v in values:
		m = maxf(m, absf(v))
	return m

# --- Zones and the side lane ---------------------------------------------------------------

## Which road style every slice gets ("zones" in the track's config).
func _zones(cfg: Dictionary, length: float) -> void:
	var zones: Array = cfg.get("zones", [[0.0, "rennbahn"]])
	_styles.clear()
	var index_of := {}
	for zone: Array in zones:
		if not index_of.has(zone[1]):
			index_of[zone[1]] = _styles.size()
			_styles.append(STYLES[zone[1]])
	_style_of.resize(_count)
	for i in _count:
		var s := length * i / _count
		var pick := 0
		for zone: Array in zones:
			if s >= float(zone[0]):
				pick = index_of[zone[1]]
		_style_of[i] = pick

func _st(i: int) -> Dictionary:
	return _styles[_style_of[posmod(i, _count)]]

func _setup_fork(cfg: Dictionary, length: float) -> void:
	_fork = {}
	_fork_c = PackedFloat32Array()
	if not cfg.has("fork"):
		return
	var f: Dictionary = cfg["fork"]
	_fork = {"from": float(f["from"]), "to": float(f["to"]), "side": float(f["side"]),
		"offset": float(f["offset"]), "lane": float(f["lane"]), "ease": float(f["ease"])}
	_fork_side = _fork["side"]
	_lane_w = _fork["lane"]
	_fork_c.resize(_count)
	var tightest := INF
	for i in _count:
		_fork_c[i] = Track.fork_offset(_fork, length * i / _count)
	# The lane is on the inside or outside of the corners it runs along: check its radius.
	for i in _count:
		if _fork_c[i] <= 0.0:
			continue
		var a := _lane_point(i - 3)
		var b := _lane_point(i)
		var c := _lane_point(i + 3)
		var turn := absf((b - a).signed_angle_to(c - b, Vector3.UP))
		if turn > 0.0001:
			tightest = minf(tightest, (b - a).length() / turn * 2.0)
	print("%s side lane: %.0f-%.0f m, %.1f m out, tightest radius %.1f m" % [_id, _fork["from"], _fork["to"], _fork["offset"], tightest])
	if tightest < _lane_w + 1.5:
		push_error("The side lane bends tighter than it is wide.")
		_problems += 1

## The lift's part of the line: no road, walls or floor there.
func _lift(i: int) -> bool:
	return _st(i).get("lift", false)

func _lane_c(i: int) -> float:
	return _fork_c[posmod(i, _count)] if not _fork_c.is_empty() else 0.0

## The side lane's outer wall (fork side, metres from the line; HALF_WIDTH where there is none).
func _lane_outer(i: int) -> float:
	return maxf(HALF_WIDTH, _lane_c(i) + _lane_w)

func _has_island(i: int) -> bool:
	return _lane_c(i) - _lane_w > HALF_WIDTH + Track.ISLAND_GAP

func _fork_open(i: int) -> bool:
	return _lane_c(i) + _lane_w > HALF_WIDTH + 0.001

func _lane_point(i: int) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * (_fork_side * _lane_c(k))

## True if a thing of radius r at p stays clear of the road, the side lane and the barriers.
func _is_clear(p: Vector3, r: float) -> bool:
	if _distance_to_line(p) < HALF_WIDTH + 1.2 + r:
		return false
	for i in range(0, _count, 2):
		if _lane_c(i) > 0.0:
			var q := _lane_point(i)
			if Vector2(p.x - q.x, p.z - q.z).length() < _lane_w + 1.2 + r:
				return false
	return true

## Living-room landmarks that hang on the road: a brick arch where the play corner starts and
## brick towers on the side lane's island.
func _add_world_marks(root: Node3D, cfg: Dictionary, length: float) -> void:
	if cfg.has("arch"):
		var i := posmod(int(round(float(cfg["arch"]) / length * _count)), _count)
		LivingRoom.brick_arch(root, _pos[i] + Vector3(0, ROAD_Y - 0.03, 0), _right[i], HALF_WIDTH + 1.6)
	if _fork.is_empty():
		return
	var first := -1
	var last := -1
	for i in _count:
		if _has_island(i) and _lane_c(i) - _lane_w - HALF_WIDTH > 2.9:
			if first < 0:
				first = i
			last = i
	if first < 0:
		return
	var towers := 3
	for t in towers:
		var i := first + int((last - first) * (t + 0.5) / towers)
		var mid := _fork_side * (HALF_WIDTH + _lane_c(i) - _lane_w) * 0.5
		var tangent := (_pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count])
		tangent.y = 0.0
		LivingRoom.brick_tower(root, _pos[i] + _right[i] * mid + Vector3(0, ROAD_Y + 0.27, 0), tangent.normalized(), 3 + t % 2 * 2, t)

## How far the fans' stand (28 x 5 metres, long side along `tangent`) is from the middle of the road.
func _stand_gap(spot: Vector3, tangent: Vector3) -> float:
	var gap := INF
	for p in _pos:
		var d := Vector2(p.x - spot.x, p.z - spot.z)
		var along := maxf(absf(d.x * tangent.x + d.y * tangent.z) - 14.0, 0.0)
		var off := maxf(absf(d.y * tangent.x - d.x * tangent.z) - 2.5, 0.0)
		gap = minf(gap, Vector2(along, off).length())
	return gap

## Outdoors: a stand of cheering fans just before the start line (on whichever side has
## room) and the Duplo plane circling the track high up.
func _add_life(root: Node3D, center: Vector3, size: Vector3) -> void:
	var i := posmod(_count - int(14.0 / STEP), _count)
	var sides: Array[float] = [1.0, -1.0]
	if _leg_foot < -1.0:
		sides.reverse()  # on the beach the right side belongs to the waves
	for side in sides:
		var spot := _pos[i] + _right[i] * side * (HALF_WIDTH + 4.6)
		spot.y = ROAD_Y - 0.03
		if not _is_clear(spot, 1.6):
			continue
		var tangent := _pos[(i + 1) % _count] - _pos[i]
		tangent = Vector3(tangent.x, 0, tangent.z).normalized()
		# On the inside of a bend its corners would stand on the road: a little further out then.
		while _stand_gap(spot, tangent) < HALF_WIDTH + 0.9:
			spot += _right[i] * side * 0.25
		# The stand's long side runs along the road; its fans face the road.
		var yaw := atan2(-side * tangent.z, side * tangent.x)
		LivingRoom.outdoor_life(root, spot, yaw, Vector3(center.x, 0, center.z), maxf(size.x, size.z) * 0.4)
		return
	push_warning("No room for the fans at the start of %s." % _id)

## Bank (as tan) at a distance along the line, for placing turbo arrows flat on the road.
func _bank_at_s(s: float) -> float:
	var length := _count * STEP
	return _bank[posmod(int(round(s / length * _count)), _count)]

# --- Geometry helpers ----------------------------------------------------------------------

## A point of road slice i: `d` metres to the right of the centre line, `h` metres above the road.
## Follows the slice's height and bank.
func _at(i: int, d: float, h: float) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * d + Vector3(0, ROAD_Y + h - d * _bank[k], 0)

## A surface normal of slice i from a cross-section normal (sideways part, upward part).
func _normal(i: int, sideways: float, up: float) -> Vector3:
	var k := posmod(i, _count)
	return (_right[k] * (sideways + up * _bank[k]) + Vector3.UP * up).normalized()

func _quad(st: SurfaceTool, v: Array[Vector3], normals: Array[Vector3], color: Color, uv: Array[Vector2] = [], mat := -1) -> void:
	# Godot shows the side where the corners run clockwise. Flip the order if the face would
	# otherwise point away from its normals.
	var facing := (v[2] - v[0]).cross(v[1] - v[0])
	var order := [0, 1, 2, 0, 2, 3]
	if facing.dot(normals[0] + normals[1] + normals[2]) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	if uv.is_empty():
		uv = [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k: int in order:
		st.set_color(color)
		st.set_normal(normals[k])
		st.set_uv(uv[k])
		st.set_uv2(Vector2(mat if mat >= 0 else maxi(_mat, 0), 0.0))
		st.add_vertex(v[k])

## One ribbon along the whole track between two cross-section points.
## `color_at` picks the colour for slice i; returning a transparent colour skips the slice.
func _ribbon(st: SurfaceTool, d0: float, h0: float, n0: Vector2, d1: float, h1: float, n1: Vector2, color_at: Callable) -> void:
	_ribbon_v(st, func(_i: int) -> float: return d0, h0, n0, func(_i: int) -> float: return d1, h1, n1, color_at)

## The same with sideways offsets that change along the track: `d0`/`d1` give the offset at slice i.
func _ribbon_v(st: SurfaceTool, d0: Callable, h0: float, n0: Vector2, d1: Callable, h1: float, n1: Vector2, color_at: Callable) -> void:
	for i in _count:
		var color: Color = color_at.call(i)
		if color.a < 0.5:
			continue
		var a0: float = d0.call(i)
		var a1: float = d1.call(i)
		var b0: float = d0.call(i + 1)
		var b1: float = d1.call(i + 1)
		var v: Array[Vector3] = [_at(i, a0, h0), _at(i, a1, h1), _at(i + 1, b1, h1), _at(i + 1, b0, h0)]
		var normals: Array[Vector3] = [_normal(i, n0.x, n0.y), _normal(i, n1.x, n1.y), _normal(i + 1, n1.x, n1.y), _normal(i + 1, n0.x, n0.y)]
		var u0 := a0 if is_nan(_uv_across.x) else _uv_across.x
		var u1 := a1 if is_nan(_uv_across.y) else _uv_across.y
		var w0 := b0 if is_nan(_uv_across.x) else _uv_across.x
		var w1 := b1 if is_nan(_uv_across.y) else _uv_across.y
		_quad(st, v, normals, color, [Vector2(u0, i * STEP), Vector2(u1, i * STEP), Vector2(w1, (i + 1) * STEP), Vector2(w0, (i + 1) * STEP)],
			_style_mat(i))

## What the ribbon being drawn is made of at slice i: a style can bring its own barrier and deck.
func _style_mat(i: int) -> int:
	if _mat == MAT_BARRIER:
		return _st(i).get("barrier_mat", MAT_BARRIER)
	if _mat == MAT_DECK:
		return _st(i).get("deck_mat", MAT_DECK)
	return _mat if _mat >= 0 else _road_mat(i)

## What the road is made of at slice i.
func _road_mat(i: int) -> int:
	return MAT_FABRIC if _on_cushion(i) else int(_st(i).get("mat", 0))

## A rounded barrier on one side: its wall face is `base` metres (at slice i) from the line.
func _barrier(st: SurfaceTool, side: float, base: Callable, color_at: Callable) -> void:
	_mat = MAT_BARRIER
	for k in BARRIER.size() - 1:
		_uv_across = Vector2(k, k + 1) / (BARRIER.size() - 1.0)
		var p0 := BARRIER[k]
		var p1 := BARRIER[k + 1]
		_ribbon_v(st, func(i: int) -> float: return side * (float(base.call(i)) + p0.x), p0.y,
			Vector2(side * _barrier_normals[k].x, _barrier_normals[k].y),
			func(i: int) -> float: return side * (float(base.call(i)) + p1.x), p1.y,
			Vector2(side * _barrier_normals[k + 1].x, _barrier_normals[k + 1].y), color_at)
	_mat = -1
	_uv_across = Vector2(NAN, NAN)

# --- Road, kerbs, barriers -----------------------------------------------------------------

func _on_cushion(i: int) -> bool:
	return _jump_style == "cushion" and _ramp_from >= 0 and i >= _ramp_from and i <= _land_to

## Slices whose floor is built by the track's own things (seesaw plank, bridge boards).
func _open(i: int) -> bool:
	return _st(i).get("open", false)

## "gaps": [[from, to, side], ...] where the barrier is left out (a tube slide's mouth).
func _gap(i: int, side: float) -> bool:
	if _st(i).get("bare_edge", false):
		return true
	for gap: Array in _gaps:
		var s := posmod(i, _count) * STEP
		if side == float(gap[2]) and s >= float(gap[0]) and s <= float(gap[1]):
			return true
	return false

func _road_color(i: int) -> Color:
	if _open(i) or _lift(i):
		return Color.TRANSPARENT
	if _on_cushion(i):
		return C_CUSHION if (i >> 2) % 3 != 0 else C_CUSHION.darkened(0.14)  # quilted
	if _jump_style == "stripes" and _ramp_from >= 0 and i >= _ramp_from and i <= _ramp_to:
		return C_RAMP if (i >> 1) % 2 == 0 else C_BLACK
	return _st(i)["road"]

func _kerb_color(i: int) -> Color:
	if _open(i) or _lift(i):
		return Color.TRANSPARENT
	if _on_cushion(i):
		return C_PIPING if (i >> 1) % 2 == 0 else C_CUSHION.lightened(0.25)
	return _st(i)["kerb_a"] if (i >> 1) % 2 == 0 else _st(i)["kerb_b"]

func _barrier_color(i: int) -> Color:
	if _lift(i):
		return Color.TRANSPARENT
	return C_PIPING if _on_cushion(i) else _st(i)["barrier"]

func _add_road(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector2(0, 1)
	_ribbon(st, -ASPHALT, 0.0, up, ASPHALT, 0.0, up, _road_color)
	# Edge lines and a dashed centre line.
	_mat = MAT_LINE
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * (ASPHALT - 0.3), 0.012, up, side * (ASPHALT - 0.14), 0.012, up,
			func(i: int) -> Color: return Color.TRANSPARENT if _open(i) else (C_PIPING if _on_cushion(i) else _st(i)["line"]))
	_ribbon(st, -0.07, 0.012, up, 0.07, 0.012, up,
		func(i: int) -> Color: return _st(i)["line"] if (i >> 2) % 2 == 0 and not _on_cushion(i) and not _open(i) else Color.TRANSPARENT)
	# Kerbs, slightly raised toward the barrier.
	_mat = MAT_KERB
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * ASPHALT, 0.01, up, side * HALF_WIDTH, 0.05, up, _kerb_color)
	# Chequered start line: two rows of squares across the asphalt.
	_mat = MAT_LINE
	var squares := int(round(2.0 * ASPHALT / STEP))
	for row in 2:
		for col in squares:
			var d0 := -ASPHALT + col * STEP
			var color := C_KERB_WHITE if (row + col) % 2 == 0 else C_BLACK
			var v: Array[Vector3] = [_at(row - 1, d0, 0.016), _at(row - 1, d0 + STEP, 0.016), _at(row, d0 + STEP, 0.016), _at(row, d0, 0.016)]
			var normals: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
			_quad(st, v, normals, color, [Vector2(d0, row * STEP), Vector2(d0 + STEP, row * STEP), Vector2(d0 + STEP, (row + 1) * STEP), Vector2(d0, (row + 1) * STEP)])
	_mat = -1
	# Rounded barriers on both sides; on a fork's side the barrier runs along the lane's outside.
	var seg_normals: Array[Vector2] = []
	for k in BARRIER.size() - 1:
		var d := BARRIER[k + 1] - BARRIER[k]
		seg_normals.append(Vector2(-d.y, d.x).normalized())
	_barrier_normals.clear()
	for k in BARRIER.size():
		var a := seg_normals[maxi(k - 1, 0)]
		var b := seg_normals[mini(k, seg_normals.size() - 1)]
		_barrier_normals.append((a + b).normalized())
	for side: float in [-1.0, 1.0]:
		if not _fork.is_empty() and side == _fork_side:
			_barrier(st, side, _lane_outer, _barrier_color)
		else:
			_barrier(st, side, func(_i: int) -> float: return HALF_WIDTH,
				func(i: int) -> Color: return Color.TRANSPARENT if _gap(i, side) else _barrier_color(i))
	if not _fork.is_empty():
		_add_lane(st)
	# A bench's slats: dark gaps along the road.
	_mat = MAT_LINE
	for d: float in [-2.25, -0.75, 0.75, 2.25]:
		_ribbon(st, d - 0.05, 0.008, up, d + 0.05, 0.008, up,
			func(i: int) -> Color: return _st(i).get("slats", Color.TRANSPARENT))
	_mat = -1
	_add_skirts(st)
	_add_decks(st)
	_add_chevrons(st)
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	st.set_material(material)
	var mesh := st.commit()
	var mesh_path := "res://scenes/tracks/%s_road.res" % _id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/tracks"))
	ResourceSaver.save(mesh, mesh_path)
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = load(mesh_path)
	root.add_child(road)
	road.owner = root
	print("road mesh: %d vertices" % mesh.surface_get_array_len(0))

## The side lane's road, its kerbs and the island with its two barriers.
func _add_lane(st: SurfaceTool) -> void:
	var sd := _fork_side
	var up := Vector2(0, 1)
	var kerb := HALF_WIDTH - ASPHALT
	var inner := func(i: int) -> float: return sd * (_lane_c(i) - _lane_w + kerb if _has_island(i) else HALF_WIDTH)
	var outer := func(i: int) -> float: return sd * (_lane_c(i) + _lane_w - kerb)
	var open := func(i: int) -> bool: return _lane_c(i) + _lane_w - kerb > HALF_WIDTH + 0.05 and _lane_c(i + 1) + _lane_w - kerb > HALF_WIDTH + 0.05
	if int(_st(0).get("mat", 0)) == MAT_FIELD_TRACK:
		_uv_across = Vector2(-2.3, 2.3)  # wheel tracks and weeds measured from the lane's own middle
	_ribbon_v(st, inner, 0.0, up, outer, 0.0, up,
		func(i: int) -> Color: return _road_color(i) if open.call(i) else Color.TRANSPARENT)
	_uv_across = Vector2(NAN, NAN)
	# A dashed middle line, so the lane reads as a road of its own.
	_mat = MAT_LINE
	_ribbon_v(st, func(i: int) -> float: return sd * _lane_c(i) - 0.07, 0.012, up,
		func(i: int) -> float: return sd * _lane_c(i) + 0.07, 0.012, up,
		func(i: int) -> Color: return _st(i)["line"] if _has_island(i) and (i >> 2) % 2 == 0 else Color.TRANSPARENT)
	# Kerb on the outside of the lane, and on the island side.
	_mat = MAT_KERB
	_ribbon_v(st, outer, 0.01, up, func(i: int) -> float: return sd * (_lane_c(i) + _lane_w), 0.05, up,
		func(i: int) -> Color: return _kerb_color(i) if open.call(i) else Color.TRANSPARENT)
	var island := func(i: int) -> bool: return _has_island(i) and _has_island(i + 1)
	_ribbon_v(st, func(i: int) -> float: return sd * (_lane_c(i) - _lane_w), 0.05, up, inner, 0.01, up,
		func(i: int) -> Color: return _kerb_color(i) if island.call(i) else Color.TRANSPARENT)
	# The island: a barrier facing the road, one facing the lane, a raised lawn between them.
	var island_color := func(i: int) -> Color: return _barrier_color(i) if island.call(i) else Color.TRANSPARENT
	_barrier(st, sd, func(_i: int) -> float: return HALF_WIDTH, island_color)
	_barrier(st, -sd, func(i: int) -> float: return -(_lane_c(i) - _lane_w), island_color)
	_mat = MAT_BANK
	var back := BARRIER[BARRIER.size() - 2].x
	_ribbon_v(st, func(_i: int) -> float: return sd * (HALF_WIDTH + back), 0.3, up,
		func(i: int) -> float: return sd * maxf(HALF_WIDTH + back, _lane_c(i) - _lane_w - back), 0.3, up,
		func(i: int) -> Color: return C_ISLAND if island.call(i) else Color.TRANSPARENT)
	_mat = -1

## Grass embankments from the barriers down to the lawn wherever the road is raised.
func _add_skirts(st: SurfaceTool) -> void:
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	for side: float in [-1.0, 1.0]:
		for i in _count:
			if _deck[i] or _deck[(i + 1) % _count] or _lift(i):
				continue  # a deck on legs instead (see _add_decks)
			var a := _at(i, side * edge, -0.1)
			var b := _at(i + 1, side * edge, -0.1)
			if _st(i).get("block", false):
				# A solid block (the sofa): straight sides down to the floor.
				if a.y - (ROAD_Y - 0.03) < 0.05 and b.y - (ROAD_Y - 0.03) < 0.05:
					continue
				var side_n := _right[posmod(i, _count)] * side
				_quad(st, [a, Vector3(a.x, ROAD_Y - 0.03, a.z), Vector3(b.x, ROAD_Y - 0.03, b.z), b],
					[side_n, side_n, side_n, side_n], _st(i)["skirt"],
					[Vector2(0, i * STEP), Vector2(1, i * STEP), Vector2(1, (i + 1) * STEP), Vector2(0, (i + 1) * STEP)], int(_st(i).get("skirt_mat", MAT_FABRIC_SIDE)))
				continue
			var rise_a := a.y - (ROAD_Y - 0.03)
			var rise_b := b.y - (ROAD_Y - 0.03)
			if rise_a < 0.05 and rise_b < 0.05:
				continue
			var ka := posmod(i, _count)
			var kb := posmod(i + 1, _count)
			var a_low := Vector3(_pos[ka].x, ROAD_Y - 0.03, _pos[ka].z) + _right[ka] * side * (edge + maxf(rise_a, 0.0) * SKIRT_SLOPE)
			var b_low := Vector3(_pos[kb].x, ROAD_Y - 0.03, _pos[kb].z) + _right[kb] * side * (edge + maxf(rise_b, 0.0) * SKIRT_SLOPE)
			var n := (_right[ka] * side + Vector3.UP * SKIRT_SLOPE).normalized()
			var v: Array[Vector3] = [a, a_low, b_low, b]
			var normals: Array[Vector3] = [n, n, n, n]
			var lawn: bool = _st(i)["skirt"] == C_GRASS and not _on_cushion(i)
			var out_mat := MAT_BANK if lawn else (MAT_FABRIC_SIDE if _on_cushion(i) else int(_st(i).get("skirt_mat", MAT_PLAIN)))
			_quad(st, v, normals, C_CUSHION if _on_cushion(i) else _st(i)["skirt"],
				[Vector2(0, i * STEP), Vector2(1, i * STEP), Vector2(1, (i + 1) * STEP), Vector2(0, (i + 1) * STEP)], out_mat)

## Red boards with white arrows on the outside of tight corners, pointing the way.
func _add_chevrons(st: SurfaceTool) -> void:
	var last := -100
	var boards := 0
	_mat = MAT_SIGN
	for i in _count:
		if absf(_curv[i]) < CHEVRON_CURVATURE or i - last < 8 or _deck[i] and not _st(i).get("solid", false) or _lift(i):
			continue
		if _fork_open(i) and -signf(_curv[i]) == _fork_side:
			continue
		last = i
		boards += 1
		var out := -signf(_curv[i])  # right bend: the outside is the left side
		var center := _at(i, out * (HALF_WIDTH + 1.1), 1.05)
		var tangent := (_pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count])
		tangent.y = 0.0
		tangent = tangent.normalized()
		var inward := -_right[i] * out
		var n := (-tangent * 0.8 + inward * 0.6).normalized()  # faces karts coming into the corner
		var across := Vector3.UP.cross(n).normalized()
		if across.dot(inward) < 0.0:
			across = -across  # arrows point toward the inside of the corner
		var normals: Array[Vector3] = [n, n, n, n]
		var corner := func(u: float, v: float, lift: float) -> Vector3:
			return center + across * u + Vector3.UP * v + n * lift
		_quad(st, [corner.call(-0.75, -0.45, 0.0), corner.call(0.75, -0.45, 0.0), corner.call(0.75, 0.45, 0.0), corner.call(-0.75, 0.45, 0.0)], normals, C_KERB_RED)
		for u0: float in [-0.5, -0.05]:
			_quad(st, [corner.call(u0, -0.35, 0.02), corner.call(u0 + 0.16, -0.35, 0.02), corner.call(u0 + 0.46, 0.0, 0.02), corner.call(u0 + 0.3, 0.0, 0.02)], normals, C_KERB_WHITE)
			_quad(st, [corner.call(u0 + 0.3, 0.0, 0.02), corner.call(u0 + 0.46, 0.0, 0.02), corner.call(u0 + 0.16, 0.35, 0.02), corner.call(u0, 0.35, 0.02)], normals, C_KERB_WHITE)
		# Post down to the ground.
		var foot := Vector3(center.x, ROAD_Y - 0.03, center.z)
		_quad(st, [foot - across * 0.06, foot + across * 0.06, center + across * 0.06 - Vector3.UP * 0.45, center - across * 0.06 - Vector3.UP * 0.45], normals, C_BLACK)
	_mat = -1
	print("arrow boards: %d" % boards)

## The floor the karts drive on along the road: follows hills, jump and banking. The flat
## ground collider stays under everything else.
func _add_floor(root: Node3D) -> void:
	var faces := PackedVector3Array()
	var w := HALF_WIDTH + 0.6
	for i in _count:
		if _lift(i):
			continue
		var left := Vector2(w, w)     # at this slice and the next
		var right := Vector2(w, w)
		if _raised_lane(i):
			var wide := Vector2(_lane_outer(i), _lane_outer(i + 1)) + Vector2(0.6, 0.6)
			if _fork_side < 0.0:
				left = wide
			else:
				right = wide
		var a := _at(i, -left.x, -ROAD_Y)
		var b := _at(i, right.x, -ROAD_Y)
		var c := _at(i + 1, right.y, -ROAD_Y)
		var d := _at(i + 1, -left.y, -ROAD_Y)
		# Wound so the top is the front face: the kart's ground ray ignores back faces.
		faces.append_array([a, c, b, a, d, c])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "RoadFloor"
	body.add_to_group(&"camera_ceiling", true)  # the chase camera ducks under a deck (ChaseCamera)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.owner = root
	collision.owner = root

## Is there a side lane here that does not lie on the flat ground?
func _raised_lane(i: int) -> bool:
	return not _fork.is_empty() and _deck[posmod(i, _count)] == 1 and maxf(_lane_outer(i), _lane_outer(i + 1)) > HALF_WIDTH + 0.01

func _wall_quad(faces: PackedVector3Array, i: int, da: float, db: float) -> void:
	var a_low := _at(i, da, -0.4)
	var a_high := _at(i, da, _wall_top(i, da))
	var b_low := _at(i + 1, db, -0.4)
	var b_high := _at(i + 1, db, _wall_top(i + 1, db))
	faces.append_array([a_low, a_high, b_high, a_low, b_high, b_low])

## Invisible walls the karts bounce off, at the wall face on both sides.
func _add_walls(root: Node3D) -> void:
	var faces := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var on_fork := not _fork.is_empty() and side == _fork_side
		for i in _count:
			if _lift(i):
				continue
			var da := _lane_outer(i) if on_fork else HALF_WIDTH
			var db := _lane_outer(i + 1) if on_fork else HALF_WIDTH
			_wall_quad(faces, i, side * da, side * db)
	if not _fork.is_empty():
		# The island: walls on both its sides and across its two ends.
		var sd := _fork_side
		for i in _count:
			if _has_island(i) and _has_island(i + 1):
				_wall_quad(faces, i, sd * HALF_WIDTH, sd * HALF_WIDTH)
				_wall_quad(faces, i, sd * (_lane_c(i) - _lane_w), sd * (_lane_c(i + 1) - _lane_w))
			if _has_island(i) != _has_island(i + 1):
				var k := i + 1 if _has_island(i + 1) else i
				var a := _at(k, sd * HALF_WIDTH, -0.4)
				var b := _at(k, sd * HALF_WIDTH, 3.2)
				var c := _at(k, sd * (_lane_c(k) - _lane_w), 3.2)
				var d := _at(k, sd * (_lane_c(k) - _lane_w), -0.4)
				faces.append_array([a, b, c, a, c, d])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "Walls"
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	material.bounce = 0.1
	body.physics_material_override = material
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.owner = root
	collision.owner = root

# --- Bridges -------------------------------------------------------------------------------

## Slices this far apart along the line (either way round) are different bits of road.
func _apart(i: int, j: int) -> bool:
	var g := absi(i - j) % _count
	return mini(g, _count - g) >= _far

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Two bits of road must keep apart, except where one crosses over the other high enough.
func _check_gaps() -> bool:
	var min_gap := INF
	var crossings := 0
	var where := Vector2i.ZERO
	for i in _count:
		for j in range(i + _far, _count):
			if not _apart(i, j):
				continue
			var flat := _flat(_pos[i], _pos[j])
			if absf(_h[i] - _h[j]) >= BRIDGE_CLEARANCE:
				if flat < 1.0:
					crossings += 1
				continue
			if flat < min_gap:
				min_gap = flat
				where = Vector2i(i, j)
	print("%s: closest pass %.1f m (s %.0f at %.1f m high and s %.0f at %.1f m), bridges %d" % [
		_id, min_gap, where.x * STEP, _h[where.x], where.y * STEP, _h[where.y], crossings])
	if min_gap < 2.0 * (HALF_WIDTH + 0.6) + 3.0:
		push_error("Two parts of the track are too close together (raise one at least %.1f m higher to make a bridge)." % BRIDGE_CLEARANCE)
		return false
	return true

## Which raised slices are decks: in a "deck" zone, or with road passing underneath near enough
## that an embankment would bury it.
func _find_decks() -> void:
	_deck.resize(_count)
	_deck.fill(0)
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	for i in _count:
		var rise := _h[i]
		if rise < 0.25 and not _st(i).get("float", false):
			continue
		if _st(i).get("deck", false):
			_deck[i] = 1
			continue
		var reach := edge + rise * SKIRT_SLOPE + HALF_WIDTH + 1.0
		for j in _count:
			if _apart(i, j) and _h[j] < _h[i] - 1.0 and _flat(_pos[i], _pos[j]) < reach:
				_deck[i] = 1
				break

## Height of the lowest road passing over the point p (slice i's road, d sideways), or INF.
func _road_over(i: int, p: Vector3, reach: float) -> float:
	var k := posmod(i, _count)
	var best := INF
	for j in _count:
		if _apart(k, j) and _h[j] > _h[k] + 1.5 and _flat(p, _pos[j]) < reach:
			best = minf(best, _h[j])
	return best

## Is the road (another bit of it, lower) close under point p?
func _road_under(i: int, p: Vector3, reach: float) -> bool:
	var k := posmod(i, _count)
	for j in _count:
		if _apart(k, j) and _h[j] < _h[k] - 1.0 and _flat(p, _pos[j]) < reach:
			return true
	return false

## Top of the invisible wall at slice i, d sideways (metres above the road): low under a bridge,
## so it never reaches the karts driving over it.
func _wall_top(i: int, d: float) -> float:
	var k := posmod(i, _count)
	var over := _road_over(k, _at(k, d, 0.0), HALF_WIDTH + 1.6)
	if over == INF:
		return 3.2
	return minf(3.2, over - _h[k] - DECK_THICK - 0.4)

## Wooden decks: an underside, the edge boards and legs down to the lawn that keep off the road below.
func _add_decks(st: SurfaceTool) -> void:
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	var down := Vector2(0, -1)
	_mat = MAT_DECK
	var deck := func(i: int) -> bool: return _deck[posmod(i, _count)] == 1 and _deck[posmod(i + 1, _count)] == 1 and not _open(i)
	_ribbon(st, -edge, -DECK_THICK, down, edge, -DECK_THICK, down,
		func(i: int) -> Color: return _st(i).get("deck_color", C_DECK) if deck.call(i) else Color.TRANSPARENT)
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * edge, -0.1, Vector2(side, 0), side * edge, -DECK_THICK, Vector2(side, 0),
			func(i: int) -> Color: return (_st(i).get("deck_color", C_DECK) as Color).lightened(0.12) if deck.call(i) and not (_raised_lane(i) and side == _fork_side) else Color.TRANSPARENT)
	if not _fork.is_empty():
		var rim := func(i: int) -> float: return _fork_side * (_lane_outer(i) + edge - HALF_WIDTH)
		_ribbon_v(st, rim, -0.1, Vector2(_fork_side, 0), rim, -DECK_THICK, Vector2(_fork_side, 0),
			func(i: int) -> Color: return (_st(i).get("deck_color", C_DECK) as Color).lightened(0.12) if deck.call(i) and _raised_lane(i) else Color.TRANSPARENT)
	var legs := 0
	for i in range(0, _count, 4):
		if not deck.call(i) or not _st(i).get("legs", true):
			continue
		for side: float in [-1.0, 1.0]:
			var top := _at(i, side * (HALF_WIDTH - 0.2), -DECK_THICK)
			var foot := Vector3(top.x, _leg_foot, top.z)
			if top.y - (ROAD_Y - 0.03) < 0.3 or _road_under(i, top, HALF_WIDTH + 1.4):
				continue
			_leg(st, foot, top, i)
			legs += 1
	print("decks: %d slices, %d legs" % [_deck.count(1), legs])

func _leg(st: SurfaceTool, foot: Vector3, top: Vector3, i: int) -> void:
	var k := posmod(i, _count)
	var across := _right[k] * (DECK_LEG * 0.5)
	var along := _right[k].cross(Vector3.UP).normalized() * (DECK_LEG * 0.5)
	var corners: Array[Vector3] = [across + along, -across + along, -across - along, across - along]
	for c in 4:
		var a := corners[c]
		var b := corners[(c + 1) % 4]
		var n := (a + b).normalized()
		var normals: Array[Vector3] = [n, n, n, n]
		_quad(st, [foot + a, foot + b, top + b, top + a], normals, C_LEG)

# --- Scenery -------------------------------------------------------------------------------

func _distance_to_line(p: Vector3) -> float:
	var best := INF
	for q in _pos:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length_squared())
	return sqrt(best)

func _add_grass(root: Node3D, center: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000.0, 4000.0)  # reaches past the haze, so no edge is ever visible
	var material := StandardMaterial3D.new()
	material.albedo_color = C_GRASS
	material.roughness = 0.95
	plane.material = material
	var grass := MeshInstance3D.new()
	grass.name = "Grass"
	grass.mesh = plane
	grass.position = Vector3(center.x, ROAD_Y - 0.03, center.z)
	root.add_child(grass)
	grass.owner = root

## `opts` (a track's "trees"): "max" trees at most, only between "z" = [north, south], none
## within "clear" = [[Vector2(x, z), radius], ...], "pines": false for leafy trees only.
func _add_trees(root: Node3D, lo: Vector3, hi: Vector3, opts: Dictionary, bare: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261122
	var noise := FastNoiseLite.new()
	noise.seed = 99
	noise.frequency = 0.035
	var spots: Array[Vector3] = []
	for attempt in 12000:
		var p := Vector3(rng.randf_range(lo.x - 55.0, hi.x + 55.0), 0, rng.randf_range(lo.z - 55.0, hi.z + 55.0))
		var dist := _distance_to_line(p)
		if dist < TREE_CLEARANCE:
			continue
		if opts.has("z") and (p.z < float(opts["z"][0]) or p.z > float(opts["z"][1])):
			continue
		var blocked := false
		for spot: Array in opts.get("clear", []):
			var c: Vector2 = spot[0]
			if Vector2(p.x - c.x, p.z - c.y).length() < float(spot[1]):
				blocked = true
		if blocked or TrackNature.is_bare(bare, p.x, p.z, 4.0):
			continue
		# Woods in clumps, with clearings in between; thicker far from the road.
		var wooded := noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5
		if rng.randf() > wooded * (0.35 + minf(dist / 60.0, 0.65)):
			continue
		var crowded := false
		for q in spots:
			if p.distance_squared_to(q) < 3.4 * 3.4:
				crowded = true
				break
		if crowded:
			continue
		spots.append(p)
		if spots.size() >= int(opts.get("max", clampi(int(_count * STEP * 1.05), 300, 650))):
			break
	var kinds := [
		{"name": "Trees", "path": "res://assets/kenney_toy_car_kit/tree.glb", "min": 5.0, "max": 7.5},
		{"name": "Pines", "path": "res://assets/kenney_toy_car_kit/tree-pine.glb", "min": 6.0, "max": 9.5},
	]
	for k in kinds.size():
		var kind: Dictionary = kinds[k]
		var mine: Array[Transform3D] = []
		for i in spots.size():
			var leafy: bool = noise.get_noise_2d(spots[i].z * 2.0, spots[i].x * 2.0) > 0.0 or not opts.get("pines", true)
			if leafy == (k == 0):
				var s := rng.randf_range(kind["min"], kind["max"])
				mine.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)),
					Vector3(spots[i].x, ROAD_Y - 0.02, spots[i].z)))
		var node := Scatter.new()
		node.name = kind["name"]
		node.source_scene = load(kind["path"])
		node.placements = mine
		root.add_child(node)
		node.owner = root
		print("%s: %d" % [kind["name"], mine.size()])

func _add_gate(root: Node3D, i: int, title: String) -> void:
	var gate := (load("res://assets/kenney_toy_car_kit/gate-finish.glb") as PackedScene).instantiate() as Node3D
	gate.name = title
	# The gate spans the road and both barriers; its front faces the karts coming up to the line.
	var forward := _pos[(i + 1) % _count] - _pos[posmod(i - 1, _count)]
	var yaw := atan2(-forward.x, -forward.z)
	gate.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 6.6), _pos[i] + Vector3(0, ROAD_Y, 0))
	root.add_child(gate)
	gate.owner = root

# --- Signature moments ---------------------------------------------------------------------

## The track's one special thing (toy train bridge, caterpillar tunnel, pillow fort): see
## tools/track_moments.gd.
func _add_moment(root: Node3D, cfg: Dictionary) -> void:
	if not cfg.has("moment"):
		return
	var moment: Dictionary = (cfg["moment"] as Dictionary).duplicate()
	if _ramp_from >= 0:
		moment["from_slice"] = _ramp_from  # where the jump (the sofa cushion) starts and ends
		moment["to_slice"] = _land_to
	var with_slices := cfg.duplicate()
	with_slices["moment"] = moment
	TrackMoments.new(_pos, _right, _bank, _curv, STEP, ROAD_Y, HALF_WIDTH).build(root, with_slices)
