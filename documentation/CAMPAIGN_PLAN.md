# Campaign: Winning Back Mewar

Status: **map built in 0.4.7, allies in 0.4.8, Dewair in 0.5.0, captured weapons and commanders in 0.5.1, the Aravalli hills in 0.6.0; the other chapters are not built yet** (24 December 2026). The owner's idea: beat a commander, take over his army,
march to the next palace, and see the conquest grow on a map. The owner left the final call to the developer.

## The call
Yes to all of it, with one change: the places are real ones Pratap won back, and the enemies are the
Mughal commanders holding them, not invented kings. It is the same game loop, and it matches the history.

## The loop
1. **Map of Mewar.** Green banners are Mughal, red ones with the gold sun are yours (as in the levels). The next place glows. Tap it to march.
2. **March.** A short ride with Chetak's successor or on foot, with your men beside you.
3. **Battle.** Your army fights the garrison; you break its line.
4. **Duel** with the commander at the gate.
5. **The army grows.** Men who surrender may join you. Each win adds one kind of soldier you can see on the field.
6. The banner on the map changes colour, and the next road opens.

## The stops
| # | Place | What you fight | What you gain | Basis |
|---|---|---|---|---|
| 1 | Haldighati, 1576 (built) | Bahlol Khan | His captured horses, arms, and the men who come over | Battle: record. Duel: tradition. Men joining: fiction |
| 2 | Aravalli hills, 1576 (built) | A supply column, by ambush, and its captain | Bhil archers | Hunger at Gogunda, Bhil support: record. The raid shown: fiction |
| 3 | Dewair, 1582 (built) | The Mughal post and its commander | The garrison that surrenders | Battle: record. Numbers: disputed, so none are shown |
| 4 | Kumbhalgarh (built) | Over the wall by night, the gate, the guns, and Abdullah Khan | Bhamashah's men and the fort's guns; a mace | Won back after Dewair: secondary sources only, and they differ |
| 5 | Udaipur (built) | Over the lake, the ghat, the roofs, the palace court, and the Faujdar | Mewar's own banner; a steel shield | Held again in his later years: secondary sources only, and they differ |
| 6 | Chavand (built) | A night ride with beacons, the pass, a camp at first light, a commander on horseback; then a walk through Chavand years later | An axe on a long shaft | He took Chavand and lived there: record. The ride, the pass and the duel: fiction |

Chittor stays green on the map to the end. Pratap never won it back, and that is a strong last picture.

## Order of work
1. Done in 0.4.7: map screen, with only finished places open (no buttons that lead nowhere).
2. Done in 0.4.8: allies in the Haldighati chapter (below).
3. Done in 0.5.0: Dewair as the second full chapter, with its own fort, light and commander (below).
4. Done in 0.6.0: the Aravalli hills as the second chapter in story order (below).
5. Done in 0.7.0: Kumbhalgarh (below).
6. Done in 0.8.0: Udaipur (below). Gogunda is told on the map, not played.
7. Done in 0.9.0: Chavand, the last chapter (below), with an ending page. The campaign is complete.
8. Done in 0.9.0: chapters run in order. Before each one a page tells where the story stands; the end card leads to the map, and the map to the next place. Any open place can still be picked from the map or the chapter list. The menu shows a moving picture of each chapter.
9. Done in 0.10.0: Haldighati rebuilt, with Man Singh's elephant.
10. Done in 0.11.0: the last stand and Jhala Man; the hidden camp and Bhamashah's gift; suns, robes, spearmen, duels again (below).

