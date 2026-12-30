# Handover

Updated 30 Dec 2026. What is current comes first; the rounds up to 24 Dec are in [HANDOVER_HISTORY.md](HANDOVER_HISTORY.md).

## Start here

The Kart and the town houses from the PC and everything the cloud sessions built between 23 and 26 Dec 2026 are one version
since 28 Dec. Still open, in this order:

1. **Listen:** sirens, animal voices, piano, the tunes of the new maps. None of them has ever been heard.
2. **Couch tests:** one short one stands in each entry below.
3. **Frame rates:** `tools/frame_rates.py` with nothing else open (20 minutes). Measured on 28 Dec with two players at 1920x1080 (average / slowest 1 %):
   Stadtrennen 116 / 71 fps, Spielzeugstadt 164 / 116, at night 152 / 102. Sofasprung, Weihnachtsrunde and the rest are not measured.
   If the rate drops, the game turns effects down by itself (`SmoothPlay`).
A failed check that prints a seed can be replayed with `--seed=N`.

## 30 Dec 2026: new mode "Baustelle" (Große Baustelle)

![](img/baustelle-2026-12-30.jpg)

- **What it is:** a card of its own in the menu. A muddy field (96 x 96 m) in the toy town becomes a district in seven projects with 25
  phases: Straße, Haus, Turm, See, Sprungschanze, Brücke, Spielplatz. Bulldozer, roller, digger, tipper, mixer, crane and fire engine;
  the game puts everybody into the right vehicle. The earth from the pits becomes the hill they jump from. At the end 8 animals are fetched
  to the playground, then "Freies Baggern": six plates change the vehicle, dig anywhere.
- **How long:** two perfect bots need about 13 minutes for everything, one alone longer; two kids who only mash keys 5 to 8 minutes per project.
- **It goes on another evening:** `user://site.dat` (ground, project, phase, crane pieces), written at every phase and on leaving.
  "Neu anfangen" keeps the old district as `site.dat.old`.
- **No task does itself:** machines aim by themselves, but nothing moves without a key (`--lazy=1`). One held key is enough to get
  through (the way takes over after some seconds of circling), and for a kid a tap on left or right counts as a scoop.
- **Earth** (`Earth`): 129 x 129 heights, drawn by one shader, physics follows. Split screen at 1920x1080: 210 fps on average, slowest 1 % 104.
- **A new project** is one entry in `SitePlan.PROJECTS` plus its zones; a new kind of work is one file in `scripts/site/works/`.
  Its sticker: `Album.SITES` and `tools/album_art.gd`.
- **New vehicles:** Kipper, Raupe, Walze (`tools/blender/build_site_vehicles.py`), only driven here.
- **Not heard yet:** the sounds are borrowed from other modes; the music is the one of Spielzeugstadt.
- **Checks:** the whole list once, 196 of 198. The input check had a loading error (`game.gd` named `SiteSmoke`, fixed, passes). Verstecken in the
  toy town with left held ran out of its 420 s (it needs 326 to 439 s since the open maps are slower); its limit is 560 s now and the same seed passes.
  The whole list was not run again after that; the input, menu, resume and hide-and-seek checks were, and the exported game plays the Baustelle.
- **Couch test:** does he understand that the lorry must stand near the digger? Which project does he want again? Is any phase too long?

## 29 Dec 2026: after playing with his son: the car accident, real work in every Einsatz, slower open maps

![](img/unfall-2026-12-29.jpg)

- **New mission "Der Zusammenstoß"** (`data/missions/unfall.tres`, `CrashJob`): police put up cones, the fire engine sprays the flames,
  the cars are tugged apart, the ambulance brings plasters. `premiere = true`: the next evening begins with it until it has been done once.
- **No job does itself any more.** It was never the "Kind" setting: every job had timers that pressed for him and hands that pulled to
  the goal. Now water, brush, crane and so on work only with his keys. After 4 s without a key the stage shows which keys to press; the
  longer a job takes, the more easily it settles on the target after he lets go. The garage waits for his pick, too.
  If one of two players puts the pad down, the other one's keys move both things after 6 s.
- **`JobBot`** is the checks' pair of hands (only in smoke runs). `--lazy=1`: nobody touches a key for 45 s at each job; fails if it got done.
- **Text for the grown-up:** a line per mode in the menu, the mission's name on the phone, one line per job step (`JobText`; the checks
  fail when a step waits without one), "Folgt den Pfeilen" at the start of a drive.
- **Leitstelle:** deleted on 30 Dec at Johannes' request (confusing, no driving): code, scene, pictures, checks.
- **Open maps** (Entdecken, Einsatz, Verstecken, Fangen, Sandkasten): a third slower at every Tempo (`Game.OPEN_SPEED`), the kid's kart
  eases off while he steers, left and right held together steer to the side pressed last. Circle with a key held: 10.1 -> 6.8 m wide at Kid
  speed. Races and Malen are unchanged. The gentle pull along the arrows in the Einsatz is still there.
- "Stuck" (`OpenAssist`) is measured against the kart's own speed now: the helicopter fetched tired, slow karts in Fangen that were fine.
  Runners in Fangen tire sooner, so no chase takes over 90 s at the lower speed.
- **Checks:** the whole list once (190 of 195), then every open-world, Einsatz, Leitstelle and menu check again after the fixes: all pass.
  Three runs of the house mission had passed but hung on quitting (killed after 600 s); it did not happen again in 13 more runs. Watch for it.
  On the PC `check_linux.py --jobs 9` works too (set `GODOT` and `PYTHONUTF8=1`), about 40 minutes for everything.
