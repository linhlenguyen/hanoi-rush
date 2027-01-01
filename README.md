# Hanoi Rush

**Play it in a browser:** https://linhlenguyen.github.io/hanoi-rush/ (keyboard or touch screen, about 37 MB)

A low-res 3D motorbike courier game set in Hanoi, made with Godot 4.7 (GDScript). Every model, texture and sound is generated in code; the only assets from elsewhere are the fonts.

Load parcels at warehouses, decide the order of your stops, beat rush hour, and spend the money on yourself, your bike and your cargo rack. The long-term goal is to start your own delivery company (1,500k, on the Company tab of the map) and grow it to twelve riders.

**Your company.** Register, rent or buy an office, and hire riders. Each comes with a bike of their own (twelve kinds, `RIDES`), six skills, and traits whose names say what they do (`TRAITS`: "Better tips", "Slow in rain"); better people cost more (`GRADES`). They work while you do, from when you get up until you go to bed, and find jobs all over town by themselves. On the Team page you can tell each what work to look for (`JOBS`) and in which part of town; how well a job suits them depends on skills, bike and traits (`suit`). Every kind of work has more or fewer jobs each day and pays accordingly, moved by rain, festivals and football (`demand`), and two parts of town pay a bit more. Contracts pay a bonus on every day enough of one kind of work gets done, your own deliveries included (`_offer`). Skills grow with use. The map on the Company tab shows where everybody is and what they are doing, the Report who earned what. What they earn is your own money at once; wages and rent are paid when the date changes, less for a short day. Whoever you cannot pay stays home the next day, but nobody leaves. All of it is in `scripts/company.gd`.

## Run

Open `project.godot` in Godot 4.6 or 4.7 and press F5.

## Controls

| Key | Action |
|---|---|
| W / S or arrows | Throttle / brake, reverse |
| A / D | Steer |
| Space | Slide |
| F or Enter | Use a warehouse, garage or petrol station; order at a food stall |
| Tab | Route planner (pauses the clock) |
| H | Horn: riders ahead move over |
| V | Next camera: chase, down in the street (the default); aerial, high behind the bike; isometric, always from the same corner |
| Mouse wheel | Zoom in and out (each camera remembers its own zoom); over the phone's map, zoom the map |
| Q, E | Turn the camera gradually (hold); the isometric one stays put |
| C | Look back (hold); not in the isometric view |
| R | Radio: next station, then off (d-pad up on a gamepad). Volume is in the settings |
| P, Page Up/Down, or the arrow on the phone | Fold the phone away or bring it back (d-pad down on a gamepad) |
| M, F11, Esc | Mute, fullscreen, pause |

Gamepads work for riding; the menus need a mouse.

A new career opens on the street, and a moment later five short how-to-play pages pop up; they are also under **Controls > How to play**. The words are in `GUIDE` in `scripts/ui/menus.gd`. Their pictures are in `assets/guide`; `godot --path . -- --bot --pages` takes them again when the game's look has changed (with `--riders`, only those about passengers).

### On a phone

It plays upright or on its side, whichever way the phone is held. With the phone's rotation locked, **Settings > Screen** lays the game on its side anyway. The touch controls come up by themselves on phones and at the first touch of a screen; **Settings > Touch controls** can fix them on or off.

- **Joystick (left):** up to go, down to brake, sideways to steer.
- **Buttons (right):** horn (a bulb horn); at the top, the next camera, the map (route planner) and pause.
- **Green button:** appears wherever there is something to enter, buy or take.
- **Fingers on the road:** drag to turn the camera (not the isometric one), pinch to zoom. Pinching works on the maps too.

`scripts/ui/touch_pad.gd` has the joystick and buttons, `touch.gd` decides when they show. The map editor needs a mouse and keyboard.

## Web version

Export the `Web` preset with Godot 4.6.3 (Project > Export) to `build/web`, then serve that folder; `index.html` cannot be opened directly from disk. Browsers use the simpler Compatibility renderer: `shaders/linear.gdshaderinc` and `sun_gain` / `shade_gain` in `scripts/main.gd` keep the look close to the desktop one. The preset adds a service worker and a small script so that threads work on hosts such as GitHub Pages. Saves stay in the browser.

The VT323 font is by The VT323 Project Authors, under the SIL Open Font License (`fonts/OFL.txt`). The morning paper is set in Grenze Gotisch by The Grenze Gotisch Project Authors (`fonts/OFL-GrenzeGotisch.txt`) and Old Standard by The Old Standard Project Authors (`fonts/OFL-OldStandard.txt`), under the same licence.

## Map editor

Title screen > Map editor. You move round the real city and change streets, buildings, street objects, depots, garages, petrol stations, lakes, flood zones, bridges and the airport in it. **Flat map** (Tab) switches to a drawn map with the same tools.

- **Moving round:** WASD, arrows or right-drag move, Q/E or middle-drag turn, the wheel zooms.
- **Houses:** click any house in the city to replace, move, resize or remove it. The rest of the street stays as it is.
- **Replace (R):** pick another kind from the catalogue and it takes the place of the chosen building; keep picking until one looks right.
- Buildings and objects change at once, and houses in their way disappear. New or changed streets, water and depots show as a plain strip until **Build the city** (about 5 seconds).