## What makes a player come back (0.11.0)
Everything here is earned by playing. Nothing is for sale.
| What | How it works | Where |
|---|---|---|
| **Three suns a chapter** | One for finishing, two for a deed named beforehand. Shown on the map, 21 in all since 1.1.0 | `side_level.gd` `_suns` |
| **Robes** | Blue from the start; saffron at 5 suns, peacock 9, pomegranate 13, night and sun 18. Looks only, no strength | `data/robes.gd` |
| **Duel** on the map | Meet a beaten commander again at once, against the clock. The best time is kept | `duel_again.gd` |
| **Ring** on the map | After Haldighati is won: stand in the ring for as long as you can. The best round is kept | `long_stand.gd` |
| **War cry** | Courage fills in the fight. The cry throws back those near him and puts heart into his men | `hero3d.gd` `_war_cry` |
| **The charge** (0.17.0) | Same button, stick towards the enemy: he runs through everyone in the way and stands behind them | `hero3d.gd` `_rush` |
| **The shield of the sun** (0.17.0) | Same button, stick away from the enemy (or BLOCK held): the next two blows within 7 s are thrown back, the great ones too | `hero3d.gd` `_raise_ward` |
| **The falcon's stoop** (0.19.0) | The same button in the air: straight down on them, the ground breaks, whoever stands within 3.3 m is thrown | `hero3d.gd` `_stoop` |
| **The cry is answered** (0.19.0) | With his men behind him, up to three flights of arrows fall on the enemies further off | `side_level.gd` `_his_bowmen`, `arrow_rain.gd` |
| **Fair fights** (1.1.0) | A fall starts the fight again: he is whole, and so is everybody he had wounded or felled since the checkpoint. Nobody heals in a fight. Wounds are bound only between two fights, and it is said. "He does not bow" and the easing after falls are gone | `side_level.gd` `_as_it_was`, `bind_wounds`, `foe3d.gd` `rally` |
| **Five forms of the sun** (1.1.0) | Sunrise (ATTACK out of a roll; after a slipped blow no guard stops it), the Sun's Wheel (ATTACK in a jump, over a guard once in 5 s), Ring of Noon (fourth cut, all round), the Long Ray (heart, towards), the Falcon's Stoop (heart, in the air). Listed under Pause > Sword forms | `sun_forms.gd`, `hero3d.gd` |
| **Sunset** (1.1.0) | A commander under a tenth of his strength: the heart button ends the duel with five cuts. No blow carries him past that moment | `hero3d.gd` `_sunset`, `foe3d.gd` `at_end` |
| **Slipped blows** (1.1.0) | A roll in the last moment slows time, sets the blade alight for 5 s (a fifth more harm) and opens Sunrise. A parry sets it alight too. Alight, the fourth cut sends its wind 7 m on | `hero3d.gd` `_slip_by`, `kindle` |
| **The Six Swords** (1.1.0) | The commanders ranked by the soldiers, sixth to first, each with a style: Sandstorm, Ember, Monsoon, Mountain, Lake Mist, Lightning; Sultan Khan has the Eclipse. Below 55 % it is in his blade and he sends his cut on: number, speed and answer differ (BLOCK, JUMP over the Mountain's, parry sends it back) | `element.gd` `SWORDS`, `boss_tricks.gd` `SENDS`, `element_wave.gd` |
| **Taking ground** (0.19.0) | At a checkpoint, on foot, with the band and no enemy near: a man plants the standard, 12 strength and 15 courage back, the men press on for 6 s | `side_level.gd` `_advance`, `ground_taken.gd` |
| **The commanders' great attacks** (0.19.0) | Below 55 % of his strength, each has one: Bahlol the whirlwind, the Salar the sky of arrows, the Kiladar the burning oil, Abdullah the splitting earth, the Faujdar smoke, the Sardar the storm (three charges) | `boss_tricks.gd` `GREAT` |
| **Commanders' tricks** (0.17.0) | Two for each commander, the officers of the endless ring use those of the commander they look like, at no fixed time; each shows itself and has an answer: charge, sand, slip, knife, feint, stance, quake, gather | `boss_tricks.gd` |

## Spearmen (0.11.0)
From Dewair on, some men keep a point between them and Pratap. A heavy cut or a parry breaks the shaft; then he draws a sword
and is a soldier like the others. The first one in a chapter is explained in one line.

## Their standard (0.11.0)
Now and then one of them carries a tall green standard on his back (Hills, Dewair twice, Kumbhalgarh, Udaipur, Chavand, the ring).
While it flies the men within nine metres guard one cut more. When he falls it comes down with him, those near waver, Pratap's
courage rises and his men press on. `war_standard.gd`. Label: GAMEPLAY - FICTIONAL; the tall standard on his back is invented; what the cloth itself rests on is in `HISTORICAL_REFERENCES.md`, "The two standards".

## Dewair, act 4: the ride (0.12.0)
GAMEPLAY - FICTIONAL. While the garrison lays down its swords, three men ride for the next post. Pratap takes the bay he still
rides at Chavand (Chetak has been dead six years), Amar Singh rides beside him. Nine logs lie on 540 m of new road; each man
rides better than the last: the first only flees, the second turns one cut aside and strikes back, the third has the letter.
Men are thrown from the saddle, not killed. The chapter is saved as won before the ride begins. Nobody can lose the trail, and
whoever loses the same man twice sees Amar Singh take him.

## The hills, act 5: the raft (0.13.0)
GAMEPLAY - FICTIONAL. After the captain falls, the grain goes down the flooded river to the villages, about 85 s. `raft_ride.gd`,
`shaders/stream.gdshader`; `Hills.start_at` = `raft`. The raft goes by itself. JUMP seven trees, ATTACK five ropes, hold BLOCK
under two flights of arrows, and beat three men on a shoal. Every mistake costs one of eight sacks and a little health; whoever
does nothing arrives too, with none. After a defeat it goes on from the start of that stretch, with the sacks that are left.

## The battle beyond the lane (0.11.0)
At Haldighati men fight in pairs all over the middle distance. They are pictures of our own models (`tools/crowd`, `crowd.gd`),
one drawing call for each stretch of the field. The twelve men who only stood on guard there are gone.

## Nobody may get stuck (0.11.0)
`tests/newcomer_test` plays every chapter with a player who only walks and taps ATTACK, and with one who presses every button at
random. Both must reach the end. The helps they led to: Chetak takes the stakes and the leap at the elephant himself after two
refusals; Pratap jumps a gap himself after two falls at it; forward counts as up on a ladder; after two lost duels a
commander's guard tires; and whoever pushes on without getting further is found by the next man.

## Kumbhalgarh (0.7.0)
One night, from the cloud in the valley to sunrise on the palace terrace. Each part asks for something the earlier chapters did not.
| Part | What the player does |
|---|---|
| The foot of the wall | Bhamashah's few men cut down the guard at the ladders |
| The climb | Up the ladder with the pad. Stones fall: raise the shield, or swing aside. Each fall makes the next try easier |
| The wall | Along the wall-walk above the cloud. Burning logs roll down two flights: jump, or roll through |
| The gate | Beat the guard, lift the beam, and Amar Singh comes in with the rest |
| The elephant (0.14.0) | Up the barred road on the garrison's own war elephant, about 75 s, `elephant_road.gd`, start `elephant`. It walks by itself. ATTACK: the trunk breaks four bars and sweeps men aside. JUMP: it trumpets, and men with torches run. BLOCK under **four flights of fire arrows** (since 1.6.0): under the dhal they are turned aside, unguarded they stick and burn and cost it strength, shown in a bar. At nothing left it goes down on its knees, Pratap leaps clear and the stretch begins again with its strength full. With four of six parts left, half the men at the next bend have fled |
| The guns | Shells fall where the ground glows: keep moving. Then take one gun and bring the palace gate down with three shots, one button |
| Abdullah Khan | Alone. His mace costs almost twice as much to block, but his great blow sticks in the stones when it misses. The sun rises when he is half beaten |
| The lamp | The garrison is spared, and Pratap lights the great lamp |

## Udaipur (0.8.0)
One day, from morning on the lake to lamps at dusk. `scripts/side/udaipur.gd`; test entry points `Udaipur.start_at` = `boats`, `ghat`, `roofs`, `awning`, `court`, `chase`, `duel`.
| Part | What the player does |
|---|---|
| The crossing | In a boat with Amar Singh. Arrows: raise the shield. Then a boat comes alongside and her men leap across |
| The chained boats | Jump from deck to deck. Who is struck down at the edge goes overboard; Pratap is pulled out again and loses a little. Three cuts part the chain, and the other boats land |
| The ghat and the street | Up the steps with the men, 17 against 10. The city gate is barred |
| The roofs | Amar Singh stays with a beam at the gate. Pratap goes over the roofs with two men: jumps, and an awning whose rope can be cut to bring it down on the men under it |
| The palace court | He holds it with two men until the gate gives and Amar Singh comes through; 10 against 7 |
| The man with the torch (0.13.0) | A chase on foot over sixteen roofs, `roof_chase.gd`. JUMP the lanes, ATTACK the burning washing, DODGE beneath low awnings. He lights the straw on five roofs if he is more than 6.4 m ahead. He waits when he is far off, so nobody can lose him; he is let go |
| The Faujdar | Alone, on the terrace at sunset. Light cuts ring on his steel shield; a heavy cut or a turned blow opens him. Half beaten he throws it down and draws a second sword |
| The lamps | The garrison is let go, the banners change, and lamps are set on the lake |

Not shown, because they are later: Jag Mandir (17th century), the Lake Palace (18th), the Tripolia gate, the Jagdish temple.

## Chavand (0.9.0)
One night and the morning after, December 1584; then an afternoon years later. `scripts/side/chavand.gd`; test entry points `Chavand.start_at` = `pass`, `ford`, `camp`, `duel`, `after`.
| Part | What the player does |
|---|---|
| The ride | On a bay horse, not Chetak. Three beacons to light with a cut in passing; each one lit puts one more archer on the palisade. Fallen trees: jump. After three stops a tree is dragged aside |
| The pass | He holds the road while three villages come in at the gate. Two cribs of rocks hang on ropes: cut one when men are below. Men with torches come in pairs; three fires and the attack has to be met again |
| The ford (0.14.0) | About 50 s, `ford_bow.gd`, start `ford`. Pratap has a bow, for the first time. Hold ATTACK: the mark goes farther out; let go: a burning arrow flies there. The mark is gold when it will meet somebody. Sixteen men; shields take two arrows; two heaps of wood can be lit, and those near them run. Each man who gets through burns one of six houses, the last always stands |
| The camp | At first light down through the tents of the vanguard with Amar Singh and three men |
| The commander on horseback | He rides at Pratap: step aside, or cut as he passes. Two cuts or five rides and he is out of the saddle |
| The Harawal-Sardar | Alone, on foot. His axe reaches farther than the sword. Half beaten he throws off his cloak and comes faster |
| Years after | No fight. He walks through the village at peace, up to the house on the hill, into the evening. The last page follows |

His death is told on the last page and not shown. Chittor stays green.

## How the allies work (0.4.8, commanders since 0.5.1)
The owner's word on 0.5.0: "your army does not help you in the fight". Since 0.5.1:
- **A commander leads.** Hakim Khan Sur at Haldighati, Amar Singh at Dewair (`WarBand.command`). He walks ahead of the
  hero and takes the first free man; the others follow him in. Four men in all, where there were five or six.
- **More against them.** The enemy lines and the gate waves are bigger, so both sides have their hands full.
- **They look for work.** Every half second a free man picks the nearest unengaged foot soldier. The hero always keeps the
  one nearest to him; archers behind him, brutes and the commander are his too.
- **He can help them.** The hero's sword cuts the men his comrades are fighting.
- The duel is still his alone.
- Since 0.5.1 Bahlol Khan tires as the Kiladar does: from the third fall on he hits a little softer and slower.
- Bot runs of whole chapters: at Haldighati he took 14 and his men 7; at Dewair 34-36 and 33-35.
- `scripts/side/warrior.gd` is a man, `clash.gd` a fight between two of them, `war_band.gd` the group. Use the same three in Dewair.
- Every fight is a pair with real opponents: the shield is up when the blade lands. Nobody swings at the air.
- They have no physics bodies and are not targets, so they cannot block Pratap or Chetak or take his blows.
- Bhil archers shoot only at men still coming, never at the one Pratap is fighting. Their arrows pass him by.
- The duel is his alone: both sides stand and watch.
- After Bahlol Khan falls, four of his men lay down their swords and join (GAMEPLAY - FICTIONAL).
- Cost, software renderer: usually 115-245k triangles and 150-250 draw calls (was 75-150k and 100-180). Not measured on a phone yet.

## How Dewair works (0.5.0)
Third on the road, after Haldighati and the hills. If the hills are won, one of his three swordsmen is a second Bhil archer.
`scripts/side/dewair.gd` runs it, `fort_kit.gd` builds the fort from parts, `ram.gd` is the ram and its crew.
1. **The hills, before dawn.** Pickets in the mist. One runs to light the beacon. Caught, the fort sleeps on. If he lights it, arrows fall on the road and the first men out of the gate are one more.
2. **The ram.** It rolls only while Pratap is near and nobody is fighting beside it.
3. **The gate.** Three waves while the ram beats on the doors. Archers on the wall loose together: RAISE SHIELD, and a raised shield stops arrows from above whichever way he faces. A fall repeats the wave, not the whole gate.
4. **The courtyard,** in full sun.
5. **The Kiladar.** He holds some cuts back to make you flinch. At half strength he stands off behind his shield and calls archers to the gallery; the Bhils clear them, and he comes on again. From the second fall on he hits a little softer and slower.
6. The garrison lays down its swords and is spared (GAMEPLAY - FICTIONAL). The flags change.

Cost, software renderer: 130-285 draw calls and 130-310k triangles, the most at the gate (Haldighati: usually 150-250 and 115-245k). **Not measured on a phone.** If the gate is slow on the S24, take men off the band or the wall first.
Test entry points: `Dewair.start_at` = `gate`, `yard` or `duel`; the debug menu has a button for the gate. Suite: `tests/dewair_test.tscn`.

## How the Aravalli hills work (0.6.0)
`scripts/side/hills.gd` runs it, `pony.gd` is a pack pony, `rope_bridge.gd` the bridge. On foot all through, with Rana Punja leading.
1. **The high path.** Ten men on watch look away and back by turns; an eye over each shows which. In tall grass he is seen only
   from 2 m, in the open from 7.5 m. Struck before he has noticed, a man falls to one cut. One shout wakes those within 12 m.
   There is grass between any two of them, so every man can be reached unseen. Being seen only means a fight.
2. **The ambush.** From the edge he sees the column and gives the signal himself (ATTACK). Rocks close the road, Bhils shoot from
   three platforms, his men fight beside him. When the guards of one string of ponies are down, a Bhil leads it into the trees.
   The road ahead opens when all three are away.
3. **Vanish.** Seven men chase him to the bridge. They gain when he stumbles; caught, he takes one blow and gets a lead again.
   Logs and streams can be jumped; run into, he climbs over by himself but loses ground.
4. **The captain, below the falls.** Fast light cuts in strings: turn the first aside. At half strength he throws down his shield
   and gets quicker. His shamshir is the prize.

| Bot | Seen on the path | Falls |
|---|---|---|
| Careful, waits in the grass (5 arrival times) | 0-2 of 10 men | path only |
| Practised, walks straight on | 3 | 0 |
| Clumsy | 4 | 3-4, all in the duel |

Cost: 125-280 draw calls and 60-205k triangles. Leaves cover the screen many times over, so triangles alone mislead. Time a frame,
same software renderer: the hills 204-229 ms, Haldighati 157-243, Dewair's gate 177-181 (the hills were 277-306 before the leaves
got `foliage_wet.gdshader`, no shadows, and fewer far trees). Good only for comparing chapters. **Not measured on a phone.**
If the hills are slow on the S24, take bamboo and near teak away first; the rain costs almost nothing.
Test entry points: `Hills.start_at` = `ambush`, `vanish` or `duel`; the debug menu has a button for the ambush.
Suite: `tests/hills_test.tscn` (PART=watch, road, run or duel runs one part).