- **30 Dec, after deleting the Leitstelle:** the whole list again (186 of 187). The failure led to painting in Malen, which had become slower by
  mistake; it has its old speed back (`DrawGame._find_the_way`), and every open-map, Malen, Einsatz and menu check passes with that.
- **Couch test:** does he find his way with one key? Is any job too long now? (Mashing alone, the boulders take nearly 4 minutes.)

## 28 Dec 2026: PC and cloud versions joined (Kart, town houses, bakery mission)

Pictures: [img/shots-2026-12-22/](img/shots-2026-12-22/) (Kart, houses). The bakery mission now: ![](img/baeckerei-2026-12-28.jpg)

- **The Kart is the one from the PC** (`tools/blender/build_kart.py` -> `assets/models/karts/kart.glb`): hot-rod body that takes the
  player's colour nearly everywhere, two exhaust pipes, a steering wheel that turns. Boost flames and the new jets come out of the
  pipes (`exhaust-*` markers), stickers sit on `sticker-*` markers; karts without markers work as before. The cloud's flat go-kart
  of 23 Dec is not used: Koba sat on top of it, Schnecki and the T-Rex poked through the seat. `build_open_karts.py --only gokart` builds it.
- **Every toy fits:** `driver_fit` in a kart's `.tres` moves, sizes and tips single toys. Koba has a seated model for vehicles
  (`loewe_fahrer.glb`, `tools/blender/seat_koba.py`); looked at in all ten vehicles a toy can sit in. The standing one stays in the living room.
- **Spielzeugstadt:** nine houses, fire station, toy shop, car wash, paint shop and car park are Blender models
  (`tools/blender/build_town_buildings.py`, `town_halls.py`, shared parts in `town_parts.py` and `toy_kit.py`). `build_town.gd` places
  them (`HOUSES`) and keeps the solid walls; in front of each house 1.9 m are solid. The ice cream shop stands 7 m further west.
  The four trees that hid the plain station are gone. At night the windows are lit (`TownQuartersLife.evening_falls`).
- **Bakery mission:** the flat front that stood before the bakery in every mode is gone. The flames sit in the real windows, and the
  wall to rebuild belongs to a baking oven beside the house (`oven` in `build_rescue_toys.py`). `front.glb` is not used any more
  (kept; deleting needs the owner's OK).
- **Bin mission:** its camera stood inside the toy shop. `RescueSmoke` now fails when a mission's camera looks at a wall.
- **Stuck karts in the living room:** the grippy ball jammed between a sofa leg and the wall. The cloud's fix (`Kart.set_slippery`,
  `open_spot(pos, clear_way)`) does the same as the one begun on the PC, so that one was dropped. 40 runs with two
  kids mashing buttons (30 there, 10 in town, the four seeds that had failed among them): no rescue at all.
- **After moving a house:** `build_town.gd`, then `build_world_race.gd`, then all missions. The 16 things "in the way" that the
  Stadtrennen build lists now are kerbs, the railway and the car park, the same as before the new houses.
- Blender 5.3 on the PC: `build_open_karts.py` and what borrows its helpers run there again (`sharp()`).
- Godot left vertex colours off on some imported materials, so `toy_kit.py` paints with one small palette texture per model. A part
  that brings its own UV map turns the whole model white (3D text did).
- **Checks:** all of `check.ps1`, split over ten processes. Every race, world and mission run passed (183 of them). The parse check failed:
  `build_garden.gd` borrowed `_along` and `C_BLACK` from `build_town.gd`, which had dropped them. Both are in the garden builder now,
  garden and sandpit build the same as before, and `check.ps1 -Quick` passes.

## 26 Dec 2026: a second code review of the big parts (cloud session)

Four extra reviews (race core, Einsatz + Leitstelle, open worlds + Malen, menu + saving + Windows scripts) beside the ones by Codex.
What they found is fixed; the ones worth knowing:

- **Karts on two road levels** pushed each other through the bridge deck. Now only within 1.5 m of height (`SplitScreen.karts_touch`).
- **Sounds that never ended:** somebody looped a loaded sound, which everybody shares. Loops come from `LoopSound.of("name")` now, and
  the checks stop when a shared sound is looped. The volcano, the space rocket, the moon rocket and the sleepy tree rumbled on for ever.
- **Stadtrennen:** the racing line ran through its two humpback bridges, so a rescue there would have ended inside. The builder stops at that now.
- **Podium:** the keys of whoever had finished did nothing. Check: "Podium: his own key makes his own kart hop".
- **Verstecken:** a hidden kart rolled away on slopes and shone at night. **Doors:** a friend's thing fell off dad's or the kid's kart.
- **Settings** are written beside the old file first, and `settings.cfg.backup` holds those of the evening before. Best times start again (the races got longer, the old times could never be beaten).
- **Projector at 50 Hz:** no longer taken for a slow PC. **Export:** runs with a window now, or the ready-made shaders are missing in the exe
  and it stutters. An editor window may show for a minute; that is fine. If the first drive on a track stutters all the same, look there.
- The packed game has played all tracks, worlds and missions with these fixes in it (`tools/export_check_linux.py`).
- **The magic rope check** gives everybody bubbles only (`--item=bubble`): with rainbows and giants on the road
  it could not tell a working rope from a broken one. Now a working rope came out at +3.0 to +6.4 % (16 seeds), a
  rope that does not pull at +1.8 % at most (13 seeds); the limit is +2.5 %. The rope itself is unchanged.

## 26 Dec 2026: five cups (cloud session)

![](img/pokale-2026-12-26.jpg)