- **Select:** click something, then drag it or change it on the right. On a road, big squares are its points and small ones add a point.
- **Road:** click points, right-click or Enter to finish. Ends join nearby roads.
- **Bridge:** choose how it looks (plain, steel, cables or arch), click a road where it starts and a road where it ends. It builds its own way up from both; a lane too close to pass under it crosses that way up instead. Drag either end to move it, Del removes it. It turns red when it is too short or low, leaves its road too sharply, or runs into another bridge or the railway.
- **Airport:** finds the airport. Drag it to open land across the river beside a street; it turns to face the street, or turn it with Q and E. Ordinary houses, fields and lanes make way, streets and placed buildings do not. Where it does not fit it goes back.
- **Build:** pick from the catalogue and click. Houses turn to the street by themselves; Q and E turn what you are placing or have picked.
- **Lakes:** click the water, then drag a corner to reshape the shore. The small squares add a corner, Del takes the chosen one away, and "Make it an oval again" undoes it all.
- **Land:** pick a kind of field (young rice, ripe rice, flooded paddy, vegetables) or ground (grass, woodland, paving, sand, bare earth), click on the map to put it down, then drag its 8 corners into shape. Q and E turn it, the middle moves it, Ctrl+D copies it. Ordinary houses on it make way; roads, lakes and placed buildings stay. Rice needs flat ground. The size it starts with is `SIZE` in `scripts/lands.gd`.
- **Keys:** Ctrl+Z / Ctrl+Y undo and redo, Ctrl+D copies, Del deletes, Ctrl+S saves.
- **Test ride from here** rebuilds the city and drops you at the centre of the map. It never touches your saved game. Pause > Back to map editor returns.
- Things that do not fit (a building on a road, a road that joins nothing) turn red and are left out of the game. The railway and the first depot cannot be removed.

The map is saved to `data/map.json`, with the previous version in `data/map.json.bak`. **Make this the original** also writes it to `data/original.json`; Original map then offers both that one and the built-in city. Delete both files to be back to the built-in city. The tests always use the built-in city. An exported game saves its map in the user folder instead.

## How the logistics work