## Arms taken from commanders (0.5.1)
The owner's idea, approved on 24 December 2026. `data/war_prizes.gd` holds the list, `scripts/side/war_prize.gd` the piece on the ground.
| Chapter | From | Piece | Attack | Force | Defence | Guard | Stamina |
|---|---|---|---|---|---|---|---|
| - | his own | the First Talwar | 0 | 0 | 0 | 0 | 0 |
| 1 | Bahlol Khan | the Broad Tegha | +4 | +6 | | | |
| 2 | The Qafila-Salar, captain of the column | the Crescent Shamshir | +5 | +6 | | | +8 |
| 4 | Abdullah Khan | the Flanged Gurz | +8 | +16 | | | +8 |
| 6 | The Harawal-Sardar | the Long Tabar | +12 | +18 | | | +10 |
| - | his own | the First Dhal | 0 | 0 | 0 | 0 | 0 |
| 3 | The Kiladar of Dewair | the Gilded Dhal | | | +2 | +10 | |
| 5 | The Faujdar | the Bright Steel Dhal | | | +6 | +12 | +5 |

One point is one part in a hundred. **Force** is how much a blow wears down a commander's guard.

The rules since 1.8.4 (`prizes_test` holds them):
- The First Talwar and the First Dhal are the measure. **No piece takes anything away**, and the next one of a kind is nowhere worse than the one before. (In 1.8.2 and
  1.8.3 each piece also cost something, and the owner was right that nobody would pick them.)