"Pokal" now offers **five cups** of three races, each with its own trophy: Teddy (the old cup), Blumen, Überraschung, Dino, Stern.
Together they visit all 14 tracks. Sketch: `docs/mockups/pokale.png` (A was built).

- **Überraschung:** the third race is a pink "?", another track every time. It stays a "?" on the finish screen until it is driven.
- The trophy on the podium carries the cup's figure (`scripts/race/trophy.gd`) in gold, silver, bronze or the player's colour.
- Finishing a cup gives a sticker for the album; a cup can also be started from there.
- Which races a cup has: `scripts/core/cups.gd`. The menu check makes sure that a new track is in a cup.
- **Watch:** the Stern-Pokal is the longest (Bergab alone is a long run). If three races are too much for him, the cups can get two.

## 26 Dec 2026: two more items, Riese and Regenbogen (cloud session)

![](img/riese-regenbogen-2026-12-26.jpg)

- **Riese:** the vehicle and its driver pop up to nearly twice their size for 7 seconds, with a deep horn. A giant is a little faster,
  takes the bricks beside it too, and whoever it bumps into spins round once (never a kid). Under bridges and tables it ducks.
- **Regenbogen:** the kart paints a rainbow on the road. Whoever drives over it gets faster, also the next lap. Dad in front of the kid
  gets it often: his item helps the one behind him.
- **Kitzeln:** when a player leads, the bubble flies back to the next one behind. So the kid in front can tickle his dad.
- Couch test: does he laugh when he grows? Does he notice that dad's rainbow makes him faster?
- Code: `scripts/kart/giant.gd`, `scripts/race/rainbow_road.gd`, odds in `scripts/kart/items.gd`. Checks: "Everybody a giant", "Rainbows on the road".

## 26 Dec 2026: a ghost in the time trial (cloud session)

![](img/geist-2026-12-26.jpg)

In **Zeitfahren** the best drive so far comes along as a friendly see-through kart. The number under the clock says how far behind (+)
or ahead (-, green) he is. The first drive on a track makes the ghost; a faster one takes its place ("Geist besiegt!").

- Kind and Profi have ghosts of their own, and so does every speed: he always races himself.
- It touches nothing, makes no sound and fades away when it would block the view.
- After a change of the road or the laps the old ghost is dropped by itself.
- Code: `scripts/race/ghost.gd` (the double), `ghost_run.gd` (written down ten times a second). Check: "time trial twice".

## 26 Dec 2026: Sofasprung, a race through the living room (cloud session)

![](img/sofasprung-2026-12-26.jpg)

The fourteenth track drives through the **open living room of Entdecken**: past the armchair, round the puzzle mats, through the
blanket tent, over a jump on the veranda, round the robot vacuum, under the long bench, up the rainbow board onto the **sofa**, and
off it with a **somersault through three hoops**. 440 m, 6 laps, about 4 to 5 minutes at Kid speed.

- **The leap carries everybody**, it needs no aim (the same part as the slide: `Track.tubes`, new keys `nose` and `flip`).
- A road of grey tape with white lines lies on the floor; coloured wooden blocks are the kerb. 19 animals watch.
- In the evening (weather night) the room goes to bed: lamps on, tent aglow.
- The robot vacuum stands still in the race (`still` in the config), or it would push the karts off the line.
- Built with `tools/build_world_race.gd -- --track=sofasprung`. If furniture moves, run it again; it prints what stands in the way.
- **Not tested:** the frame rate on the PC; whether the somersault is too much for him (then `up` and `flip` in `tools/world_race.gd`).

## 26 Dec 2026: Stadtrennen, a race through Spielzeugstadt (cloud session)

![](img/stadtrennen-2026-12-26.jpg)

The thirteenth track drives through the **real toy town** (the very scene of Entdecken): over the stone bridge, through the car
wash, beside the town train and through its tunnel, over the wooden bridge, round the fountain, up the spiral tower, over the roof
of the car park and down a big yellow **wave slide**. 810 m, 4 laps, about 5 minutes at Kid speed. Route A of `docs/mockups/stadtrennen.png`.

- The streets are fenced off with red and white toy bricks; pennants, chequered flags and 27 big animals that dance when a kart
  comes by. At night the street lamps and the windows are lit.
- **The slide takes everybody**, it needs no aim; each kart keeps to its own side on it.
- Its tune is the town's own one, only faster ("Town Grand Prix").
- **The nicer town houses on the PC** show up in the race too once they are pushed: the race has no copy of the town. If a street or a
  house moves, run `tools/build_world_race.gd` again; it prints what stands in the way.
- Code: `tools/world_race.gd` + `build_world_race.gd` (a race through any open world: points on its streets, heights measured on its
  floor), `scripts/track/world_track.gd`, `street_crowd.gd`. Five "Stadtrennen" runs in `check.ps1`.
- **Not tested:** the frame rate on the PC with two players (the whole town, twice).

## 25 Dec 2026: the Leitstelle

A control room for the Einsatz; deleted on 30 Dec 2026.

## 25 Dec 2026: up on the sofa, and a film with himself in it (cloud session)

![](img/sofa-kino-2026-12-25.jpg)

The open living room (Entdecken) has a second floor now: a wide wooden board with rainbow felt strips leads from the veranda up to
the **sofa**. Under its high end the way into the cave stays open.

- **The first kart on the cushions starts the film:** a screen that hangs from the ceiling right ahead rolls down (karts drive under
  it), a toy projector on the back rest starts to turn its reels, the film counts 3, 2, 1 and then shows
  **the karts themselves, live**, from the front, from the side, or from the screen. It goes on wherever they drive. Popcorn hops out of
  the tub. At bedtime a moon on the screen shuts its eyes.