- **Ten warehouses (W)** stock different goods. Each parcel has an address, size, weight, fee and a due time. All are open from 06:00; after 21:00 only three are (`LATE_DEPOTS` in `scripts/game_state.gd`) and after midnight none. Closed ones are grey on the maps and lose their ring and sign.
- **Planner:** click parcels to load, drag stops to reorder, click a stop in the route to see it on the map, point at a parcel's dot on the map to pick it out in the lists and click it to load it (again to take it off), click a face to take that passenger at once, and again to drop them (point at it first for the details), click a depot (box), garage (spanner) or petrol pump on the map to add a stop. ETAs include traffic and signals. Colours show the district.
- **Roads:** avenues are fast but jam at 08:00 and 17:30 and have traffic lights. Alleys are slow, empty and too narrow for cars. Many twist, and 46 are dead ends, marked by a "Ngõ cụt" sign at the mouth; lanes called Hẻm are narrower still.
- **Streaks:** each on-time drop in a row adds a 5% tip, up to 40%. One late drop resets it.
- **Cargo:** heavy loads blunt speed and steering. A fall costs roughly a quarter of the bike and damages every parcel, fragile ones most. A battered bike is slow (`FALL_*` in `scripts/game_state.gd`).
- **Hazards:** trains really do run down Phố Đường Tàu: ten a day to a fixed timetable. Barriers shut each crossing about 8 seconds ahead. They cover only half the road, so you can swerve round them at your own risk.
- **Police:** officers stand at 16 junctions and 9 roadside spots, different every day. If one sees you run a red, ride on the wrong side, use the pavement or hit someone, they chase you. Open ground beyond the pavement is free to ride: fields, parks and lake shores, up to the water and the bamboo fence at the edge of the map (`open_land` in `scripts/city_data.gd`). Let them get close and you are stopped and fined 80k to 160k, half as much again if you made them chase you. Get far enough away or out of sight and they give up. The Riders' chat upgrade shows them from further off. Alleys have no wrong side. Only a hard, direct hit counts as hitting someone (over 25 km/h and nearly square on: `HARD_HIT` and `SQUARE_ON` in `scripts/player_bike.gd`); light knocks give a thump and a yell but no damage, the police ignore them, and people very rarely chase you for one (`LIGHT_TEMPER` in `scripts/trouble.gd`). Tune it at the top of `scripts/trouble.gd`.
- **Blocking the road:** stand in a lane with traffic waiting behind you and people honk, then someone calls the police. Red lights, barriers, jams and the kerb do not count.
- **Tempers:** people you hit may yell, but only the ones with a temper come after you to hit back, and nearly always (`HARD_TEMPER`, `LIGHT_TEMPER` in `scripts/trouble.gd`). You can tell them by their look: tank tops, tattooed arms, gold chains, and big low bikes with red or spiked helmets (`TOUGHS` in `scripts/traffic.gd`). About one plain motorbike in eight in the traffic is theirs, and one in ten people on foot.
- **Battered bike:** below 55% it smokes and rattles. Only below 20% does it start to pull to one side, slip and miss beats, and it is really hard to handle at zero (`unruly` in `scripts/game_state.gd`).
- **Rice fields:** the middle of a field is as bad as a flooded street: slow, and the engine takes in water (`mire` in `scripts/city_builder.gd`). Ride on the earth banks between the fields (`BUND` in `scripts/far_bank.gd`), which stay dry. Taller, riper rice slows you more (`GROWN`, `thick`). By day the easternmost warehouse sends lunch, seedlings, pumps and so on to farmers waiting on the banks (`field` in `KINDS`, `FIELD_TRIPS`).
- **Weather:** rain and storms come by day or by night (`WET_NIGHTS` in `scripts/weather.gd`). The phone shows the weather now, the planner and the morning paper what comes next: sun, cloud, fog, drizzle, rain, thunderstorm, storm or typhoon. Lightning very rarely strikes the rider, more easily out in the open (`HITS` in `scripts/main.gd`). Storms and typhoons blow in gusts that push the bike sideways, most on the bridges and least in alleys (`WIND` in `scripts/player_bike.gd`, `wind` per kind in `scripts/weather.gd`). From about an hour before rain, the clouds go and the whole sky turns dark, a different dark each day and darkest where the rain comes from; drizzle only brings clouds (`gloom` in `scripts/weather.gd`, `shaders/sky.gdshader`). Wet roads are slippery: with poor tyres the bike stops in twice the distance and slides wide in bends, while good grip hardly notices (`slick` in `scripts/player_bike.gd`). Rain also raises fees. In hard rain fewer people go out, in a storm fewer than half of the motorbikes, in a typhoon hardly anyone (`out` in `scripts/weather.gd`). Heavy rain and storms also cut how far you can see (`murk`; fog in the chase view, mist round the rider from above); a visor helmet and a rain poncho each win some of it back (`sight` in `scripts/gear.gd`). Storms fill the low streets (`BASE_BASINS` in `scripts/city_data.gd`); flooded roads turn blue on the maps, and slow everyone down. The engine takes in water while you ride through it, faster in deep water and at speed; a small bar shows how much, and once it is full the bike is damaged until you get out (`GULP` in `scripts/player_bike.gd`, `DROWN` in `scripts/game_state.gd`). Waders and a snorkel keep part of it out (`seal` in `scripts/gear.gd`). A typhoon blows for hours, far harder than a storm: it shoves you even when you ride slowly, holds you back or carries you along, and raises fees more. The morning paper warns of it. ETAs and routes allow for it. Tune it in `scripts/weather.gd`.
- **Morning paper:** every day starts with *Phố Sáng*: the story of the day, crowded streets, the weather in blocks of four hours, a fun fact about Hanoi or Vietnam (`scripts/facts.gd`, in another order for every career), and two or three offers that count that day only (free or half-price food at one stall, repairs at one garage, petrol, gear or training). "Go" puts an offer on your route, and a red % marks it on the maps. On most quiet days a fair, concert or run fills one street for a few hours. The pause menu has the paper too. Everything follows from the day number; stories, odds and discounts are in `scripts/news.gd`, the page in `scripts/ui/paper.gd`.
- **Food:** stop beside a stall and press F. Phở and bánh mì make you full (harder to fall, 20% less fall damage); coffee and trà đá keep you awake (+10% speed and stamina drains 15% slower, steadier when tired, which the planner allows for). While riding, an icon of what you had shows for as long as it works, and darkens clockwise as the time goes. A chef's hat and a cook's apron help with food, a phở bowl hat with phở and a trà đá T-shirt with drinks (`zest_…` and `linger_…` in `scripts/gear.gd`). Food never gives stamina back. Each costs money and minutes. Prices and effects are in `MENU` in `scripts/game_state.gd`; sellers show on the phone's little map as a bowl, loaf, cup or glass, but not on the planner.
- **Repairs:** pavement mechanics (Sửa xe, an orange spanner on the maps) put back 20% of the bike for 25k and 10 minutes, but never above 60%. A garage does a full repair for less per point. `PATCH`, `PATCH_UP_TO` and the price in `MENU` are in `scripts/game_state.gd`; `FIXER_GAP` in `scripts/city_builder.gd` sets how far apart they stand.
- **Money:** it never goes below zero. Fines, rent and company bills take what you have and no more. With nothing left, a petrol station still gives you a little fuel for free when you are nearly empty.
- **Radio:** five lo-fi stations. The game writes and records every tune itself while you ride, on a separate thread, so there are no music files. Stations, chords and tune names are in `STATIONS` in `scripts/lofi.gd`; volume steps are `LEVELS` in `scripts/radio.gd`.
- **Cars and bikes:** eight kinds of car, three of taxi, nine of motorbike (old step-throughs, retro scooters, electric ones, families, schoolgirls) and six loaded ones (couriers, drinking water, gas, beer, kumquat trees), with their shares and colours in `BODIES` in `scripts/traffic.gd` and their shapes in `_motor` and `_street_bike` in `scripts/models.gd`. All take up the same room on the road. `godot --path . -- --bot --cars --shots=DIR` photographs them. Cars, trucks and buses indicate before they turn, but not always (`SIGNAL_EARLY`, `SIGNAL_LATE` in `scripts/traffic.gd`).
- **Petrol stations:** bikes and cars turn in from the traffic, get filled up by an attendant and ride off again. How many stop and for how long is at the top of `scripts/forecourt.gd`.
- **Passengers:** people with a raised hand (a face floats over them) want a ride. When you have nothing on the bike, one nearby sometimes rings your phone: G takes the ride and shows the way, X turns it down (`CALL_*` in `scripts/fares.gd`). The bell on top of the phone switches these job alerts, and the notices about special parcels, off and on. Pull up, press F, and they sit behind you without using cargo slots. Each has a temper: nervous, hurried, daring or touring. The green bar is their comfort, the gold one the tip they have in mind. Ride badly enough and they get off without paying. Tempers are in `Fares.TEMPERS`. Some want a longer, better paid ride, marked with an icon on the maps: to or from the airport, out to a village and back to town from there, a city tour with photo stops at three sights, or a ride to or from the station, a hospital, the university or a school, an office, a hotel, the market, a temple or a park (`TRIPS` in `scripts/fares.gd`; the landmarks and what they are for are in `scripts/places.gd`). Some parcels go to landmarks too, and a few right across town (`TO_PLACE` and `LONG_HAUL` in `scripts/game_state.gd`). On the way they say things about the weather, the street, the jam or nothing in particular: the lines are in `scripts/chatter.gd`, one list per subject, and are easy to add to.
- **Special jobs:** now and then a depot gets a wedding cake (gentle bends), live carp or a fish bowl (brake softly), a ceramic vase, a peach tree (under 36 km/h) or a fridge (very wide and heavy). Gold stars on the maps show where. The carp, the bowl and the vase are marked fragile: one fall and the delivery has failed (`breaks`). They are in `GS.KINDS` and `GS.JOBS`.
- **Praying:** stop in the ring outside any of the temples, pagodas and churches, free and once a day, for a random boost until you go to bed or the date changes (`scripts/blessing.gd`).
- **Calendar:** each month has 30 days, see `calendar.gd`. The roads beside Hoàn Kiếm close to traffic on two days a week, matches empty the streets and then fill them with fans, Mid-Autumn brings lanterns and mooncakes (days 15-16), and the Tết rush (24-29) pays 30% more in heavier traffic.
- **Stamina:** there is no closing time. The S bar drains with every metre you ride (a night's sleep lasts about 5 km, less with a heavy load). The red mark on it is what the ride to the nearest bed would take. Get to its door and press F to sleep before it is empty, or you pass out: undelivered parcels are lost, and you wake up at the kerb where you dropped off with 60%. Only sleep refills it. `STAMINA_RANGE` and `GROGGY` are in `scripts/game_state.gd`.
- **Faces:** every passenger has a face of their own, put together from parts (head, ears, hair, brows, eyes, nose, mouth, beard, glasses, hats and what is round their neck) to suit where they are going: students with glasses and headphones, farmers in conical hats, visitors with cameras. Who goes where is in `CAST` in `scripts/faces.gd`. On the bike their face shows how they like the ride.
- **Passengers on the map:** point at a face on the planner's map for the job, shown in the route panel: who, from where to where, how far, how long they wait and the fee, and a click takes the job at once; another click, or the x in their details or in the route, drops it. While riding, click a face on the phone's little map, which works the same way. Passengers and parcels do not mix: with parcels on the bike nobody asks for a ride, and with a passenger, on board or waiting for you, warehouses give you no parcels (`has_rider` in `scripts/game_state.gd`).
- **Where to next:** click anywhere on the phone's little map to put a flag there and be shown the way. Clicking a shop, a place to sleep or a parcel's number makes that the next stop. Click a flag, or the shop you are heading for, to cancel.
- **Places to sleep:** going to bed ends the day, and the next one starts at that door. A new game begins at a free room at Ngã Tư Sở that is always yours. Six other places around the city (house icons, green when they are yours) can be rented for a night, paid on the spot, or bought and slept in for free from then on. Better ones make a night's sleep last longer. Ride to one and press F; the others can be looked at there too. If you pass out you wake up at the side of the road instead. They are listed in `HOMES` in `scripts/city_data.gd`.
- **Night:** from 21:00 to dawn fees are 50% higher and the roads nearly empty, with only a handful of police (`AT_NIGHT` in `scripts/trouble.gd`), and from 23:00 groups of three to eight racers come past, who knock you off if you are in their way (`PACK` and `RACE_HIT` in `scripts/mates.gd`). On football nights they start at 21:00 and come far more often (`MATCH_FROM`, `MATCH_GAP`). A red arrow shows where they come from until they are past. At the kerb you are safe. Stay out, or sleep in and start at noon. If you are still riding at 06:00 the date changes.
- **Member's assistance** (switched off for now, `HELP` in `scripts/mates.gd`): the riders' club gear (`CLUB` in `scripts/gear.gd`) is not sold, nobody comes when you are stuck, and old saves get their money back for what they own of it.
- **Stuck at the roadside:** a few times a day somebody stands beside a stopped bike, out of fuel (a red can on the maps) or broken down (a spanner), with a warning triangle. Stop and press F, or click them on a map, to help: fetch a can from a petrol station or a spanner from a garage, any of them will do, and bring it back. Both stops go on your route. It costs nothing and pays like a passenger ride of that length, with a tip if you are quick; too late and you get nothing and lose a little of your rating. Clicking them again, or the x, drops it. Parcels may come along, a passenger may not. Numbers and lines are in `scripts/errand.gd`.
- **Horn:** people ahead make way for it, but hoot over and over and those close by complain (`HORN_BORED` and `HORN_NEAR` in `scripts/trouble.gd`).
- **Street noise:** the seven nearest engines each have their own sound, horns come from real vehicles around you and get thicker with the traffic, and a recorded roar sits underneath. It all goes on, quieter, in the planner and menus. Numbers are at the top of `scripts/street_noise.gd`.
- **Icons:** shop signs, map places, weather and money are drawn from `ART` in `scripts/ui/glyphs.gd`, one letter per pixel. `TRADES` there decides which icon a shop sign gets.
- **Loads:** big things (sofas, bicycles, TVs, wardrobes, washing machines: `HEAVY` in `scripts/game_state.gd`, drawn by `_haul` in `scripts/models.gd`) turn up at every depot (`HAULAGE`), but only those your bike could hold. They lie across the rack and make the bike up to 1.84 m wide, so they catch on walls, posts and stalls (`girth` in `scripts/game_state.gd`). Weight and size both count (`topple_kg`; strength and the lifting belt help): a big load leans in late, swings on when you straighten up (`SWING` in `scripts/player_bike.gd`), brakes longer and falls to a lighter knock. It tips the bike in a sharp, fast bend, and the bulkier it is the sooner (`bulk`, `UNWIELDY`): with the bars hard over on the first bike, a bicycle or a sack goes over above 30-35 km/h, a wardrobe above 16. A load that is too much for the engine (`burden`) makes the bike slow to get going and long to stop: a wardrobe on the first bike needs about 6 s to 30 km/h instead of 1.6, and twice the distance to stop; the Trâu 150 hardly notices. Heavy and big things also take longer to hand over, up to 7 s against 2 (`handover_time`; speed bag training shortens it); the weight on screen turns orange when that can happen and red as it starts (`TIPS_AT` in `scripts/player_bike.gd`).
- **Phone:** a smart phone colours the maps by today's jams and uses them in arrival times; the two-SIM phone also brings more passengers and the pro phone also shows police from further away.
- **Courts:** tennis and pickleball stand beside the big parks and can be moved in the map editor. Badminton is played on avenue pavements, spaced by `PAVEMENT_GAP` in `scripts/city_builder.gd`.
- **Last bar:** the last tenth of fuel and of stamina goes 40% slower (`LAST_BAR_USE` in `scripts/game_state.gd`), and their icons flash from two bars down.
- **Empty tank:** the police leave you alone while you push. You get off and push the bike at walking pace until you reach a petrol station or a street seller (Xăng lẻ, a red can on the maps), who pours in 30% of a tank for more than the pump price. `BOTTLE` and `BOTTLE_DEAR` are in `scripts/game_state.gd`, `GAS_GAP` in `scripts/city_builder.gd`. Electric bikes need a station.
- **Light:** clear and bright in the morning, blue at noon, yellow and then orange in the afternoon, muted by cloud (`_daylight` in `scripts/main.gd`).
- **Bikes:** six to buy at a garage, each with its own numbers, look and four or five parts (`BIKES` in `scripts/game_state.gd`). You keep every bike you buy; each has its own fuel and wear. You can only change to one your parcels fit on. **Handling** (`nimble`, `handling` and `unwieldy`) is how easily a bike turns, above all with a heavy load; wide handlebars and bike control training improve it. The **You** tab of the map shows your bike with all its attributes, your gear and your training.
- **Gyms and sports clubs** (a dumbbell on the maps): a skill tree of 25 parts and 99 levels (`NODES` in `scripts/gym_tree.gd`). They are named after what you would do in a gym or a dojo. Everybody starts with stamina training (+1% a level), and three levels of a part open the next (`OPENS`). Four paths lead out of it: Endurance (stamina, steadiness, fuel, food that lasts), Porter (heavy loads, quick handovers, turning, bulky loads), Taxi (calmer passengers, tips, speed, fares) and Street (falls, fall damage, grip in rain), each with more stamina on the way and a strong last part. Every place teaches all of it, and you keep what you learn. A level costs 40k to 400k and nothing else. Saves from before the tree get back what training cost. The You tab shows your tree. Where the gyms are: `GYMS` in `scripts/gear.gd`.
- **Shops:** fashion shops (a shirt on the maps) sell every hat and piece of clothing, electronics shops (a phone) every watch and phone. Most have a perk; the cheap plain ones are just for looks. You see your hat, clothes and watch on the rider (`_hat` and `_clothes` in `scripts/models.gd`). One of each kind works at a time; swap them on the You tab. They add up to ways of playing: stamina, saving fuel, looking after the bike, speed for passengers, easy handling for parcels, and food; there is no bonus for a full set. Items, prices, perks and shops are in `scripts/gear.gd`.
- **Banks** (a white building with columns on the maps): four branches, one account. Savings earn 1% a day; a loan costs 3% a day. Interest you cannot pay is added to the loan, so the debt can keep growing. Cash itself never goes below zero, and bills you cannot pay in cash, your own or your company's, come out of your savings. How much you can borrow depends on your rank and on having a company. Numbers and places are in `scripts/bank.gd`.
- **Surprise rides (switched off for now, `ON` in `scripts/intrigue.gd`):** after your first few deliveries, an ordinary passenger now and then turns out to want somebody followed (stay close, but not on their wheel) or to be on the run (get out of sight of whoever is chasing). Done well, it pays far more. If you lose the one you follow, it is an ordinary ride again. Numbers are at the top of `scripts/intrigue.gd`.
- **Building sites:** some plots have a house or a tower still going up, with scaffolds, nets, machines and tower cranes (`scripts/building_site.gd`; `FEW` and `MANY` set how many).
- **Roadworks:** every day two or three streets are closed from one junction to the next and four to six are partly dug up: a lane, one whole half so that both directions squeeze through on the other, or the middle; half of them near where you start (`scripts/roadworks.gd`). The roads around fill up with the traffic that goes round. The maps show them, the morning paper lists them, routes avoid the closed ones, and no parcel or passenger goes to one.
- **Super typhoons:** from day 6, about one day in fourteen (`SUPER_ODDS` in `scripts/weather.gd`), and the paper warns of them three days ahead (`SUPER_SEEN`). They blow for 8 to 18 hours. Trees lean, creak and fall across the road and whole roofs land on it (`scripts/havoc.gd`): they close a street or take one side of it, show on the maps, and knock you down if you are underneath, as loose sheets of tin do. A red arrow marks what is about to land near you. Roads you have business on stay open. Crews clear the streets one by one once the storm has passed.
- **Too much of it:** more than one and a half portions in you at once is too much. Coffee and tea then make you dizzy, so the bike weaves; food makes you sluggish, so steering, throttle and brakes answer late. It wears off as it goes down (`TOO_MUCH`, `DIGEST` in `scripts/game_state.gd`), and the prompt warns before the one that does it.
- **Convoys:** a few times a day special guests cross the city under police escort along one of the big avenues (`scripts/convoy.gd`). Officers close the junctions ahead of it as the barriers do for a train, and everybody waits until the last car is through. Whoever rides in all the same is fined 100k and sent back; on foot they only tell you off. How often, how fast and the fine are at the top of the script.
- **Emergency vehicles:** every few minutes an ambulance, a fire engine or a police car on call crosses your part of the city with lights and siren (`scripts/emergency.gd`). It keeps to no rule: past the queue on the wrong side, over the pavement, through red lights. Traffic pulls over to the kerb and stands until it has passed, junctions ahead of it are kept free and people jump clear. It brakes for you, and there is no fine for being slow to move.
- **Schools and hospitals:** five schools let out at 11:30 and 16:30, when parents wait outside on motorbikes and in cars and the street jams; hospital entrances are busy all day (`BELLS` and `PLACES` in `scripts/civic.gd`). Both can be placed in the map editor. Hàng Đẫy stadium stands on Kim Mã with its floodlights on at night (`scripts/stadium.gd`), and a small bus garage on Giảng Võ (`scripts/bus_garage.gd`). A flyover (`FLYOVERS` in `scripts/city_data.gd`) may cross a junction where the road bends, as Cầu vượt An Dương does. Bãi Giữa, the sandbank in the middle of the river, is in `scripts/sandbank.gd`, with the woods on the north bank (`WOODS`) and the overgrown silt along the city (`SHOALS`). Kim Ngưu has a canal between its lanes, with a small bridge at every crossing (`CANALS`, `scripts/canal.gd`); routes come in on the side the address is on. Hùng Vương is closed in front of the mausoleum (`CLOSED` in `scripts/city_data.gd`). Nhà hát Lớn has its own `scripts/opera.gd`. Tây Hồ temple is on an isle in West Lake, joined to the shore by Đặng Thai Mai; old houses line Xuân Diệu and its alleys, with two hotels at the end (`LAKE_ROADS`, `ISLE` and `HOTELS` in `scripts/city_data.gd`, `scripts/lake_hotel.gd`). Streets round the mausoleum are lined with old French villas (`STREETS` and `QUARTER` in `scripts/villas.gd`), with rows of large ones along Kim Mã and Nguyễn Thái Học (`ROWS`).
- **Heights:** the riverside roads run along a raised dyke (`scripts/terrain.gd`). Four road bridges cross the Red River and one the Đuống (`BASE_BRIDGES` in `scripts/city_data.gd`), three flyovers cross busy junctions (`FLYOVERS`; the one on Đại Cồ Việt passes over Phố Huế and the alleys beside it) and one tunnel on Đại Cồ Việt dives under the railway and Lê Duẩn (`TUNNELS`, dug by `scripts/tunnel.gd`); trucks, buses and bicycles keep to the street. The map editor can change the bridges over the river, but not the flyovers and tunnels. The river bends through the points in `FAR`, `FAR_NORTH` and `NEAR_SOUTH`.
- **Costs:** fuel (F), repairs and bike parts (G), training, gear, rent for a night, and 40% of the fee for parcels still on the bike when the day ends.

The game saves at the end of each day and after each upgrade. There are three careers, each with its own save (`slots` in `scripts/game_state.gd`): Continue carries on the last one played, Careers on the title screen picks another, begins one in an empty slot or starts one over.

## Where things are

| Path | What |
|---|---|
| `scripts/city_data.gd` | The built-in map, and loading and saving an edited one |
| `scripts/outskirts.gd` | What surrounds the map: closed roads out of town (`EXITS`), suburbs and countryside, all scenery |
| `scripts/airport.gd` | Nội Bài airport north of the river, at the end of the road from Cầu Nhật Tân, and the planes that come and go |
| `scripts/airport_town.gd` | What goes with it: car park, air cargo, fuel tanks, fire station, radar |
| `scripts/co_loa.gd` | The ruins of Thành Cổ Loa: earthen walls one inside another (`WALLS`), a moat, the temple and the jade well |
| `scripts/lands.gd` | Fields and land put down in the map editor: rice, vegetables, grass, woodland, paving and so on |
| `scripts/ui/map_editor.gd`, `city_view.gd` | The map editor, and its camera over the real city |
| `scripts/ba_dinh.gd` | Ba Đình square, the mausoleum, state buildings, museum and Bách Thảo park |
| `scripts/rails.gd` | The railway branch over the old town, Long Biên bridge and the track on the ground across the river; the route is `EAST`, and `DROP_AT` and `LAND` say where it comes down, in `scripts/train.gd` |
| `scripts/leisure.gd` | Joggers, cyclists, sport and exercise by the lakes, visitors in áo dài at Ba Đình |
| `scripts/thong_nhat.gd`, `campus.gd` | Thống Nhất park and its lake, the university |
| `scripts/landmarks.gd`, `metro.gd` | Sights outside the old centre, lakes, bridges, the elevated metro |
| `scripts/road_graph.gd` | Junctions, roundabouts (`ROUNDABOUTS` in `scripts/city_data.gd`), congestion, signals, pathfinding |
| `scripts/city_builder.gd`, `models.gd` | Buildings, street life, landmarks, vehicles |
| `scripts/game_state.gd` | Economy, parcels, bikes, upgrades, saving: most balance numbers |
| `scripts/terrain.gd`, `flyover.gd` | Ground height and bridges |
| `scripts/traffic.gd`, `player_bike.gd`, `train.gd` | Simulation |
| `scripts/trouble.gd` | Police, chases, fines, angry people |
| `scripts/fares.gd` | Passengers, and how delicate loads take your riding |
| `scripts/gear.gd`, `scripts/bank.gd`, `scripts/intrigue.gd` | Gear, gyms and shops; savings and loans; surprise rides |
| `version.txt` | The version number shown in the main menu; raise it for every release |
| `scripts/mates.gd` | Club riders who come to help, street racers |
| `scripts/calendar.gd`, `scripts/festive.gd` | What happens on which day, and how the streets are dressed |
| `assets/icons/`, `tools/make_icons.py`, `tools/make_tree_icons.py` | Garage, gear and training icons and the scripts that draw them |
| `scripts/ui/` | Planner, HUD, garage, menus |

Floating signs over warehouses, petrol stations, homes and garages are the map icons in blocks (`place_sign` in `scripts/models.gd`, height `SIGN_UP` in `scripts/main.gd`). Officers you have noticed carry a shield of the same kind, visible through houses, and pyramids on their tip float over waiting passengers (blue), their destinations (blue) and parcel addresses (green).

Interface: styled as the rider's phone. `scripts/ui/pixel_ui.gd` has the colours and shared shapes, `hud.gd` the phone and dashboard while riding, `menus.gd` the home screen, settings and controls.

Pixel size: the interface is laid out on a 640x360 grid and scaled up by whole numbers. The 3D view renders at 640x360 by default; Settings > Graphics switches between the standard and a cel-shaded look (`scripts/cel.gd`: light in flat steps, plain surfaces, ink lines from `shaders/ink.gdshader`). Settings > Pixels cycles fine (640x360), sharp (full window resolution) and chunky (320x180). The pixel size, look and camera are remembered in `user://settings.cfg`.

Water: `shaders/water.gdshader` mirrors whatever is on the screen in the lakes, ponds and river. The two numbers in `mirror` set how strongly, and the first number in `slope(...) * (...)` how rippled.

Village ponds have `shaders/pond.gdshader`; `cover` is how much of them the duckweed hides.

Rice: `shaders/rice.gdshader` draws the stalks on long upright planes, one to a row (`ROW` in `scripts/far_bank.gd` is the distance between them, `FIELD_SIZE` how big the fields are, `FIELD_LEAST` and `FIELD_WIDTH` the smallest worth sowing, `CORNERS` the most corners one may have), rolls the gusts over the field and parts the crop round the rider. `strength` is how far a gust bends the tips, `speed` how fast it travels; flooded paddies are the water shader with `shallow` at 1.

Isometric view: nothing is lowered. When a wall, roof, tree or flyover really hides the rider, or the road two bike lengths ahead (`AHEAD`), everything in front of them opens in one round window (`rider_hidden` and `BUBBLE` in `scripts/main.gd`, `shaders/bubble.gdshaderinc`). Zoom is `ISO_SIZE`.

## The city

About 1480 x 1800 m (`WORLD` in `scripts/city_data.gd`), nine districts: Old Quarter, French Quarter, Đống Đa, Ba Đình, Tây Hồ, Cầu Giấy, Hai Bà Trưng, Long Biên (villages, rice fields and the airport across the river: `scripts/far_bank.gd`, trees and village buildings in `scripts/grove.gd`, size of the paddies `FIELD_SIZE`) and Phúc Tân, the shanty quarter that lines the whole river bank outside the dyke wall and runs under the bridges (`scripts/riverside.gd`, shore line `BANK` in `scripts/city_data.gd`). `MIX` in `scripts/city_builder.gd` sets which house styles each district gets. A new kind of building needs an entry in `KINDS` and a line in `raise()` in `scripts/landmarks.gd`; it then shows up in the map editor. What surrounds the lakes is set by `LAKE_FUN` and `LAKE_TRADE` in `scripts/city_builder.gd`.

Two-frontage houses: a house whose back looks out on a road, a lake or open ground gets doors, windows and balconies there too (`scripts/backs.gd`; how much open ground counts is set by `OPEN`). On roads and lakes there is a shop below, elsewhere a house door. Corner houses have matching fronts on every street side, in an L or a U, with balconies that run round the corner (`_corner` in the same file).

Parks, squares and temples: 20 parks, flower gardens and squares and seven pagodas in walled gardens, rebuilt temples (Văn Miếu with its five yards, Quán Thánh, Hai Bà Trưng, Trấn Quốc, Phủ Tây Hồ), and avenues under two rows of tall old trees. They are `GREENS` in `scripts/city_data.gd`, drawn by `scripts/gardens.gd`.

Khu tập thể: 25 old collective housing blocks with shops below and caged balconies above, in four forms: the tall slab, the long low yellow row under a pitched concrete roof, the great block caged in on all four sides with a village of sheds on its roof, and a small one with a patchwork tin roof. Nine kinds of cage (`CAGES`) and tin roofs in every colour (`ROOFS`) are drawn by lot. `scripts/tap_the.gd` builds them; `BASE_BUILDINGS` and `ESTATES` in `scripts/city_data.gd` place them; more can be added in the map editor under Houses.

Bicycles, flower sellers on bicycles and xích lô ride in traffic; `PEDAL` in `scripts/traffic.gd` sets their share per district. Pavement cafés, phở kitchens with a steaming stock pot, bánh mì stands, trà đá stalls, bánh mì and fruit carts, basket and flower sellers and balloon men stand on the pavement; Alleys are lined with shallower cafés, bún chả grills, tables and chairs (`ALLEY_TRADE`, `ALLEY_BUSY`). `trade` in `_furniture` and `_pick_stall` (`scripts/city_builder.gd`) set how many and which. From 22:00 to 05:00 about three in four go home, a few at a time and out of your sight: `LATE`, `LATE_SHARE` and `LATE_REST` in the same file.

The railway is in `scripts/train.gd`: edit `TIMETABLE` for departures and `KINDS` for speeds and cars. It is a single track, and the logic test checks that no two trains meet.

Customers live within `reach()` metres of a depot (`scripts/game_state.gd`): short trips at first, across town at higher ranks. In the planner, the wheel zooms the map and dragging with the right button moves it.

## Tests

```
godot --headless --path . res://tests/logic_test.tscn
godot --path . -- --bot --ui
godot --path . -- --bot --people
godot --path . -- --bot --sights
godot --path . -- --bot --edit
godot --path . -- --bot --touch
godot --path . -- --bot --upright --height=915
godot --headless --path . --fixed-fps 60 -- --bot --from=420 --until=640
```

The first checks the map and economy, the second drives every screen with real key presses, the third tries passengers, friends, events and the night shift, the fourth covers the map editor, the fifth plays by touch on a phone-shaped screen, the sixth does so with the phone held upright (try 733 for a short one), and the last is a self-driving courier.

To watch the game play itself from a new game to the win (keys 1 to 4 set the speed, nothing is saved):

```
godot --path . -- --bot --play --speed=2
```

Fonts: VT323 by Peter Hull; Grenze Gotisch and Old Standard for the morning paper, whose sheets `tools/newspaper.py` makes. All SIL Open Font License 1.1.