- So the pieces themselves leave no choice between them. The choice is **practice**: every piece taken brings two steps, twelve in all, to be put into any of the five
  lines, at most six in one, and moved as often as one likes. A step is worth Attack 1, Force 2, Defence 1, Guard 2 or Stamina 2. It counts with every weapon.
- Sword, shield, practice and the armoury all work together: the points of the arms and of practice are added up, and the armoury's piece multiplies that.
- **Spear and bow keep up:** each has the points of the best blade he has won, whichever he carries, and a little of its own: the bhala Attack +4 and Stamina +6, the bow Attack +4 and
  Force +6. What sets them apart is how they fight: the reach of the one, the distance and the ten arrows of the other.
- Names, tales, points and the pattern of attack are on the arms page (`arms_page.gd`: Blades, Shields, Spear and bow, Practice). Its numbers are worked out from what the fight uses.

- It stays where he fell; walk to it and take it. It is kept from then on, and seen in Pratap's hand.
- Chosen with "Change arms" on the campaign map. The codex lists what has been taken.
- Every chapter can be won with what he starts with. **Nothing is for sale yet**; the spear and the bow are to be (`BILLING_DESIGN.md`, `data/premium.gd`). Selling needs a
  Play Console account and a Play release (`armoury.gd` and `store.gd` of the old 2D game are not used).
