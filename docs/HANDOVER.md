# Handover

Updated 26 Dec 2026. What is current comes first; the rounds before the twenty-sixth are in [HANDOVER_HISTORY.md](HANDOVER_HISTORY.md).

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

## 25 Dec 2026: the Leitstelle, the control room of the Einsatz (cloud session)

![](img/leitstelle-2026-12-25.jpg)

On the Einsatz page "Spiel" offers **Fahren** (as before) and **Leitstelle**. Sketch: `docs/mockups/leitstelle.png` (B was built).

- **Left:** the real town from above. A call is a bubble with a live picture of who needs help. **Right:** a big live camera.
  **Below:** the vehicles. Left and right move a frame in the player's colour, the button of the garage sends.
- The vehicle **drives there by itself** (dotted line on the map) and does its job on the big screen: 20 of the 24 jobs of the Einsatz.
  A vehicle on its way home can be sent again at once. A wrong pick only honks, and the right vehicle blinks.
- **Two players:** while somebody calls, the kid goes on helping with the job on the screen (left and right) and the grown-up sends;
  when nobody calls, both help. The frame shows who moves what.
- **Six calls an evening**, others every time, two at once with a grown-up at the desk, one at a time for kids alone. Then it is evening
  and the garage sleeps. About 4 to 6 minutes. An unanswered call: the right vehicle blinks after 9 s and leaves after 15 s (16 and 30 s with
  a grown-up).
- Code: `scripts/dispatch/` (`Dispatch` extends `Explore`, `DispatchDesk`, `DispatchMap`, `DispatchSmoke`), `scenes/dispatch.tscn`. Not
  from the control room: the runaway baby dinosaur and the building site (they need the driver, or one another).
- **Couch test:** does he look at the map or only at the camera? Does he want to send the vehicles himself? Then give him the desk
  alone (one player).
- **Not tested:** the frame rate on the PC (two pictures of the town while a call rings).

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

## 24 Dec 2026: a seventh evening: the dinosaurs (cloud session)

![](img/kiez-einsatz-7-2026-12-24.jpg)

- **Wobbly egg (Krankenwagen):** a stegosaurus' egg rides home on a cushion on the ambulance's roof, over five speed bumps. Left
  and right hold it up. When it falls it flies high, and two babies running behind with a jump sheet throw it back; at the
  middle bump that always happens. In the nest it hatches, and the baby jumps straight back onto the roof.
- **Flowers (Polizei):** a triceratops sits on the level crossing, the train has to wait. A thought bubble shows which flower she
  would like, the police car stops at the right box and one flies to her frill. The wrong one makes her sneeze, and it lands
  on the car. With nine on she dances off the rails and the train comes through.
- **Slide (Feuerwehr):** the climbing tower's ladder is broken. The brachiosaurus walks along below, whoever stands over his head
  slides down neck, back and tail into the paddling pool. A second player pushes the pool. The last one is the T-Rex.
- Code `EggJob`, `FlowerJob`, `NeckJob`; models `tools/blender/build_dino_toys.py`; `TownTrain.wait_at()` / `go_on()` / `propped`
  let the real train wait at a crossing. New sound `slide`.
- **Exported game:** `tools/export_check_linux.py` packs the game with the Windows settings and plays tracks, worlds and missions
  in it (needs the Linux export template in the cloud).
- **Couch test:** does he let the egg fall on purpose? Does he match the colours, or try every box?

## 24 Dec 2026: a sixth evening: the big building site (cloud session)

![](img/kiez-einsatz-6-2026-12-24.jpg)

- **One evening, one house.** The three missions build on each other: what one has done, the next one finds.
- **Digger, the pit:** swings heap after heap of earth into the tipper. Under the last one somebody snores: a mole. Every press
  honks, at the fifth he jumps up, a helmet falls on his head, and he is the foreman from now on.
- **Concrete mixer, the floor:** left and right swing the chute, the concrete rises where it lands. Then nobody can wait until it is
  dry: every press sends the next toy through it, and the prints stay (duck, frog, paw, dinosaur, heart, and the mole on his belly).
- **Crane, the house:** eight parts swing on the hook over the place that glows, they go down and click by themselves. Once a cow
  hangs on the hook. At the end the house opens its eyes and everybody moves in.
- **How it is built:** `BuildingSite` is the place all three share (`become(Stage)` shows what is already done, also when a single
  mission is started); jobs `PitJob` (extends `DigJob`), `MixerJob` (`concrete.gdshader`: level per column, heap, prints), `CraneJob`;
  models `tools/blender/build_site_toys.py`; garage `RescueGarage.FLEETS["site"]`; karts `betonmischer`, `kran` (`missions_only`).
- **Fans' stands:** on Gartenrunde and Sandburg-Strand their corners stood on the road; `_add_life` now moves them out. Found with the
  new `tools/lane_check.gd`, which lists scenery that sticks into the driving lane.
- **Couch test:** does he see that it is the same house every time? Does he say "nochmal" at the prints?

## 24 Dec 2026: a fifth evening: flag thief, mad traffic light, foam (cloud session)

![](img/kiez-einsatz-5-2026-12-24.jpg)

- **Flag thief (Krankenwagen):** a pteranodon stole the castle's flag. The driver jumps onto the hospital's roof into the rescue
  helicopter and flies after it over the whole town; what the thief drops hangs on his rope. At the nest it turns out that its
  baby was cold: it gets a blanket, the king gets his flag back.
- **Mad traffic light (Polizei):** it pulled its own plug. Left and right wave the traffic through, car by car (and a T-Rex, a
  snail, a bathtub). Every horn is a note of "Alle meine Entchen"; when the light works again it conducts the whole song.
- **Foam (Feuerwehr):** a soap bottle fell on the car wash. The hose melts the foam, in every heap sits a toy with a foam beard,
  soap bubbles lift them up, every key press pops one and the toy falls into soft foam.
- **Fixed:** the car wash stood across its street since the first version of the town, its walls blocked the lanes.
- Code `HeliJob` (`castle_flag.gdshader`), `LightsJob`, `FoamJob` (`foam.gdshader`); models `tools/blender/build_fifth_toys.py`;
  the helicopter is `data/karts/heli.tres` (`missions_only`). New sounds in `make_sfx.py`: rotor, screech, whistle, fizz.
- **Couch test:** does he recognise the song? Does he wave left and right on purpose, or just press?

## 24 Dec 2026: a fourth evening: moon rocket, long scarf, lost teddy (cloud session)

![](img/kiez-einsatz-4-2026-12-24.jpg)

- **Rocket (Feuerwehr):** pump fuel until eight lamps glow, count down from ten (every press brings the next number), then each
  player steers his own rocket through smiling stars to the moon and it comes home on a parachute.