- The **remote control** (one of the 8 lost things) lies up on the sofa now, so everybody gets there. It was under the coffee table.
- There is no railing on the sofa: whoever drives over the edge flies down to the floor and drives on.
- In Verstecken the screen shows a cartoon, or it would give away who hides where.
- Code: `scripts/explore/sofa_cinema.gd`, `assets/shaders/film_screen.gdshader`, `_sofa_corner` and `_sofa_board` in
  `tools/open_room.gd`. Pictures: `--start_at=22,9,0,12.65 --stay=1 --shot_at=9.5`.
- **Not tested:** what the live picture costs on the PC (704x396, 25 pictures a second; below 50 frames a second it drops to 8).

## 25 Dec 2026: Fangen, tag in the open worlds (cloud session)

![](img/fangen-2026-12-25.jpg)

The third choice at "Spiel" on the Entdecken page, in the living room, Spielzeugstadt, Garten and Kinderzimmer.

- One has a **big yellow foam hand** over the kart and catches. The other one gets a head start of three seconds and leaves **soap
  bubbles** behind, so whoever has lost sight of him follows them. A round face at the edge of the picture shows where he is.
- **Caught:** both stop and look at each other, confetti, "Hab dich!", then the hand changes over. After six times it is bedtime.
- **Alone** he plays with one of his toys, which has a kart of its own. It lets itself be caught, and gives him time to get away.
- **Nobody loses, no timer:** who drives away gets tired after 10 s, and for the one with the hand the pull grows from 18 s on, so his
  kart gets there even with one key held. A Profi (or the toy) with the hand starts slowly when he is after a kid.
- Code: `scripts/tag/` (`TagGame` extends `Explore`, `LiveField` for the way to somebody who moves, `FoamHand`, `BubbleTrail`, `TagHud`,
  `TagSmoke`). What they play in the open worlds is `Game.play` now. Checks: eight "Fangen" runs in `check.ps1`; by hand `--mode=tag`.
- `OpenMap` remembers which cells join: a way over the whole garden takes 6 ms instead of 77, so all open worlds start quicker.
- **To watch on the couch:** does he drive away when he has to, or straight back to Papa? Is the toy too slow or too quick for him?

## 25 Dec 2026: the day goes by in the Kiez-Einsatz (cloud session)

The first mission is by day, the second in the late afternoon, the third at sunset: orange sky, long shadows, the street lamps light the
road, somebody is at home in every house, headlights on, and the blue lights colour the walls. Then Feierabend, as before.

- The light changes behind the dark blink between two missions. It stays bright enough to see every job (no real night).
- Code: `Atmosphere.turn_to_evening(0..1)` with the look `DUSKY`, called by `Rescue._turn_the_day()`. By hand: `--dusk=0..1`.
- The town's street lamps and windows (`TownQuartersLife.evening_falls`) are lit in Entdecken at night too. The windows are the panes in
  the colour `9fd6ff` of `build_town.gd`: if the nicer houses from the PC use another colour for glass, change `GLASS` there.

## 25 Dec 2026: doors between the open worlds (cloud session)

![](img/tueren-2026-12-25.jpg)

In every Entdecken world stand two big wooden toy rainbows. In the opening ripples a picture of another world: drive into the picture
and you are there. They make a round trip: living room, Kinderzimmer, Spielzeugstadt, Garten, living room.

- Whoever drives in takes the other player along; both come out side by side in front of the door that leads back.
- **What was found stays found** for the whole trip (box, friends, empty places). Something still riding on a kart goes back to its place.
  Bedtime comes as before, when all 8 things of the world they are in are found. A start from the menu begins from zero.
- The door they came out of sleeps (a blue curtain with shut eyes) until both are 30 m away or 15 s are over. Without that, a kid who
  keeps turning was back in the old world two seconds later.
- The gentle pull never leads through a door: only a steering kid gets there. Close to the opening the assist stops steering him away
  from the wall and helps a little (`DOOR_HAND` in `open_assist.gd`).
- The other world loads in the background as soon as a kart comes near; the picture covers the change.
- No doors in Verstecken, Kiez-Einsatz and Sandkasten.
- Code: `scripts/explore/picture_door.gd`, `door_wipe.gd`; places: `doors` in `data/worlds/*.tres`. Check: `--tour=1` (three runs in
  `check.ps1` drive through all four worlds and back).
- **To watch on the couch:** does he understand that both go along? Does he drive in by accident? (Test kids who only mash buttons do.)

## 25 Dec 2026: rain and night in the open worlds (cloud session)

![](img/nachts-2026-12-25.jpg)

The choice "Wetter" (Sonne, Regen, Nacht) is now on the Entdecken page too, for all five worlds and for Verstecken.

- **Night:** up to 40 paper lanterns stand along walls and hedges, one beside every friend. The karts have headlights and a glow in the
  player's colour, the lost things shine from far away. Garden: fairy lights, fireflies and warm windows. Living room: dusk over the
  river, lamps and the tent are lit. **Kinderzimmer:** the ceiling lamp is just off; his light switch works as always.
- **Rain:** outside it rains with puddles and a rainbow, inside soap bubbles float, as on the tracks.
- Kiez-Einsatz has no choice of weather: there the evening comes by itself (above).
- Code: `scripts/explore/open_weather.gd`; what lights up in a world: `evening_falls()` (group "bedtime"). A world with its own light
  switch: `own_night` in its `.tres`. Checks: six of the existing runs now drive at night or in the rain. By hand: `--weather=1|2`.
- **Not tested:** the frame rate with 40 lanterns and two players. If it is too low, `SmoothPlay` switches off every other lantern light.