- Label: GAMEPLAY - FICTIONAL.

## Rewards, gold and the armoury (1.3.1)
All of it GAMEPLAY - FICTIONAL, names too. One list, `data/gear.gd` (class `Gear`): what a piece does, where it is worn, what it costs.
- **One piece for each place on him; nothing adds up.** A commander's first defeat leaves a piece, his as long as the chapter is won
  (so it is not stored, cannot be lost, and old saves have it). `RewardCard` shows it with before and after.
- Captured arms change only what is seen in his hands.
- **Gold** (new numbers after 1.8.4, reckoned in `GOLD.md`): small soldier 1, trained 2, great 5, officer 10, commander 25; chapter 60 and each sun 20, once.
  The small men of a chapter hold a fixed sum in all, however often it is played. Not in the ring, not in a duel fought again.
- What men bring goes into a purse (`SideLevel._purse`) and becomes his where he is put on record (`Halfway`), in the same write to disk.
  After a fall, or when the app was closed, the men since then are there again and so is their gold.
- **Armoury** on the map (`ArmouryPage`): seven pieces, 2,600 gold in all. What is weaker than something he has is not sold.
- Great blows still go through every shield and must be dodged.
- **After three falls** to one commander `HelpCard` offers free help for that fight (40 health, once in each try, when he is badly hurt) and
  one thing he can pay for. It costs no sun. Refused, it asks again after three more.