- **Brachiosaurus with a cold (Krankenwagen):** drive round him, every round winds the knitted scarf once more round his neck.
  Then he sneezes, everybody tumbles, and out flies the bee that was in his nose.
- **Lost teddy (Polizei):** slide a magnifying glass over barrels, boxes and bushes. Frog, hedgehog, duckling and friends peep out;
  the teddy is always in the last one, asleep.
- **Order of the evenings:** helpers, helpers, yard, helpers, helpers, then from the start (by `sort_order` of the missions).
- Code `RocketJob` (with `RocketFire`, shared with the Sternenbahn, and `space_shell.gdshader`), `ScarfJob` (`scarf.gdshader`),
  `SearchJob`; models `tools/blender/build_mission_toys.py`.
- **Couch test:** does he count along? Dad can say the numbers aloud, the game only beeps.

## 24 Dec 2026: the yard's evening, three more Einsätze (cloud session)

![](img/kiez-einsatz-3-2026-12-24.jpg)

- **A third evening with its own garage** ("Bauhof": digger, tractor, bin lorry; orange lights, no siren, no emergency number).
- **Digger:** rocks lie on a triceratops' nest. The arm swings left and right, scoops and tips by itself into the tipper; under
  the rocks lies the egg, every key press makes a crack, the baby jumps out.
- **Tractor:** the bus with his plush animals is stuck in the mud. Every press is a tug, left and right in turns pulls best;
  it comes out with a plop and the mud lands on everybody, on the screen too.
- **Bin lorry:** the full container has the hiccups. He drives left and right and catches what flies out with the lorry's mouth.
  At the end the lorry burps.
- Digger and bin lorry are for the Einsatz only (`missions_only` in the kart's `.tres`), not in the race menu.
- **How it is built:** `MissionDef.fleet` picks the garage (`RescueGarage.FLEETS`); jobs `DigJob`, `PullJob`, `CatchJob`; models
  `tools/blender/build_yard_toys.py`. The evenings go round: helpers 1, helpers 2, yard.
- **All Einsätze:** the pull toward the goal starts after 24 s of one drive (was 40), for kids who hold one key.
- **Couch test:** which of the nine does he ask for again? Does he find out by himself that left-right-left-right pulls best?

## 24 Dec 2026: Sandkasten, everybody fills one jar (cloud session)

![](img/sandkasten-2026-12-24.jpg)

- **New arena**, picked like a world: Entdecken, then "Sandkasten". Bricks pop out of the sand, everybody drives through
  them, they fly into the family's jar. After 90 seconds the bricks build a figure (duck or toadstool, dinosaur or elephant,
  rocket or fire engine: the more bricks, the bigger). There is always one; nobody loses and no player's number is shown.
- A mole with a helmet throws bricks and ducks when a kart comes; golden bricks count five; in the last 15 seconds it
  rains bricks. Traktor and Bauarbeiterin drive along and help, slower than the players.
- **A kid who gets no brick for a while** reaches farther and the next bricks pop up beside him (holding one key all the
  time: 45 bricks in a round, 9 without this).
- Code `scripts/arena/` (`BrickArena` extends `Explore`; `BrickFigure` holds the figures as simple shapes); the sandbox is
  built by `tools/build_sandbox.gd`. A world with a game of its own names its scene in `mode_scene` (`WorldDef`).
  Pictures: `--mode=explore --world=sandkasten --shots=<folder> --quick=26 --stock=120 --figure=dino --sharp=0.5`.
- **Tune after playing:** `GOALS`, `HELPER_SPEED`, `SECONDS` at the top of `brick_arena.gd`.

## 24 Dec 2026: Bergab-Abenteuer, a race from A to B (cloud session)

![](img/bergab-2026-12-24.jpg)

- **New track** (sketch B): 1.96 km from a snowy summit (114 m) down to the lake. Piste with sledges and snowmen, ice cave,
  a spiral on a viaduct round a rock needle, waterfall, forest, a meadow with cows (and a side lane), the village, a splash
  through the lake, finish. About 3.5 minutes at Kid speed.
- **No laps:** the race ends at `finish_s` in the track's `.tres`; the screen shows five dots, one per stage, instead of laps.
- **Behind the finish a cable car** carries everybody back up in 16 seconds (free drive, or `--laps=2`).
- Builder config `"bergab"` in `build_round_track.gd`; still parts `tools/track_alpine.gd`; what moves
  `scripts/track/alpine_life.gd`; shaders `alpine`, `brook`, `ice`, road materials 33 to 37; light `Look.ALPINE`. Music
  "Downhill Yodel" (`map_music.py bergab`).
- **Not tested:** frame rate on the PC (this is the biggest outdoor map so far), and nobody has heard the music.

## 24 Dec 2026: three more Einsätze (cloud session)

![](img/kiez-einsatz-2-2026-12-24.jpg)

- **Cat in the tree (Feuerwehr):** left and right turn the ladder, the cat climbs onto the basket and rides down.
- **Ducks on the street (Polizei):** the duck family follows him across while the cars wait.
- **T-Rex with toothache (Krankenwagen):** brush left and right, he rinses, then roars with shining teeth.
- **Every evening is different:** one mission per vehicle, the next evening another one (`Game.evening_missions()`).
  For checks: `--evening=N`, `--mission=<id>`; one job is `LadderJob`, `DucksJob`, `BrushJob` in `scripts/rescue/`.
- **Couch test:** does he say who has to come before he sees the vehicles? Does he laugh at the T-Rex or is the roar too loud?

## 24 Dec 2026: the open living room looks lived in (cloud session)

![](img/entdecken-wohnzimmer-2026-12-24.jpg)

- **Same room, same colours, same driving:** all 92 solid boxes are identical to before (compared by script), and so are the
  hiding places, friends and parking spots. Only what stands on them is new.
- **New:** padded sofa with cushions, throw and popcorn; play kitchen with a glowing oven; workbench with a tool wall; tent
  with folds, pennants and fairy lights; dad's desk with a cartoon on the screen; laid dining table with velvet chairs;
  real shelves; clear box full of bricks; striped bench on the veranda; rattan lamp.
- **Invented, not in the real room:** the giraffe that measures how tall he is, and the world map on the play corner's wall.
  To take them out: delete `_play_wall` from the list in `_dress()` and rebuild.
- **Bedtime:** dusk over the river with moon, stars and lit windows; the tent glows (`RoomEvening`, `river_evening.gdshader`).
- **Fixed:** a friend who gets the last thing finishes his jump for joy before he falls asleep.
- **Fixed on all tracks with a jump:** a fast kart that left the ground one frame before the lip skipped the big leap
  (`LIP_GRACE` in `kart.gd`; found by the full check, replay: Spielplatz, `--seed=266387`).