## 25 Dec 2026: the podium after every race (cloud session)

![](img/siegertreppe-2026-12-25.jpg)

The flat cards of the finish screen are gone. A chequered wipe closes, and when it opens the racers stand on **a row of toy steps in
front of the finish arch**, on the track they just drove. They drop in one after the other, the winner last, then confetti and fireworks.

- **Everybody has a step**, the fourth and fifth too, and everybody cheers. The players' names are big and in their colour.
- **Every key makes his own kart hop** until the buttons wake up (after 4 seconds, as before).
- **Team race:** the players share one wide place in the middle. **Cup:** stars next to the names, and at the end trophies on the steps.
- Rain and night stay as they were in the race. Only one picture is drawn then, not two halves, so it costs less than the race.
- Code: `scripts/race/podium.gd`, `scripts/ui/finish_screen.gd`. Every race in `check.ps1` now also waits for the podium to be ready.
  By hand: `--podium_at=1 --shot_at=finish --shot=<png>` goes straight there.
- **Not tested:** the sounds together (applause, fanfare, pops) by ear.

## 25 Dec 2026: Verstecken, hide-and-seek in the open worlds (cloud session)

![](img/verstecken-2026-12-25.jpg)

On the Entdecken page there is a new choice "Spiel": **Suchen** (the lost things, as before) or **Verstecken**. It works in the living
room, Spielzeugstadt, Garten and Kinderzimmer; the Sandkasten keeps its own game.

1. **Hiding:** one half of the screen becomes a blue curtain with two shut eyes ("Augen zu!") and counts to ten. Meanwhile the other one
   drives off and presses his button: his kart slips into the box, barrel, bush ... beside him, or into a new one on the spot. Who does
   not press is hidden at ten. Once he sits, the count gets fast. **Both see the same projector: the seeker really has to close his eyes.**
2. **Looking:** about 14 hiding places stand around. Every one holds somebody: a frog, a hen, balloons, soap bubbles, stars. From the
   right one two eyes look out and giggle. The hidden one moves the eyes with his stick and laughs with his button.
3. **Found:** confetti, both cheer, and they swap. After four rounds it is bedtime, "Gute Nacht".

- **No losing, no timer.** After 24 s the gentle pull leads to the right place, after 36 s a red heart floats over it, and from 42 s on
  the kart drives there even when he holds one key. While he counts, every key makes a bubble.
- **Alone** he looks for four of his toys (bear, lion, rabbit, snail ...).
- Code: `scripts/hide/`. New models `hide_gift`, `hide_basket` (`tools/blender/build_mission_toys.py`), icon `hide`.
  Checks: eight "Verstecken" runs in `check.ps1`; by hand `--mode=hide --world=<id>`.
- **Not tested:** whether the giggle can be heard from its direction on your speakers.
- **Couch test:** does he keep his eyes shut? Does he want to hide or to seek? Does he find you before the heart comes?

## 25 Dec 2026: Malen, paint your own race track (cloud session)

![](img/malen-2026-12-25.jpg)

A new card "Malen" (fourth, pink, a crayon). He paints a line, and it becomes a real race track.

1. **Painting:** his kart is a wax crayon on a giant sheet of paper, and a thick line comes out behind him. The second kart
   stamps pictures (tree, house, rocket, dinosaur ...), one with every honk. A map at the top shows the drawing.
2. **Closing the line:** after about 130 m the start flag calls ("Zurück zum Start!"). When he is back in the yellow ring the
   line closes. He can paint as long as he likes until the sheet is full (about 280 m); then the pull home gets stronger. Who holds
   one key or does nothing gets a track too.
3. **The show:** his line pulls itself smooth like a string, the road unrolls along it, his pictures pop up out of the paper, pencils and mugs drop around it.
4. **The race** starts on that track by itself: an ordinary race with stars, turbo arrows, sometimes a jump, 3 to 6 laps. Where he
   crossed his own line there is a bridge (at most a few; very small loops are left out).
5. **Kept:** the last four drawings are on the "Malen" page to race again ("Bild 1" ...). "Nochmal" after the race drives the same track.

- Alone he does both: the line and the pictures.
- Tempo, weather and opponents work as in a race. Night and rain look good on paper too.
- Code: `scripts/draw/`. The road comes from the same `RoadBuilder` as all round tracks (moved out of the builder tool).
  Checks: `tools/drawn_track_check.gd` (60 scribbled lines) and ten "Malen" / "Painted track" runs in `check.ps1`.
- Music "Scribble Stroll" (painting) and "Crayon Carnival" (race); sticker "Selbst gemalt".
- **Not tested:** the frame rate on the PC, the two tunes by ear.
- **Couch test:** does he see that the road is his line? Does he drive back to the flag by himself? Does he ask for "his" track again?

## 25 Dec 2026: rain, night and a race page with pictures (cloud session)

![](img/weather-2026-12-25.jpg)

- **Race page:** every track is a picture now, two rows of six; tempo, weather and opponents share one row below. Long names no longer
  run over their buttons. A new track shows the shape of its road until `assets/ui/tracks/<id>.jpg` exists (480 x 270, taken with
  `tools/look_shot.tscn`).