- The commanders of Udaipur, Chavand and Amar Singh's chapter are 15, 25 and 35% stronger than in 1.3.0, for all this.
- Real money: only a design, `BILLING_DESIGN.md`.

## Going on after the app was closed (1.3.1)
`scripts/side/halfway.gd`: one record for each chapter begun, written at every checkpoint and every act. The map offers "Go on where he was".

## How a cut looks (1.2.0)
- Men and land stay realistic; the light of a sword is drawn, in flat bands of colour with a dark edge. It is painted by the blade itself, never laid over it at a fixed angle.
- A cut has a rhythm: he gathers, the blade goes through in a flash, the end of it stands. The blade is where it was at the moment of the hit, so blocks and dodges keep their timing.
- Every cut flows out of the last pose.
- One frame in ink, once, on the last cut of Sunset. Nothing flickers.
- A jump does not take the picture with it.

## The dhal (1.3.0)
- Whoever carries a shield blocks with it (`shield_hold.gd`), hero, commanders, soldiers and allies; the sword waits behind. Only a man without one, or who has lost it, wards with his blade.
- Holding BLOCK he can walk, slowly, forward or back. A blow drives the shield in; a parry thrusts it out.
- Under falling arrows it goes over the head. At most four arrows stick in it, for under two seconds, and fall off as he lowers it.
- Dewair 1606, before the last standard: open ground under bowmen (`arrow_storm.gd`). Walk beneath the shield, run between flights; close with their men and the bowmen hold their arrows. Not one arrow through gives courage. Label: GAMEPLAY - FICTIONAL.

## 1.0 and after
Since 1.1.0 Amar Singh's first chapter follows (`heir.gd`, Dewair 1606): three standards, the walk under the arrows, the charge, the spear, the duel.
Version 1.0 is the story of Maharana Pratap: six chapters and the Chronicle. After its last page the game announces
the next legend, Amar Singh (Dewair, 1606), as coming soon. Work on him starts once 1.0 is live; a first draft of a
chapter is in the git history (commit `b3fab1e`). Named after him in the chapter list: Tanaji, Lakshmibai, Lachit Borphukan.

## The map
The land is painted from real elevation data by `tools/map/paint_mewar.py`; places sit at their real
coordinates (the hills stop is only a general area). The coloured ground around a place shows who holds it in the
game. It is not a record of historical borders.

## Rules
- Story cards keep the labels INSPIRED BY HISTORY, TRADITIONAL ACCOUNT, GAMEPLAY - FICTIONAL.
- The hero never kills men who have surrendered.
- Pratap's son Amar Singh killing the commander at Dewair, and 36,000 men surrendering, are popular claims
  found on general websites. Find an academic source before either is shown as fact.
- Allies cost frame rate: measure on the S24 before raising their number.

## Sources so far (all secondary)
- https://en.wikipedia.org/wiki/Maharana_Pratap
- https://wikiwand.com/simple/Battle_of_Dewair
- https://www.rajras.in/1582-battle-of-dewair/
- See `HISTORICAL_REFERENCES.md` for Dewair in detail