- Built by `tools/open_room_decor.gd` (one mesh, 345,000 triangles), called from `build_open_room.gd`.
- **Not tested:** frame rate on the PC.

## 24 Dec 2026: the Kurvenkurs is a farm (cloud session)

![](img/kurvenkurs-farm-2026-12-24.jpg)

- **Theme chosen by Johannes** (sketch A, Bauernhof). The route, stars, arrows, jump, train and side lane are unchanged.
- **Road:** a field track with loose straw between long straw rolls (`feldweg`, materials 31 and 32 in `road.gdshader`).
- **Buildings and fields:** red barn with silo and weathercock, windmill, henhouse, hay wagon, corn with a scarecrow and
  a crow, a ploughed field where his Traktor goes round, hay stacks where the side lane had brick towers.
- **Animals:** 4 cows, 5 sheep, 4 pigs in the mud, 3 horses, 6 hens. They graze, turn their heads after the karts and
  call (moo, baa, oink, cluck, neigh; one voice per kind, at most every 5 seconds).
- Still parts: `tools/track_farm.gd` (config key `"farm"`); what moves: `scripts/track/farm_life.gd`; animals:
  `tools/make_farm_toys.py` -> `assets/models/farm/`; voices: `tools/make_sfx.py --only farm_animals`.
- **Not tested:** frame rate on the PC, and whether the animal voices sound right (made by calculation, nobody has heard them).

## 24 Dec 2026: Kiez-Einsatz, rescue missions in Spielzeugstadt (cloud session)

![](img/kiez-einsatz-2026-12-24.jpg)

- **New mode "Einsatz"** (red card with the siren in the menu). The phone rings, he picks the vehicle, drives there with
  siren and blue lights along golden arrows, does the job with left and right, drives home. After three missions the
  garage closes and the town sleeps. About five minutes. No timer, no score, no losing, nothing waits for a press.
- **Bakery (Feuerwehr, 112):** aim the hose, flames become smiling clouds, a rainbow; then the wall goes up brick by brick.
- **Swing (Krankenwagen, 112):** the bunny fell off, hops into the ambulance, gets three big plasters in the hospital
  and bounces on the bed until the balloons fly.
- **Baby dinosaur (Polizei, 110; the second player rides the police motorbike):** it follows the police car home. Too far
  ahead, and it sits down and calls; the arrows then lead back to it. Each time it learns to run faster.
- **Hospital, dinosaur museum, swing and the bakery's front** stand in the town now, in Entdecken too
  (`scripts/explore/town_landmarks.gd`). The other houses are untouched: the nicer ones from the local session are only on
  Johannes' PC and must still be pushed.
- **A new mission** is one `.tres` in `data/missions/`: caller, place, vehicle, job (`hose`, `plaster`, `follow`). A new kind
  of job is one script next to `scripts/rescue/hose_job.gd` (`RescueJob`), listed in `RescueJob.KINDS`.
- **He always arrives:** the pull is stronger than in Entdecken, and after 40 seconds of one drive it slowly wins over a
  held key (`OpenAssist.insist`). Checked with a kid who holds one key all the time and with one who mashes buttons.
- Models: `tools/blender/build_rescue_toys.py` -> `assets/models/rescue/`. Pictures without playing:
  `--mode=rescue --mission=<id> --shots=<folder>`.
- **The rare crash in the checks is explained and guarded.** Both crash reports point at the same place: Godot 4.7's sound
  thread reads the volume of a 3D sound that the main thread has just freed. `Game._process` now waits for the sound thread
  once a frame. With a machine under heavy load: 2 crashes in 66 runs without it, none in 66 with it. That fits, but is
  too few to prove it.
- **Not tested on the PC:** frame rate, how loud the siren is on the projector, `check.ps1` on Windows.

**Five-minute couch test for the Einsatz**

| Watch | What it tells us |
| --- | --- |
| Does he understand the phone's picture without a word from you? | If not, the picture has to show the accident happening |
| Which vehicle does he pick first? | A wrong one only honks. Does he look at the flashing one next? |
| Does he follow the golden arrows, or drive where he likes? | Where he gets lost: note the place in the town |
| Does he find out by himself that left and right move the hose and the plaster? | If he waits, the game does it slowly for him; that must not feel like watching a film |
| The baby dinosaur sits down and calls: does he turn round for it? | If he does not notice, it needs to call louder |
| Which mission does he ask for again? | That one gets the next ideas from the backlog |

## 24 Dec 2026: the Gartenrunde is a full garden (cloud session)

![](img/gartenrunde-2026-12-24.jpg)

- Same road. New round it: our house with shutters and a tiled roof behind the terrace, a parasol table, board fence with
  sunflowers, a vegetable patch with a scarecrow, flower beds, toadstools, a picnic and a swing with his toys on it.
- All in `tools/track_garden.gd` (config keys `house`, `fence`, `patch`, `beds`, `things`, `swing`, `picnic`), built from the
  models of "Garten entdecken". The toys are placed by `GardenLife` at run time.

## 24 Dec 2026: Rennwagen, Krankenwagen and Zug are new (cloud session)

![](img/new-vehicles-2026-12-24.jpg)

- **Rennwagen:** a single-seater with wings, side pods, number 7 and slicks, in the player's colour (was Kenney's).
- **Krankenwagen:** checks, hearts, 112, a teddy on the stretcher. The roof on its hinge (horn) is glass now, so the
  driver can be seen when it is shut.
- **Zug:** still green and navy like the toy, now a steam engine with a face, bell, coal and six spoked wheels.
  Steam comes out of the chimney (horn).
- **Buggy, Feuerwehr, Rakete, Badewanne:** their rims were hidden behind a black disc; now you see the spokes. The Kart
  was left as it is (local session).
- All in `tools/blender/build_open_karts.py` (Blender needs `numpy`). `tools/vehicle_sheet.tscn` takes `--only=`,
  `--yaws=`; `tools/look_shot.tscn` takes `--vehicles=`.