- **Wetter:** Sonne (each track's own light, as before), Regen, Nacht. It changes the look and the sound, never the driving.
  Saved like the tempo. Entdecken and Einsatz have their own evening, so the choice is hidden there.
- **Regen:** grey-blue sky with a big rainbow, dark shiny road with puddles, drop rings and mirrored toys, splashes, spray from the
  wheels, a soft rain sound; the watching toys hold umbrellas; it stops under a roof. In the mountains it snows, in space there are shooting stars, at
  home soap bubbles fall and drops run down the windows, at Christmas snow glitters.
- **Nacht:** stars, a sleeping moon, fireflies, paper lanterns along the road (balls, moon, star, sun), headlights, glowing rings on the
  barrier, a glow in the player's colour under his kart, crickets. The watching toys carry lanterns.
- Code: `Atmosphere.weather` + `RAINY`/`NIGHTLY` (light, sky), `WeatherFall` (what falls), `RaceWeather` (lanterns, sound), `Headlights`; the
  shaders read the global uniforms `wetness` and `night` (project settings). `SmoothPlay` switches half of the lantern lights off if needed.
- **Not tested:** rain and cricket sound by ear, the frame rate on the PC. Look at Regen first: the mirrored road costs the most.
- **Couch test:** which weather does he pick, and does he still find the way at night?

## 25 Dec 2026: Kinderzimmer, the fifth open world (cloud session)

![](img/kinderzimmer-2026-12-25.jpg)

A rainy-day playroom, 88 x 104 m, for "Entdecken". 8 new things to find (slipper, dice, spinning top, marble, book, toothbrush, crown,
torch), three friends wait for theirs: the lion on the bed, the dinosaur in the doll house's bathroom, the bear in the dark cave.

- **High bed:** a wide ramp of planks goes up along two walls, over the bumpy patchwork quilt, and a red slide leads down to the paint pots.
- **Under the bed:** a cave with fairy lights, dust bunnies that hop away and a friendly monster that waves and giggles.
- **Floor piano:** every key a kart drives over lights up and plays its note; a coloured note floats up.
- **Dominoes:** 47 stones along the ramp. Touch one and the row falls; at its end the jack-in-the-box pops out. They stand up again by themselves.
- **Paint:** tyres that went through a paint pot draw on the big paper (and a little beyond it).
- **Mushroom lamp:** drive over the switch on the floor: it gets dark, a blind with a sleeping moon comes down, stars glow on the walls, the
  karts have headlights. Again, or after 50 s: light.
- **Also:** a play rug with streets and five little wooden cars that let everybody pass, a wooden railway through the room, a doll house to
  drive into, a marble run with rolling marbles, a mobile.
- **Pull in all open worlds:** the pull toward the next thing gets stronger when the steering has rested for 5 to 13 s. With the gentle
  pull alone, a kid who only holds the gas could circle round a thing for ever. Any steering makes it gentle again.
- **Fixed:** in Spielzeugstadt, Garten and Sandkasten the karts sat 18 cm deep in the ground (`Kart.stand_in`, world meta `floor_y`).
  Things and friends count only on the kart's own floor now (`Explore.SAME_FLOOR`).
- Code: `tools/build_kids_room.gd` (markers, light) and `tools/kids_room.gd` (the room), `scripts/explore/kids_room_life.gd`,
  `scripts/explore/floor_play.gd`, models `tools/make_kids_toys.py`, sound `piano`, song "Rainy Day Rug".
- **Not tested:** the piano and the song by ear, the frame rate on the PC (dark mode has the most lamps: look there first).
- **Couch test:** does he find the lamp switch, and does he do it again? Is the dark cosy or too dark? Does he play on the piano on purpose?

## 25 Dec 2026: Spielzeugstadt becomes a city (cloud session)

![](img/spielzeugstadt-2026-12-25.jpg)

- **Round the town:** a skyline of giant building blocks, stacking cups, pencils and clock towers behind the hedge.
- **Along the streets:** pavements, street lamps, post boxes, hydrants, frog bins, flower tubs, garden fences and tulips. They are made
  of **rubber**: a kart drives through, they tip over and spring back with a "boing". A hydrant sprays water. No colliders, so
  nobody gets stuck on them.
- **Zoo** in the south-west, to drive through: elephants (the big one showers whoever comes near), giraffes, zebras, penguins that
  slide down an iceberg, a crocodile, flamingos, monkeys swinging under the gates.
- **Airfield** in the east: a plane takes off, flies a round over the whole town with a rainbow banner and lands (about 55 s). When
  somebody plays on the runway it waits, or flies one more round. A helicopter hops up when a kart comes.
- **Also:** a gumball machine that lets a ball out, a puppet theatre (the toys on the benches see the crocodile first), a tower of
  stacking rings that hop, a hot-air balloon, paper boats and ducks on the river.
- **The houses and halls are as before** (`_house` and `_hall` in `tools/build_town.gd`). The nicer houses of the local session are still only
  on the PC. When they come in: take their version of the house code, then run `build_town.gd` once, it writes everything again.
- Code: `tools/town_quarters.gd` (called by `build_town.gd`), `scripts/explore/town_quarters_life.gd`, animals `tools/make_zoo_toys.py`,
  new sound `trumpet`.
- **Couch test:** does he find the zoo by himself? Does he drive into the hydrants on purpose? Does he still finish his search?

## 25 Dec 2026: the older tracks, filled with things to see (cloud session)

![](img/spielplatz-2026-12-25.jpg)
![](img/riesenrunde-2026-12-25.jpg)
![](img/sandburg-2026-12-25.jpg)

Pictures were taken all round the 12 tracks; the five plainest got new scenery. **Roads, walls, stars and laps are unchanged**, and
nothing new has a collider.

- **Waldkurs, the animals' forest** ([picture](img/waldkurs-2026-12-25.jpg)): tree houses with rope bridges and a zip line, a hollow
  log to drive through, toadstool houses, a waterfall with a beaver, a sleeping bear, an oak with a face, a feast table. Deer, fox,
  badger, squirrel and woodpecker look at the karts. `tools/track_forest.gd`, `ForestLife`, models `tools/make_forest_toys.py`.
- **Spielplatz-Runde:** bouncy castle, pirate ship, marble run, splash area with a tipping bucket, trampolines, ball pit, climbing
  rocket, kiosk, football match, a fence of crayons. **27 chime bars along the straight play "Alle meine Entchen"** as a player
  drives past them; the music gets quiet meanwhile (`Music.hush`). `tools/track_park.gd`, `ParkLife`, sound `chime`.
- **Riesenrunde:** drop tower, octopus ride, helter-skelter, bumper cars, swinging dragon ship, "Hau den Lukas" and a ring of market
  tents. `tools/track_rides.gd`, `RideLife`.
- **Sandburg-Strand:** a stranded galleon with an octopus, a treasure chest that opens and throws coins when a kart comes near, a sea
  serpent of sand, a tiki party, beach volleyball, an ice cream van, fish that leap over the pier, a whale, a galleon at sea, a
  shark and ducks in the moat. `tools/track_cove.gd`, `CoveLife`.
- **Weihnachtsrunde** ([picture](img/weihnacht-2026-12-25.jpg)): a Christmas pyramid that turns, and a machine that wraps toys as presents.
- **Not tested:** the frame rate on the PC. These tracks draw more than before; `SmoothPlay` steps in when it drops.
- **Couch test:** does he recognise the song? Does he stop to look (he may), and at what?

## 25 Dec 2026: the sticker album (cloud session)

![](img/album-2026-12-25.jpg)

- **Album (main menu, red button):** a book on a wooden table with a sticker for every track, every open world, every rescue
  mission, every lost thing, every vehicle and every toy. What is missing is a pale shape, so he sees what there is to win.
- **How he gets them:** finish a race, do a mission, find a thing, drive with a toy. New ones land at the edge of the picture and
  hop into the little book. In the album they are stuck in while he watches. From the third time on a sticker glitters.
- **In the book:** the arrow keys (or pad) walk over the stickers and turn the pages, a press makes a sticker wobble and sing.
- **Play from the book:** a track, world or mission then shows a green arrow; a second press starts it (seats first, as always).
  A mission begins its evening, the other two follow, then Feierabend. On the building site only the later jobs follow.
  Code `Game.play_sticker()`, `mission_wish`; checks `--wish=<mission id>`.
- The 10 kart stickers in the present after a race stay as they are; the album is extra.
- **Code:** `Album` (pages, names, sounds; it reads the lists of tracks, missions, karts and toys, so a new one gets its place by
  itself), `Game.earn()` / `album_count()`, `AlbumBook`, `StickerView` (`sticker.gdshader`), `StickerPop`. Saved in `settings.cfg`, section `album`.
- **Pictures:** `tools/album_art.tscn` takes them from the game's models, `tools/make_album_stickers.py` cuts them out with a white rim.
  A new track, mission or toy needs a line in `album_art.gd`; `tools/menu_check.gd` fails when a picture is missing.
- **Couch test:** does he open the album by himself? Does he then choose a track or mission because its sticker is missing?

## 25 Dec 2026: an eighth evening: flooded tunnel, ice-cream van, sleepy tree (cloud session)

![](img/kiez-einsatz-8-2026-12-25.jpg)

- **Pump (Feuerwehr):** the tunnel under the castle hill is full of water behind a wall of sandbags, a snorkel goes round in it.
  Every press is a stroke of the hand pump and sends a fat lump through the hose into a water balloon. When the tunnel is dry
  the snorkel turns out to be a moose, and a hedgehog comes to have a sniff at the balloon. The town train waits meanwhile.
- **Ice-cream van (Abschlepper, new):** its wheels have run away and chase each other round it. The tow truck lifts it, a doughnut
  and a pizza go on, then a biscuit and half a melon; it hops along on them until they are eaten. The real wheels come home by
  themselves, and every press throws a scoop on somebody's head.
- **Sleepy tree (Kran):** a big tree has lain down for a nap. The crane pulls it up by the roots, apples and sleepyheads tumble out.
  It is planted upside down first, pops out like a carrot, turns a somersault, sneezes its leaves away and blossoms at every press.
- Code `PumpJob`, `TowJob`, `TreeJob`, `CraneRig` (the crane's long arm, now shared with `CraneJob`); models
  `tools/blender/build_eighth_toys.py`; garage `RescueGarage.FLEETS["tow"]`; kart `abschlepper` (`missions_only`).
- `tools/menu_check.gd` now checks that every mission's vehicle has a bay and every evening is one mission per bay.
- **Couch test:** which wheel makes him laugh? Does he count the scoops?

## How you start it

| You want to | Do this |
| --- | --- |
| Play | Double-click **Toy Racer spielen** on the desktop |
| Open the project in Godot | Double-click **Toy Racer in Godot** on the desktop, then press F5 to play |
| Leave a race | Start button on a pad, or Esc: Pause, then **Menü** |
| Leave the game | **Ende** on the first menu page |
| Window instead of full screen | F11 |
| Game opened on the monitor, not the projector | Win + Shift + arrow key moves it to the other screen |

## Controls

| | Kind (kid mode) | Profi (full mode) |
| --- | --- | --- |
| Steer | Either stick, D-pad, or LB / RB | Left stick or D-pad |
| Gas | Cruises by itself; A or RT = full speed | RT or A |
| Brake, reverse | Not needed | LT or B |
| Drift | No | Hold RB in a curve; after 1 s you get a small boost when you let go |
| Star (boost) | Fires by itself | X or LB |
| Horn | B, X or Y | Y |
| Keyboard 1 | A / D steer, W full speed, other keys honk | W gas, S brake, A / D steer, Space drift, E star, Q horn |
| Keyboard 2 | Left / right steer, up full speed | Arrows, `.` drift, Enter star, `,` horn |

In kid mode he steers himself. A helper catches the kart near the edge and steers it back, the
edge strip slows it a little, and it cannot hit the walls hard or turn around.

## What works

- **Racing:** 14 tracks (indoor, garden, farm, forest, fairground, beach, dinosaurs, space, bathroom, snow, city), 1 or 2 players in
  split screen, 0 to 3 other drivers, Tempo Kind / Normal / Schnell, sun, rain or night, five cups, time trial with a ghost,
  free drive, a podium after every race.
- **Open worlds (Entdecken):** living room, Spielzeugstadt, garden, Kinderzimmer, joined by picture doors. In them also Verstecken
  and Fangen. Sandkasten: everybody fills one jar.
- **Einsatz:** 25 rescue missions in evenings of three.
- **Malen:** he scribbles a line and drives on it.
- **Sticker album** for everything he has seen and done.
- **Kid mode:** cruises by itself, steers with him, soft walls, no clock, no losing, help when he is behind or stuck.

## Checked automatically

`tools\check.ps1` (on the PC) and `tools/check_linux.py` (cloud) run the same list: names, every script and scene loads, pad mapping,
menu walk, and races, worlds and missions with kids who press nothing, hold one key or mash all of them. At Kid speed no kart may
need a rescue. `tools/export_check_linux.py` plays every track, world and mission in the packed game.

## Not verified, or known weak spots

- **Everything since 23 Dec 2026 was built in the cloud, without a graphics card and without sound.** Frame rates, sounds, voices and how it
  feels in motion are untested. The heaviest maps for the graphics card are Stadtrennen and Sofasprung (numbers in docs/GRAPHICS.md).
- `check.ps1` and `export.ps1` have not run on Windows since this work began.
- The houses of Spielzeugstadt are plain until the nicer ones from the PC are pushed.
- Real controllers in the new modes; two players on one keyboard are tested with simulated keys only.

## The 5-minute couch test

Plug in both controllers first. Sit so that he is on the left.

1. **Minute 1, free drive, him alone.** Freie Fahrt, Weiter. He presses any button on his pad,
   leave "Kind", press A. Say nothing and watch: does he use the stick or the buttons? Does he find
   the horn? Does he drive into a star?
2. **Minute 2 to 4, one race.** Pause (Start), Menü, Rennen, Tempo "Kind", Gegner 3, Weiter. Both
   press a button. You switch your panel to "Profi", both press A.
   Watch: does he look at his own half? What does he do when a kart passes him? Does he notice
   that he cannot crash?
3. **Minute 5, the finish.** Let him press the button on the finish screen himself.
   Does he pick Nochmal?

Write down, right after:

| Question | Answer |
| --- | --- |
| Stick or buttons? | |
| Did he look at his half? | |
| Did he ask for another race? | |
| What made him laugh? | |
| Where did he give up or get bored? | |
| What felt wrong for you in Profi mode? | |
| Too loud, too quiet, annoying sounds? | |

Tell Claude the answers by voice; they become the tuning list.

## What is next

The list at the top of this file, then what the couch tests show. More maps can wait: BACKLOG.md has the ideas.

## Notes for the next Claude session

- Read CLAUDE.md first. The Godot MCP server is configured in `.mcp.json` and loads at session
  start; this session used the Godot command line instead.
- Tuning knobs are listed in CLAUDE.md under "Common jobs".
- Screenshots need a visible window: a covered or minimised window returns a stale picture.
- Leak notices when Godot quits (`resources still in use at exit`) come from sounds still
  playing; they are not script errors and the checks ignore them.
- `tools/.venv` and `tools/.cache` (1.1 GB of cut-out models) are not in git. Recreate with
  `python -m uv venv tools/.venv --python 3.12` and `uv pip install "rembg[cpu]" pillow numpy`.

### Lessons from the art rounds (6 to 10)

- The asset lessons are also in the global skill `local-game-assets` (`~/.claude/skills/`, outside
  the repo, with copies of the reusable scripts) so other games benefit. Add new lessons there too.
- Pick the tool by the job: Codex for four matching views; Pixal3D (local ComfyUI) for round,
  soft toys; Blender from simple shapes for blocky Duplo toys; FLUX.2 klein (local) for
  portraits, textures and small edits of one view. FLUX turnaround sheets fail.
- FLUX follows the reference picture closely. A wrong-looking result usually means the
  reference looks like that (the "fox" is a brown plush). Add a word hint only where the name
  matters (`HINTS` in `make_portraits.py`). Put transparent references on white first.
- ComfyUI scripts use a server that is already running. If Johannes has ComfyUI open and closes
  it, the run dies halfway: rerun only the missing ids.
- FLUX takes about 40 s per 768 px picture on the RTX 4070 (it swaps the text encoder);
  Pixal3D 5 to 10 minutes per model. Run them one after another, never two GPU jobs at once.
- Pixal3D textures come out dark: the colour match only brightens. Vehicles are sized by length.
- Godot: vertex colours need `vertex_color_is_srgb = true`, or they look washed out. AgX at its
  default contrast makes everything pastel. Kenney kits colour everything through one
  `Textures/colormap.png` per kit.
- Never read photos directly: contact sheets are enough to see what is in them. The 37 photos
  in `photos/toys/` show 8 toys; the unlisted ones are side and top views (good references).