## The bhala, a second weapon (1.4.0)
Asked for by the testers: the sword alone grows stale over seven chapters. From chapter 2 on he has both, and the player changes with one button (keyboard Q, pad up) whenever he is
not in the middle of a blow. The choice is saved. The sword loses nothing; nobody has to use the spear.
- **How it differs:** two thrusts, the shaft from above, a long lunge. It reaches a step further than the sword and does 15 % less to a man right in front of him. He still blocks with the dhal.
- **Forms, one more in each chapter** (once open they stay open, also when an earlier chapter is played again): 2 First Gust (ATTACK out of a roll) and the last form, Spear of
  Destruction (heart button, commander under a tenth); 3 Falling Hail (ATTACK in a jump); 4 Whirlwind (fourth blow, all round); 5 Piercing Gale (heart, towards); 6 Sky Spear (heart, in a
  jump); 7 Eye of the Storm (heart, at rest). A form that is not open yet is the ordinary move, never a dead button. List: Pause > Spear forms.
- **Put away by itself:** on horseback, on the ladder, at the bow, in scenes at peace, while he picks up a captured arm.
- Code: `bhala_hold.gd` (his hands on the shaft), `storm_forms.gd` (list, what is open), `hero3d.gd` (blows). Test: `bhala_test`.

## Weight and touch (1.6.0)
- **Elephant** (`elephant_gait.gd`): four beats, each foot planted on the real ground until it is lifted; body, head, ears, trunk and cloth follow on springs. Both elephants use it.
- **Fire arrows** (`fire_rain.gd`): one light for the whole flight, however many arrows.
- **Bhala** (`bhala_hold.gd`, `flex.gdshader`): the shaft bends and settles, a shield throws it back, the lunge steps in with both feet on the ground. Since 1.8.3 it goes round once at his side when
  he takes it in hand (any blow breaks that off), sways with his breath and stride, has a sharper sound than the sword, dust under the rear foot in the lunge, and a ring of wind where it strikes at full length.
- **Bow** (`bow_hold.gd`, `hero_bow.gd`): limbs bend, string hums. It still aims by itself; a thumb slid up or down on ATTACK aims higher or lower, and points of light show the way.
- **Movement pad** (`touch_stick.gd`): follows a thumb past its rim, speed grows smoothly, a thumb left down through a scene is taken up again.

## The bow, a third weapon (1.5.0)
Asked for after the bhala was tried on a phone and liked. From chapter 3 on the weapon button goes round: sword, spear, bow. The choice is saved, nobody has to use it.
- **No aiming with the thumb:** he shoots at the nearest man before him (up to 10.5 m), or at one who is upon him from behind. Tap ATTACK: a quick arrow, which a raised shield stops. Hold
  it (0.55 s) until the bow is full: it strikes like a heavy blow, three times as hard. While he draws he can only walk and has no guard; dodge or block breaks the draw off.
- **Ten arrows for a fight** (since 1.8.3), shown as marks round the attack button. None comes back by itself: a full quiver again at a checkpoint, before a duel and for every try. With none left the button
  strikes with the bow itself, so it is never dead, and the game says once that the quiver is empty.
- **Into the opening:** an arrow into a man whose guard is broken, who reels, or whose great blow has found only air strikes half as hard again (`HeroBow.OPENED`, on top of the 1.8 that every blow has
  against a broken guard). The game says so when the guard breaks; the points of light that show the arrow's way turn gold.
- **Block** still uses the dhal: the bow goes into the other hand for so long.
- **Commanders** meet an arrow like a cut: light ones on the shield, and they learn from repeated ones. Running away and shooting does not win a duel (0 of 5 in the bot runs), nor does hammering (0 of 5).
- **Forms, one or more in each chapter:** 3 Shooting Star (ATTACK out of a roll), Rain of Stars (heart, at rest) and the last form, the Pole Star (heart, commander under a tenth); 4 Falling
  Stars (ATTACK in a jump); 5 Stars in a Row (a full bow goes through one man to the next); 6 the Comet (heart, towards); 7 Crown of Stars (heart, in a jump). Before a form is open the move is
  an ordinary shot or the rain. List: Pause > Bow forms. Heart with the stick away from the enemy is still the shield of the sun.
- **Put away by itself:** on horseback, on the ladder, at the ford (that scene has its own bow), in scenes at peace, while he picks up a captured arm.
- Code: `hero_bow.gd` (shots, quiver, powers), `star_forms.gd` (list), `bow_hold.gd` (his arms). Test: `hero_bow_test`.

## Before the commander (1.8.0)
Asked for because the commanders came too early. All of it is **GAMEPLAY - FICTIONAL**: the men have ranks, no names, and no source is claimed for them.
- **Mini-bosses** (`data/champions.gd`, `champion.gd`): thirteen, one in Haldighati, two in every other chapter. Each has a bar, a coat, a trick and cuts of his own; the road is shut
  until he falls; his men come at two thirds and at one third of his strength. He pays 10 gold (a commander 25).