- The old models are gone (owner's OK, 24 Dec 2026): `assets/kenney_car_kit/` and `models/toys/zug.glb`.
  `models/toys/krankenwagen.glb` stays, it stands in the Wohnzimmer.
- **Co-op check:** the rope's pull itself is measured now too; with too few comparable stretches the speeds alone
  could fail a good run.

## 24 Dec 2026: Piratenbad (cloud session)

![](img/piratenbad-2026-12-24.jpg)

- **New track** (716 m, 4 laps, about 5 minutes at Kid speed) from the third sketch of 23 Dec: up a stack of towels
  onto the bathtub's rim, over a plank onto the pirate ship, a jump off its bow into sponges, through the turning drum
  of the washing machine, over a step stool (small jump) and through three rolls of toilet paper.
- **Bath toys** (`assets/models/bath/`, built by `tools/make_bath_toys.py`): shark, whale, octopus, ducks, parrot.
  `BathLife` moves them, plus bubbles that pop when a kart drives into them, cannons that shoot bubbles, the drum with
  its washing, tap, shower and the crew's hats. Nothing has a collider, nothing is built in headless runs.
- Room, tub, ship and furniture: `tools/track_bath.gd` (config key `"bath"`, shapes shared with `TrackRoom`). Walls and
  floor: `tiles.gdshader`. Road surfaces 26 to 30 in `road.gdshader` (mosaic, towel, enamel, sponge, tissue). Light
  `Atmosphere.Look.BATH`. Music "Bathtub Buccaneers" (`map_music.py piratenbad`).
- 4 new Piratenbad races in `check.ps1`.
- **Not tested on the PC:** frame rate with two players.

## 24 Dec 2026: "Garten entdecken" (cloud session)

![](img/garten.jpg) ![](img/garten-nacht.jpg)

- **Third Entdecken world** (layout A, chosen by the owner; sketch in `mockups/garten.png`): a big oak with a tree
  house. A ramp winds up round the trunk into the hut, a long yellow slide leads down again. Round it: terrace with
  the house (start and bedtime), vegetable patch to weave through, bean tunnel, hedge maze, washing line, pond with
  a bridge (instead of the sketched jetty: no dead end), lawn sprinkler with a rainbow, pile of leaves, flower beds.
- **Lives there:** frogs hop over the bridge, the hedgehog rolls up when a kart comes near, leaves fly, flowers bend
  aside, bees, butterflies, gnomes. Bedtime: fairy lights, wall lamps, fireflies.
- **8 new lost things** (kite, rubber boot, shovel, ball, duck, watering can, carrot, strawberry); Hasi, Schnecki and
  Robbie wait for three of them. `FindBox` takes its slots from the loaded world now.
- World: `tools/build_garden.gd` (uses the town builder's helpers) -> `scenes/worlds/garten.tscn`; what moves:
  `scripts/explore/garden_world.gd`; models: `tools/make_garden_world.py`; pictures of lost things: `tools/find_icons.gd`.
  Music "Under the Oak" (`map_music.py garten`).
- **Bug fixed, also in Spielzeugstadt:** on the open worlds' bridges the kart did not feel the ground (gas ignored,
  half steering). The bridges' faces are wound the other way round; the kart's ground ray sees both sides now.
- 9 new Garten scenarios in `check.ps1`.

## 23 Dec 2026: Sternenbahn (cloud session)

![](img/sternenbahn-2026-12-23.jpg)

- **New track** (738 m, 5 laps, about 6 minutes at Kid speed): a glowing rainbow road through toy space, laid like a
  cloverleaf. It crosses itself three times and goes round a planet in each leaf. Two long jumps, the
  second over Saturn's ring; coloured hoops and a star gate to drive through. Nobody can fall off.
- **Space toys** (`assets/models/space/`, built by `tools/make_space_toys.py`, no paid tools): sleeping moon, Mars,
  Saturn, Earth, three aliens, teddy astronaut, rocket, flying saucer, smiling stars. `SpaceLife` moves
  them: planets look after the nearest kart, aliens hop and wave, the rocket takes off when karts pass
  the start, flies a round and lands.
- Station, landing pad, gates, islands: `tools/track_space.gd` (config key `"space"`). Road: style `regenbogen`
  (`MAT_RAINBOW`, `MAT_NEON` in `road.gdshader`). Light `Atmosphere.Look.SPACE`, sky `space.gdshader`. New toy
  colour kind `Surf.GLOW` (lamps, neon). Music "Twinkle Rocket" (starts with "Twinkle, twinkle, little star").
- **Garden gnomes** of the Gartenrunde are new models (`tools/make_garden_toys.py`); their heads follow the karts.
- Scenery moves every drawn frame now (physics interpolation is off below the track, on for karts).

## 23 Dec 2026: the Christmas room (cloud session)

![](img/weihnachtsrunde-2026-12-23.jpg)

- **Weihnachtsrunde, same road, a full room:** gingerbread village on cotton-wool snow with his toys skating on the
  pond, gingerbread castle, brick fireplace with stockings, snow globe, Advent wreath, candle arches and stars in
  the windows, nutcrackers and snowmen that look after the karts, a rocking horse, and Santa's sleigh that
  flies round the room.
- Still parts: `tools/track_xmas_room.gd` (config key `"xmas_room"`); what moves: `scripts/track/xmas_life.gd`;
  figures: `tools/make_xmas_toys.py` -> `assets/models/xmas/` (no paid tools). `LivingRoom.build` takes wallpaper colours.
- **Fairer co-op check:** the magic rope's pull is now measured on the same stretches of road with and without it.
  Before, one seed in about ten failed by bad luck. 16 seeds: the kid is up to 13 % faster on the rope.

- **One crash in the checks** (Gartenrunde, seed 466328): explained on 24 Dec, see Kiez-Einsatz above. `check_linux.py`
  prints the crash report if it ever comes back.

## 23 Dec 2026: the Riesenrunde is a fairground (cloud session)

![](img/riesenrunde-2026-12-23.jpg)

- **Same road, new surroundings:** a Ferris wheel (his toys ride in it), a carousel with jumping horses, a swing
  carousel, a dragon roller coaster that waits in its station and then crosses over the road twice, a circus
  tent, booths with giant ice cream and popcorn, garlands over the road, hot-air balloons.
- Still parts: `tools/track_fair.gd` (config key `"fair"`); what moves: `scripts/track/fair_life.gd`; horses, dragon
  and sweets: `tools/make_fair_toys.py` -> `assets/models/fair/` (no paid tools). No colliders anywhere.

## 23 Dec 2026: Dino-Vulkan (cloud session)

![](img/dino-vulkan-2026-12-23.jpg)

- **New track** (776 m, 4 laps, about 5 minutes at Kid speed): over the river, once and a half round the
  volcano up to its rim, jump over your own road, down the back of a giant skeleton and out through its
  jaws, past the nest, through the river, under a brachiosaurus.
- **Dinosaurs** (`assets/models/dinos/`, built by `tools/make_dinos.py`, no paid tools): brachiosaurus, T-rex
  (roars when a kart comes near), triceratops, stegosaurus, pteranodons that fly, hatchlings that pop out
  of their eggs. `DinoLife` moves them; also lava lake, smoke, an eruption every 13 seconds or so.
- Landscape, river, bones and nests: `tools/track_dino.gd` (its config key `"dino"` in `build_round_track.gd`).
  Shaders: `lava.gdshader`, `jungle.gdshader`; light `Atmosphere.Look.JUNGLE`; music "Dinosaur Stomp".
- **Menu:** from nine tracks on there are two rows of track buttons. The Entdecken buttons show a picture of each world.
- **Cleaned up** (owner: "delete everything unused"): the Kenney mini characters, old kart models, unused
  Kenney track parts and icons. Kept: `kenney_car_kit/race*.glb` with its textures (the racing car's source).

## 23 Dec 2026: new vehicles (cloud session)

![](img/vehicles-2026-12-23.jpg)

- **Four new ones to sit in:** Buggy, Feuerwehr (honk: blue lights), Rakete (honk: a looping),
  Badewanne with foam and a rubber duck (honk: it hops). The computer toys drive them too.
- **Kart, Oldtimer and Motorrad remodelled**; all three, the Buggy, the Rakete and the Badewanne take the player's colour.
  The racing car is unchanged (local session).
- All seven come from `tools/blender/build_open_karts.py` (Blender, no paid tools). A material in the colour of
  `paint_key` takes the player's colour (`KartPaint` now also handles plain materials).

## 23 Dec 2026: Wohnzimmer rebuilt (cloud session)

![](img/wohnzimmer-2026-12-23.jpg)

- **New route over the furniture** (904 m, 3 laps, about 4 1/2 minutes at Kid speed): up a giant ruler
  lying on stacks of books, along the sofa, off its armrest into a heap of cushions (teddy cheers),
  through the play-rug town, up a wooden bridge onto the coffee table, off its end, back through the
  camp under the table, under the bridge, round the jack-in-the-box. No side lane any more.
- Still things: `tools/track_room.gd`. Moving things: `RoomLife` (wooden train, television with a
  cartoon, robot vacuum with Hasi, jack-in-the-box that pops up when a kart comes, fairy lights).
- Colours follow the decision "Room colours"; new light `Atmosphere.Look.COZY_ROOM`. Entdecken's living
  room is unchanged.
- The builder can make several jumps per track now (`"more_jumps": [[s, height], ...]`).
- **To do on the PC:** `check.ps1`, frame rate with two players on this track, export.

## 23 Dec 2026: two new tracks and five laps (cloud session, PR #11)

![](img/new-tracks-2026-12-23.jpg)

- **Every race has 5 laps now** (owner: races were over too fast); a Pokal race has one less, so 4.
  Default in `TrackDef.laps`; a single track can have its own `laps` in its builder config. At Kid
  speed that is about 2 minutes on Kurvenkurs and 5 to 6 on the long tracks (Riesenrunde,
  Spielplatz, Sandburg). Test runs race at most 3 laps unless `--laps=N` says so.
- **Spielplatz-Runde** (738 m): up the climbing net onto the tower, over the road that later comes
  back out under it, then the open slide or the **tube slide with a looping** (right side; a ride like
  `LoopRide`: `TubeRide`), seesaw jump, swings over the road, once round the big tree, wobbly bridge
  over the pond. Still things: `tools/track_play.gd`; moving things: `PlayLife`.
- **Sandburg-Strand** (697 m): along the waves, out on the pier round the lighthouse, up onto the
  giant sandcastle and round its corner on the wall, jump off the wall over the moat, round the beach
  umbrella, back in through the gate under the wall road, through the courtyard, over the drawbridge
  and the dunes. Builder: `tools/track_beach.gd`; sea, palms, crab, gulls, boats, duck: `BeachLife`;
  the coast line is one formula in `Shore` and `shore.gdshaderinc` (keep both the same).
- Both have their own music (Slide and Swing, Sandcastle Samba) in `tools/map_music.py`.
- **Fixed on the way:** tiny black dots with a white haze in grass (colours a little below zero in
  the shaders).
- **To do on the PC:** the same as for the graphics round below: `check.ps1`, frame rate with two
  players (also on Sandburg-Strand), export.

## 23 Dec 2026: Graphics round (cloud session, PR #10)

![](img/graphics-2026-12-23.jpg)

- **Everything you see is redrawn, nothing you drive on is changed:** real materials (asphalt, wood,
  cloth, plush, stone), deep grass, leafy trees and hedges, far mountains and woods, new skies, clear
  water, rounded toy bricks, a new start gate. How it works: [GRAPHICS.md](GRAPHICS.md).
- **Waldkurs** is an autumn forest with an earth track, logs and campfires. Its old tiles stay
  underneath, invisible, as the driving surface.
- **Spielzeugstadt:** lawn, streets, bridges, trees and hedges are dressed at load. `build_town.gd`, its
  scene, the houses and the racing car were not touched (local session).
- **Effects:** boost jets, tyre smoke and dust, skid lines, soap-bubble shield, golden stars, moving turbo arrows.
- **Exit hang fixed:** leaving the game while shaders still compile could hang (engine bug).
- **To do on the PC:** `check.ps1`, the export, and the frame rate with two players on the projector
  (`--perf=1`, read `quality_step`). It could not be measured in the cloud (no graphics card there);
  `SmoothPlay` lowers the quality by itself if it is too slow.

## 12 Dec 2026: Map themes and gameplay cues

- Each race track and each Entdecken world has its own loop. Rennen, Pokal, time trial and free drive select the theme of the loaded track. Races with a last lap cross-fade into the faster recording of that track's theme.
- Kurvenkurs keeps the approved Push and Go. Waldkurs plays Pinecone Parade, Riesenrunde plays Big Wheel Bounce, Wohnzimmer (race) plays Cushion Hop, Gartenrunde plays Watering Can Sprint, and Weihnachtsrunde plays Tinsel Express.
- Wohnzimmer (Entdecken) plays Little Things and Spielzeugstadt plays Town Trolley. The menu has the quieter Push and Go arrangement and Gute Nacht has the music-box lullaby.
- Track stars and free-drive rings use the approved pickup chime. All kart boosts, including items, arrow pads, drift and trick boosts, share the approved wind-up cue. Arrow pads play it once through the kart. Shield hits keep their own sound.
- The Kurvenkurs theme, star and turbo WAVs match the audition files byte for byte. `tools/make_music.py` and `tools/make_sfx.py` regenerate the audio. The scores for the seven new themes are in `tools/map_music.py`.
- Focused Godot checks confirmed all eight theme selections and loop modes, the six final-lap arrangements, the music switch and gameplay cues. The updated `builds/ToyRacer.exe` passed a two-player Waldkurs race and Spielzeugstadt through Gute Nacht. Projector listening is pending.

## Twenty-ninth round (6 Dec 2026): owner's couch test

- **The big-headed figures are gone:** they were not in any vehicle but the cheering crowd by the
  start line (Kurvenkurs, Wohnzimmer, Riesenrunde, Gartenrunde), 8 Kenney Mini Characters incl.
  the alien and the robot. `living_room.gd` `crowd()` now puts 8 of our own toys there (2.8 m,
  hopping); the four tracks are rebuilt. Nothing in the game loads `assets/characters/kenney_mini/`
  any more (files kept; deleting them needs the owner's OK). DECISIONS "Drivers" updated.
- **Kart first, then the driver:** on the selection screen the vehicle row is now the top row and a
  new player starts on it (`PlayerSlot.ROW_ORDER`; row numbers inside stay driver 0, kart 1).
  `menu_check.gd` follows the new order.
- **Toy vehicles are vehicles:** Polizei, Flieger, Duplo-Flieger, Jumbo, Traktor and the toy
  Motorrad are picked in the vehicle row, after the karts; then the driver row is empty, grey and
  skipped. The driver row lists only toys that sit in a kart. Data unchanged (still drivers with
  `is_vehicle`); `PlayerSlot` builds the combined row. Open: the vehicle row now has two
  "Motorrad"; owner: the toy one is now "Polizeimotorrad".
- **Owner liked Spielzeugstadt** (Entdecken in town): worth more of it.
- **Checks:** run on Linux in a cloud session (no PowerShell there): parse, input and menu checks
  pass, plus the kid races listed in the commit. `check.ps1` on the PC is still to be run.

## Twenty-eighth round (1 Dec 2026): vehicles, Gartenrunde, Weihnachtsrunde, Spielzeugstadt

Pictures of everything below: [img/shots-2026-12-01/](img/shots-2026-12-01/).

- **Checks first:** `check.ps1` on main (PR #4) failed once: the co-op rope check needed 40 % rope
  time, and in one seed the test dad sat behind the kid most of the race. It now judges the rope
  only while dad is really in reach (`coop_help.gd`, rope tied 100 % of that time in every seed).
- **One Kart** (`data/karts/kart.tres`) replaces Kart Lila/Rosa/Gelb/Grün/Sand (the other four
  files are deleted, owner OK). Its body takes the player's colour in the selection screen, the
  race, the finish screen and Entdecken; AI karts get the colours nobody picked. `KartPaint`
  repaints only the body's own palette colour on a copy of the colormap, on the body mesh only,
  so frame, exhausts and wheels keep theirs. Saved picks of the old karts become the Kart.
  DECISIONS "Vehicles" updated. ![](img/shots-2026-12-01/kart-colours.jpg)
- **Rennwagen without helmet:** `tools/blender/remove_helmet.py` cuts the helmet out of Kenney's
  body mesh and closes the fin; the game uses `race-open.glb`. `tools/vehicle_sheet.tscn` shows
  every vehicle with a toy driver: no Kenney figure anywhere.
- **Roads that cross themselves** (the building block): the racing-line search weighs height
  (`Track.HEIGHT_WEIGHT`), so a kart under a bridge is never placed on it; every race smoke now
  checks this (`level checks ... faults=0`; with the weighting off Gartenrunde fails with 110
  faults). The round-track builder allows a crossing where one road is 2.6 m higher, builds the
  raised part as a deck on legs that keep off the road below, keeps walls under it low, and knows
  plateau hills, per-point heights and a printout of each point's distance. The chase camera
  ducks under a deck.
- **Gartenrunde** (340 m, 3 laps): a figure 8 that starts under the garden bench and later runs
  over it, watering-can jump, puddle that splashes, hose and molehill bumps, sprinkler, tulip
  tunnel, gnomes, terrace, hedge. ![](img/shots-2026-12-01/garten-on-bench.jpg)
- **Weihnachtsrunde** (422 m, 2 laps, evening light): present canyon, the road spirals 1 1/4
  times up round the Christmas tree (green garland with lights, 3.4 m per turn), jump onto the
  sofa, down the armrest, past the cat and the cookie plate, over the toy train's level crossing
  (`LevelCrossing`: bell and barriers; the train only crosses when no kart is coming, so nobody
  waits). **Not yet: the candy-cane looping** (next, BACKLOG). ![](img/shots-2026-12-01/xmas-presents.jpg)
- **Spielzeugstadt** (Entdecken, first version, `tools/build_town.gd`): curvy streets, a river
  with a wooden and a stone bridge (bridges come by themselves where a street crosses the river),
  roundabout with fountain, fire station (in and through), Duplo shop (in, turn, out), car wash
  (brushes, bubbles, a sparkle), car park with a ramp onto the roof, landmark houses, park with
  pond, 8 lost things and 3 friends. Pick it on the Entdecken options page under "Welt"
  (`data/worlds/`). `OpenMap` keeps a ground height per cell now. Later: castle hill, paint shop,
  train, the car park as a spiral. ![](img/shots-2026-12-01/town-wooden-bridge.jpg)
- **Checks:** 4 Gartenrunde, 3 Weihnachtsrunde and 4 Spielzeugstadt scenarios in `check.ps1`; all
  kid runs at zero resets. The bot finds all 8 things in town in about 2 minutes.
- **Loading screen** (`assets/ui/splash.png`): rendered again with all 21 toys as they are now
  (Koba's current model, the seven newer animals); layout in `tools/blender/render_splash_toys.py`.
- **Item key:** the box next to a held item already shows the player's fire key (E, Enter or the
  pad's X); pictures from test runs lacked it because the test input has no keys
  (`--input=keyboard` shows it). The watering can's spout was moved up: the camera flew through it.
- **Local jobs** (nicer models and textures for the three maps, Blender and ComfyUI on his PC,
  with where each one plugs in): [LOCAL_JOBS_2026-12.md](LOCAL_JOBS_2026-12.md).
- **Later the same day (owner's wishes):**
  - Loading screen sizes: Koba, Hasi, the motorbike and Bobo smaller, Springlöwe, Fuchsi, the
    T-Rex and the police car bigger (`render_splash_toys.py` layout). In the game the police car
    is bigger (`model_scale` 1.45) and the three Duplo people sit in the kart (0.72).
  - **Candy-cane looping** in Weihnachtsrunde (north straight): `LoopRide` (scripts/kart): the kart
    clicks onto the rail, rides round in 2.3 s, the camera watches from the side, drops off with a
    turbo. No steering, no physics: nobody falls out. `Track.loops`, builder key "looping"; the
    rail is built from the same path the karts ride. Every kid rides it every lap (checked).
    ![](img/shots-2026-12-01/xmas-looping.jpg)
  - Spielzeugstadt: **paint shop** (drive through, the Kart gets the next colour; `KartVisual.repaint`)
    and the **castle hill** (5.5 m, winding road, a castle with a courtyard; the police friend's toy
    car is up there now). Still later: tunnel, town train, car-park spiral (need roads under roads).
- **Evening round (owner: tunnel, town train, looping, castle road, water):**
  - Looping: a teardrop that winds sideways past itself (in on the right lane, out on the left)
    like a real coaster loop, with striped guardrails all round (`LoopRide.WIDTH`, `side_offset`).
  - Castle road "floating": the hill's triangles were wound the wrong way for drawing, so the hill
    was invisible from above. The hill is now one triangle mesh (drawn = collides), the road takes
    its height from the same triangles (`_mesh_h`).
  - Water: the river and the town pond use the race tracks' toon water (foam at the banks,
    ripples drifting downstream: `flow` in `toon_water.gdshader`); the garden puddle too.
  - Tunnel through the castle hill (`TUNNEL_Z`, `PORTAL_X` in `build_town.gd`): a cutting, stone
    portals, a roof the camera ducks under, lamps; road and rail side by side behind a low wall.
  - Town train (`TownTrain`, Kurvenkurs' engine and wagons): a 905 m rail round the town and
    through the tunnel, rail bridges over the river, 4 level crossings that close and ring. No
    collision; a kart on the rail is pushed gently aside.
- **Night round (owner: looping 3x longer and much higher, car park with a spiral):**
  - Looping: a round circle seen from the side, 17 m high (`radius` 8.5, `shift` 0,
    `LoopRide.WIDTH` 1), winding sideways so the way out runs beside the way in; a 4 s ride
    (`seconds` in the track's "looping"; was `LoopRide.SECONDS`), candy-cane towers with beams
    holding the top. (A stretched 24 m version first; the owner wants it round.)
    ![](img/shots-2026-12-01/xmas-looping-big.jpg)
  - Car park: two storeys (10 m), with a spiral tower beside it (`SPIRAL*` in `build_town.gd`). In
    from the north (a short street), 1 3/4 turns up round a striped core, then a bridge onto the
    roof with the sock. Solid under the first turn, so nobody drives under a low ramp.
    ![](img/shots-2026-12-01/town-car-park-spiral.jpg)
  - `OpenMap` has levels now: under a body in the group `deck` the floors below count too (one
    cell per floor, `levels`, `plane`). Everything else maps as before. Collision triangles face
    up when (b - a) x (c - a) points down (found the hard way: the first deck was invisible to rays).
  - Explore smoke: `--expect=<id>` (that thing must be found), `--leave=<id>` with `--found=8`,
    `--start_at=x,z,yaw,y`. Two new checks: a kid on gas up the spiral to the sock and home, and a
    button-masher inside the spiral (no helicopter). A rescue in a smoke run now prints what the
    kart touches; that found two old pockets: a 2 m slot beside the Duplo shop's shelf (shelf now
    wall to wall, counter against the wall) and the roof's square corners (diagonal railings).
- **Codex review of the two commits above, fixed:**
  - On the looping's rail a racer's place stands still (`Racer.tick` skips `progress.update`
    while riding and updates it once the kart drops off, `Kart.ride_ended`); before, the loop's far
    side made it look 17 m behind (wrong places, wrong catch-up). The kid stuck-watchdog
    (`Assist._watch_for_trouble`) rests during a ride.
  - A 9 m lead-in on the right lane (`lead` in the track's "looping", `LoopRide.lead_share`):
    karts click on before the way out comes down over the left lane, so nobody drives through it.
    The ride is 4.6 s. The support beams touch the rail now.
  - `OpenMap.open_spot` looks on the kart's own floor first (`SAME_FLOOR`), so the stuck-kart glide
    on the spiral never aims at the lawn below.
  - New check: a kid on gas from the car park roof down the spiral to the Duplo shop.
  - Not done: time-trial records are kept per track id only, so an old Weihnachtsrunde best time
    stays after the course change (the track is a day old; not worth a record version).
- **Couch test to do:** the bench crossing and the spiral at Kid speed (does he understand going
  under and over?), the sofa jump, Spielzeugstadt's bridges and the car-park spiral, and whether he
  ever sees the Christmas train cross.

## Twenty-seventh round (1 Dec 2026): code audit and small fixes

A full read of the code (kart and input, race and tracks and Entdecken, menus and tools) found no
crash and no break of the kid promise. `tools\check.ps1` ran on main after PR #4: everything passed
except the Kurvenkurs co-op race, which failed once in six runs because its limit was tighter than
its own noise. Fixed here, with the small things from the audit:

- **Checks:** the co-op limit matches the measured spread (`coop_help.gd` `smoke_report`). Every
  `--smoke` run prints `SMOKE seed=N`; `--seed=N` replays it exactly (two runs with the same seed
  gave the same numbers). `check.ps1` gives every track in `data/tracks/` a hands-off kid race, also
  one added later. The round-track builder now fails (exit 1) on a layout fault (hill in the side
  lane, side lane too tight, pond on the road) instead of only printing it.
- **Small bugs:** a kid kart that finished kept its boost limit; the tunnel caterpillar's eyes
  moved faster at high frame rates; a friend without a thing would have crashed Entdecken and a
  thing for a missing friend would have blocked bedtime (neither happens with today's room);
  the `--trace` helper printed twice as often as meant at 120 ticks.
- **Dead code removed** (nothing called it): `Game.driver_by_id`, `Game.COLOR_NAMES`,
  `Kart.is_protected`, `Track.wrap_index`, `ToyParts.box`, `drive_help` / `any_button` and the
  three hint texts of the input sources, `FindBox.is_lit`, `GoodNight.is_open`, four colour
  constants in the builders.
- **Docs:** this file starts with what is current; the rounds before are in
  [HANDOVER_HISTORY.md](HANDOVER_HISTORY.md). `tools/requirements.txt` lists the Python packages.

**Second half of the day (owner: "do everything"):**

- **Menu:** a seat that was joined and then left alone for 8 s gives way like a seat kept from
  the last race (`Menu.SILENT_SEAT`), so a key pressed by accident cannot block the start.
  From five tracks on, the track name sits under its outline (tried with 5 and 7 tracks).
- **Kart:** a rescue ends a running boost (`Kart.place`).
- **Code:** the headless checks moved out of the game scripts into `RaceSmoke` and
  `ExploreSmoke` (child nodes that only exist in a `--smoke` run). What a race and Entdecken
  did twice (screen halves, player audio bus, shadows for two views, rumble, soft bumps, pause
  button, kart dressing) is in `SplitScreen`. `race.gd` 965 -> 659 lines, `explore.gd`
  577 -> 368. Same seed, same race numbers before and after.
- **Speed:** the magic rope cost 2.2 ms a frame (measured, windowed co-op race); it now writes
  its two tubes into kept arrays: 0.25 ms, same picture. Pillow feathers share 4 materials
  instead of 36.
- **Track builders write the same file for the same track.** Godot gave every saved node a
  random id and unnamed nodes a build-wide counter, so each rebuild changed hundreds of lines.
  `TrackBuildCommon.stable_node_ids` and `name_unnamed` fix both. All five scenes were rebuilt
  once: only node header lines changed. A rebuild that shows a diff now means a real change.
- **Removed:** `tools/render_driver_refs.gd` (it only served the Kenney drivers), the two old
  copies in `.claude/worktrees/` and their branches.

Still open, in BACKLOG.md ("From the audit, 1 Dec 2026"): test helpers inside `coop_help.gd`
and `menu.gd`, `kart.gd` in smaller parts, more menu checks, the living-room builders, music
as OGG.

## Twenty-sixth round (1 Dec 2026): new tracks planned, Kenney drivers gone

Planned in a cloud session without Windows or Godot, so **`tools\check.ps1` has not run on
these changes. Run it first.**

- **Next to build (owner, 1 Dec 2026), in this order:** Gartenrunde (figure 8 over and under the
  garden bench), Weihnachtsrunde (spiral up the Christmas tree, jump onto the sofa, presents,
  candy-cane looping; a first version without looping is fine before Christmas), Spielzeugstadt
  (free roaming in a curvy town with river, bridges, castle hill, drive-in buildings).
  Mock-ups with height profiles: [docs/mockups/tracks-2026-12-01.html](mockups/tracks-2026-12-01.html)
  and one PNG per track in `docs/mockups/`. Spielplatz-Runde and Sandburg-Strand are wanted later;
  everything is in BACKLOG.md ("New tracks, 1 Dec 2026"), including the building blocks
  (self-crossing roads, auto looping, steeper slopes, open world with height) and the Blender jobs.
- **Kenney drivers removed:** the 8 Mini Characters (Alien, Bauarbeiter, Ben, Lena, Mia, Ritter,
  Robo, Tom) are no longer drivers: their `.tres` in `data/drivers/` and portraits are deleted. The
  models stay in `assets/characters/kenney_mini/` because the tracks use them as fans. The AI pool
  (`race.gd` `_ai_driver_pool`) already took every 3D driver the humans did not pick; now only our
  toys are left in it (all 19 have a model), so toy vehicles (Polizei, Flieger, Traktor, Jumbo ...)
  show up as AI more often. 19 drivers remain; `menu_check.gd` needs at least 8. Saved per-device
  driver ids that pointed at a removed driver fall back to the driver with the seat's number (`PlayerSlot._index_of_driver`).
- **Vehicles (owner, 1 Dec 2026), to do first in the next local session:** one "Kart" in the
  player's colour replaces the five coloured karts (selection screen too); the Rennwagen's built-in
  helmet goes (Blender; the toy clips into it); check that no Kenney figure shows in any vehicle.
  Details in BACKLOG.md. PR #4 was merged into main without `check.ps1` (owner's request): run it
  first.

## Where it stands

Milestone 1 is built. All local checks pass and the Windows game is exported to
`builds/ToyRacer.exe`. **Not yet done: a real race on the projector with two real controllers.**
No gamepad was plugged in during the build, so pads were tested with simulated button presses only.
The couch test below is the gate for milestone 1.

![Kurvenkurs, split screen](img/race-split-screen.jpg)
![Waldkurs in evening light](img/race-waldkurs-evening.jpg)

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

- Menu without reading: mode (Freie Fahrt, Rennen, Zeitfahren), Tempo (Kind, Normal, Schnell),
  Gegner (0 to 3), then "press a button to join". Options and picks are remembered.
- Player selection: each player picks driver, vehicle, Kind or Profi, and colour with their own
  controller, with a live 3D preview. A controller keeps its colour.
- 16 drivers: your 8 toys as paper cut-outs (Junge, Katze, Löwe, Bär, Polizei, Motorrad, Flieger,
  Duplo-Flieger) and 8 animated Kenney characters. 10 vehicles (since 23 Nov): 5 karts, racing car, oldtimer,
  motorcycle, Duplo ambulance, Duplo train.
- Two tracks, each about 285 m and 3 laps (about 1:45 at Kid speed): Kurvenkurs (round curves,
  sunny) and Waldkurs (Kenney tiles, evening).
- Race with 1 or 2 players and 0 to 3 AI karts; split screen side by side with a coloured frame
  per player; the Kind player gets the left half.
- Kid mode: auto-accelerate, lane steering, soft walls, pickups fire alone, catch-up boost when
  behind the other human, reset when stuck or off course, calm camera, no clock.
- AI karts stay close to the slowest human when a kid is racing.
- Boost stars with sound and sparkles; horn; countdown; "Letzte Runde!"; pause menu.
- Finish screen with confetti and applause for everyone, places shown small, Nochmal / Menü.
- Time trial with best time per speed.
- Frame rate at 1080p split screen with 5 karts on the RTX 4070 (target 60): about 450 fps on
  Kurvenkurs and 350 fps on Waldkurs, worst 1 % above 175 fps.

## Checked automatically (all passing)

`tools\check.ps1`: no Godot 3 names; every script, scene and resource loads; simulated gamepad
mapping (30 checks); a scripted walk through the menu with two keyboard players into a race, pause
and resume (22 checks); about 30 headless runs of the race scene on every track and of Entdecken, including two kid karts with nobody
touching the controls, with the stick held to one side, and with random button mashing. At Kid
speed no kart needs a rescue. `tools\export.ps1`: the exe runs a full 2-player kid race with 3 AI
karts and opens its window.

## Not verified, or known weak spots

- Real controllers, the projector, and how the driving feels in your hands. I can read numbers
  and screenshots, not feel.
- Sound levels: all sounds are generated and were never listened to. Expect to want changes.
- Bobo's front picture lost its hair (book page with a busy background). A photo on a plain
  background fixes it: name it `bobo-front.jpg`, or replace the bear photos listed in
  `photos/toys/pairs.json`.
- Kid mode feel: tuned with simulated kids only. Watch whether he finds the gas button and
  whether the edge strip feels like a fair "oops" or like a punishment.
- Toy vehicles are flat photo cards: from the side they look thin. A 3D model fixes that later.
- The new look was judged from still pictures only. Moving clouds, leaves and light shafts may
  feel different in motion; say what is too much.
- The Duplo plane's front photo is a little blurred; a sharper one would look better.
- Player selection works with pads and keyboard only, not the mouse.
- Full mode drift and the Fast speed were tuned by the AI driver only.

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

1. You: a cup with him (Pokal card). Does he follow the rainbow rope? Try the gift button.
2. You: free drive together: does "catch Papa" make him laugh? Are the honks of the toys too
   many (tunable: `REACT_COOLDOWN` in `scripts/input/ai_source.gd`)?
3. You: on the projector, colours indoors and outdoors; the gift button on a real pad.
4. Phase G (ROADMAP.md) or the rest of milestone 2: graphics presets, side lanes on more tracks.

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