- **The restriction:** the last one of each chapter stands before the commander, whose fight cannot begin while he stands.
- **The wounds:** only the worst are bound after him (to 62 of 100); the rest goes with the hero into the commander's fight. After a fall both are whole, as always.
- **Ground to take** (`ground_hold.gd`), known from Amar Singh's battle: now also in Haldighati (2), the hills, Dewair, Kumbhalgarh, Udaipur and Chavand.
- Test: `champion_test`.

## Bodies and faces (1.8.0)
(The computer-made voices of 1.8.0 were taken out in 1.8.1 at the owner's wish, with their setting, their written lines and their credits.)
- **Bodies** (`living_body.gd`): laid over every clip: gaze, breath, lean, the jolt of a blow; clips of the named men run in curves instead of straight pieces.
- **Faces** (`tools/character_pipeline/face_shapes.py`): eight shapes on twelve models. Common soldiers have no moving faces, to keep the picture fast.

## A commander who learns (1.8.4)
Asked for by the owner. Code: `scripts/3d/foe_mind.gd`; test: `mind_test`. Only the seven commanders have it, not their guards, not the ring. GAMEPLAY - FICTIONAL, every word of theirs too.
- **What he watches:** how the hero opens (plain cuts, the great cut, out of a jump, the spear at its length, the bow) and how he meets a blow (rolls away, turns it, stands behind the shield).
- **When he knows it:** 4 of the last 5 openings the same on Normal (5 of 6 on Easy, 3 of 4 on Hard); 3 of the last 4 defences. He then steps back and **says so in words over his head**; only after
  that does he use it. The first time for each habit the game adds the way out.
- **What he does:** cuts, great cut, jump: gone before it lands, then back with a blow that can be seen. Spear and bow: in behind his shield. Rolling and turning: he holds his blade back. Shield:
  every other string is the great red blow. At least 4.5 s between two answers (Easy 6.0, Hard 2.8), never out of an open guard, and the great powers go through.
- **How to beat it:** two other openings in a row. He loses the thread, "YOU SURPRISED HIM", his guard suffers, and he learns nothing new for 7 s. Cuts out of a dodge and the powers cannot be learnt.
- **After a fall** he has a word for it and must see the habit again, though not from the beginning.
- Sixteen lines for each commander: ten, and a second one for what comes most often, so that he does not repeat himself. Soldiers' talk, nothing on faith or people. He speaks only to a man within
  nine metres, and his words stay clear of the buttons and of the messages above.

## The names of the arms (1.8.4)
Old words, given for this game (GAMEPLAY - FICTIONAL; no source names Pratap's arms so). The page shows name, kind and meaning.

| Name | What it is | Meaning |
|---|---|---|
| Sangini | the First Talwar | the companion |
| Toofan | the Broad Tegha | the storm |
| Naagin | the Crescent Shamshir | the serpent |
| Vajraghat | the Flanged Gurz | the thunderstroke |
| Pralay | the Long Tabar | the end of all things |
| Prahari | the First Dhal | the sentinel |
| Suryamukh | the Gilded Dhal | the face of the sun |
| Abhedya | the Bright Steel Dhal | that which nothing pierces |
| Bijli | the Bhala | lightning |
| Baaz | the Bow | the falcon |

In the gold armoury seven plain names changed: Desert Quilt, Thunder Wheel, Sash of the Long Breath, Last Well Flask, Heart of the Nagara, Blade of Seven Folds, Iron-Rain Mail. The pieces themselves are the same.

## Three lives against a commander (1.8.4)
Asked for by the owner. In 1.8.3 the three lives were for the whole chapter; now they are for the fight that matters.
- **On the road** nobody counts: he falls, and is back at his last checkpoint, as often as it takes. That goes for the guard before a commander and all other fights, too.
- **The commander** (Normal and Hard): three fights. The hearts appear under his bars as it begins, with "THREE LIVES for this fight", then "TWO LIVES LEFT" and "THE LAST LIFE".
- **After the third** a page lets the player choose: the last checkpoint before the commander (the last stretch of road again), or the chapter from its first step. Three new lives either way. What
  is won stays: gold on record, arms, robes.
- On Easy the shield arm of an officer (6 blows) and a commander (8) tires and his guard breaks, so that the story can be finished without ever blocking (`Foe3D.TIRES`).
- On Easy nobody counts. Not in the ring, not in a duel fought again.
- On disk from the moment he falls (`Halfway`: `lives`, and `before`, the checkpoint he goes back to): closing the game gives none back.
- On the last life the free help (`HelpCard`) is offered.
- Code: `side_level.gd` (`LIVES`, `counts_lives`, `_spent`), `HudBar.Lives`. Test: `lives_test`.
