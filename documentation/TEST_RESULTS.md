# Test results


## 1.11.1 (code 55), 31 Dec 2026: the build for the closed test
- The game's privacy page names the public policy, the publisher and the contact address. Nothing else in the game changed.
- Suite: 65 test files, clean but for the known messages of `physics3d`.
- 1.11.0 was played on the owner's phone and works, as the owner reports.

## 1.11.0 (code 54), 31 Dec 2026: the first look

- **The first look.** The first start opens on a full picture of Pratap, not on an empty screen; own boot picture. Haze between near and far, worn stone, stained fort walls, soft rims on leaves (the pale halo is gone from the plant pictures), rounder and lighter sword strokes, framed pages, larger words over the buttons.
- **A reason to come back.** The Arena has a duel of the day: a new pair every day, harder at the weekend, no gold for it (gold stays hard to find). Seven days won, not necessarily in a row, give the robe "Seven mornings". The page says nothing about online duels but "coming soon".
- **Weak phones.** Settings > Picture and Settings > Detail; "Automatic" now drops the costly things one by one, the soft leaf rims first (they cost 5 to 8 per cent).
- **Small screens (854x480), first minute of all seven chapters, English and Hindi.** Put right: the hint about the reins ran under the pause button; the name of a form lay on the gold; "Three lives" stood over the commander's title.
- **Strokes from the saddle** had a tail and a kink, because raising the sword and the speed of the horse were painted too. Only the cut is painted now.
- **Chavand, night ride:** a dark tree near the lens hid the rider for a moment, on a 4:3 screen the whole picture. Gone; a script looked for the like in all seven chapters and found no other.
- **The lake at Udaipur:** the wood on the far shore has no seam any more and lies mirrored in the water; the shields along the boats are dark dhals with a brass rim.
- **On the ladder** the coat no longer comes through the cape.
- **Store:** eight new screenshots of the game as it looks now, taken from the running game.
- 28 runs of a wild player through all seven chapters (14 on the test engine, 14 on the release engine; the last 14 on the final code): no crash, no script error.
- The finished APK opens all seven chapters without an error.
- Looked at in pictures: first minutes of all seven chapters at 854x480 (English) and 1024x768 (Hindi); eight later acts at 854x480.
- Suite: 65 test files, clean but for the known messages of `physics3d`; the same with the game forced into Hindi (61 files, before the last change to the lake). Duel bots, Normal: the average player won 18 of 18 within three tries, the beginner 16 of 18.
- **Not done:** no native speaker has read the Hindi.


## 1.10.2 (code 53), 30 Dec 2026: beaten officers stay beaten

- **A crash report from a phone (moto g34 5G, 1.10.1), last chapter.** The message was cut off: about 37 of its 90 lines came, not the end and not Android's reason. By the count of lines the game closed some four minutes after the last one we have, about where Sultan Khan is fought.
- **Fault found there and mended.** Whoever went on from a place well beyond an officer he had beaten ("Continue" after closing the game, or "Last checkpoint" after three lost lives) had that officer begin again from afar, be sent away and begin again, for as long as he was on foot: about 30 new men a second (1,043 counted in one run of the last chapter). It also took the checkpoint back to that officer. In every chapter; since the officers came in 1.8.0.
  This is the **likeliest cause found, not a proved one**: the end of the report is missing, it needs the player to have gone on from a checkpoint in that way, and on the computer the fault slowed the game but did not close it.
- `resume_test` now asks at every place to go on from whether the officers stay beaten: 20 places failed before, none now (559 checks).
- **The crash report** puts Android's reason and the last moments first, names chapter and act, and is short enough for one message.
- Suite: 65 test files, clean but for the known messages of `physics3d`. 14 runs of a wild player through all seven chapters (7 on the test engine, 7 on the release engine): no crash; one engine message, mended (mounting with an undrawn bow). The finished APK opens all seven chapters without an error. Played on the phone by the lead of the project on 30 Dec 2026: works well, no crash. One good run; the cause of the crash in 1.10.1 stays unproved.


## 1.10.1 (code 52), 29 Dec 2026: the last look, start to end

Every chapter was looked at in pictures from its first step to its last, in Hindi, with the pause, settings, help, defeat, victory and reward cards. Put right:

- **The commanders' entrances.** The sky ended in a straight edge at the side of the picture (Haldighati, the Hills, Kumbhalgarh, Udaipur), and helmets hid the faces the scene is there to show. The sky now turns with the lens, and the lens stands further to the front.
- **Dewair.** The arrival scene ended late and gave the controls back while the picture was still on the commander.
- **A long jump of the hero** (a duel begun from the map) is now a cut from black; before, the picture flew over the land.
- **The Hindi, all 1,449 lines read again:** about thirty corrected (one named the wrong sword at the waterfall, one could be read as Pratap's own envoys going to Akbar, "On" in Settings read "forward"), and the spelling of two titles made one.
- "Restart level" in the pause now says "Restart chapter", as everywhere else.
- **Not done:** not seen on a phone; no native speaker has read the Hindi.


## 1.10.0 (code 51), 29 Dec 2026: Hindi and English in one game

- A button in the menu and two in Settings change the language at once; the choice is kept. The first start follows the phone: Hindi if the phone is in Hindi, else English. Nothing is downloaded.
- `scripts/managers/hindi.gd` translates each line as it is drawn, from `data/hindi.json`; the game itself keeps working with the English lines. Letters: Mukta and Rozha One (OFL).
- `hindi_test`: 118 checks. In Hindi every page fits in three screen shapes, nothing on the pages stays English but the licences, names and numbers stand in their place, and the typefaces hold every letter.
- The other tests were also run with the game forced into Hindi (61 files): all passed. What stayed English there is the old game that cannot be reached, the licences, test rooms and gamepad signs.
- **Not done:** no native speaker has read the Hindi. It has not been seen on a phone.


## 1.9.5 (code 50), 28 Dec 2026: footwork, ledges, controller, horses, gates, the Arena

**Footwork, ledges, controller (28 Dec 2026). Not tried on a phone, not tried with a real controller.**
- **Pratap's legs.** Before, he hung in the air in one pose and stopped dead out of a run. Now he pushes off, tucks and reaches for the ground, his knees give when he lands, and he plants a foot and skids to a stop
  (`footwork.gd`). The men who leap from roof to roof and boat to boat do the same in the air. `footwork_test`: 15 checks.
- **Ledges at Udaipur** (`ledge_catch.gd`). A leap that falls a little short is not lost: he catches the edge, hangs, and pulls himself up; unhurt. JUMP pulls him up at once. Whoever runs off without a leap
  still falls. `ledge_test`: 8 checks.
- **Jump grace.** A tenth of a second after an edge he can still jump. **Fault found and mended:** a JUMP pressed a moment too early was forgotten.
- **Fault found and mended: the first title of every chapter was never seen.** It stood about 5,000 points above the screen, because it was placed before its words had a width; 1.8.4 has the fault too.
  `title_test`: 28 checks in all seven chapters.
- **Openings.** Every chapter opens near Pratap (Amar Singh in the last) and draws back into the place; before, it was one still, distant picture for four seconds.
- **The commander's entrance.** Before the duel the picture goes to his face for about two seconds, his name at the foot, then back to the two of them; neither can strike meanwhile. Once, not on a second life, and
  not where a duel begins on horseback. `entrance_test`: 30 checks in five chapters. 42 duels fought by bots with it (average and beginner, Normal): all won within three tries, as before it.
- **Looked at, 12 stretches in 7 chapters and the end of 5 duels.** Put right: the palash trees of the dry chapters shone bright green among the others; boulders on the forest hill stood on their
  toes; the full moon stood behind the health bar, pressed flat (now round, in open sky, at Chavand and Kumbhalgarh); torchlight painted a bay horse brick-red; the hint about courage came over a title or stayed into a scene; the hint about the spear came after the victory.
- **Pages on a phone.** In 1.9.0 and 1.9.1 the settings page was 25 points taller than the screen, and "Close" was cut (the new line "Clear figures"); put right, and `comfort_test` (36 checks) now measures it.
  The chapter cards show their whole line; six rewards at once keep a margin.
- **Every page, three shapes of screen.** New `page_test` (105 checks): all pages of the menu, map (nothing won, everything won), rewards, armoury, arena, arms, robes, pause, help and controller at 16:9, a long phone and a 4:3 tablet; no word or button outside. It fails on the settings page of 1.9.1, as it should.
- **Cost against 1.8.4,** same machine without a graphics chip, the same six places: 133/130, 134/130, 147/145, 136/136, 243/245, 139/141 ms: no difference that means anything. Udaipur is the slowest here because of edge smoothing in software (289 ms with, 92 without). Not measured on a phone.
- **1.9.3.** On the map the Arena button lay over Chavand (chapter 6) on every phone shape: the buttons stand in two rows now, and `page_test` checks that none lies on a place. "The Aravalli Hills" is no longer cut on a tablet.
  Udaipur: the picture of the city ended in a sliced tower at both ends of the shore; the palace is whole now, with its reflection. Looked at in all shapes named, not on a phone.
- **1.9.5.** Credits > Privacy: Google asks for the privacy text inside the game too, and it was missing. `page_test` now 108 checks. Store screenshot 3 taken again (the palace whole).
- **1.9.4: his walk** (camp, closing scenes, a light push of the stick, behind the shield). The recorded walk goes 1.27 m/s and he went 2.2, so his feet slid: at the worst step 1.02 m/s, now 0.28. His stride opens by up to a third and the clip follows his pace. Soldiers and enemies: the clip follows their pace (no longer stride). `footwork_test` (18 checks) measures it.
  Found on the way: after a frame of a tenth of a second or more the springs of his knees and body overshot, and he knelt for a moment; they are reckoned in small steps now.
- **Duel bots, 1.9.4** (42 duels, Normal, chapter rewards): the average player won 21 of 21 within three tries, the beginner 19 of 21. Because of those two, 78 more duels a version at Kumbhalgarh with the beginner: within three tries 70 of 78 now, 74 of 78 before the change, the second half 40 of 42 against 38 of 42: chance. So "all within three" in earlier notes was luck for the beginner; about one in twelve of his duels there takes a fourth or fifth try.
- **Enemies who give ground** step backwards; before, their legs walked forwards while they went back.
- **Clear figures** (Settings, off unless chosen): a blue edge round Pratap, an orange one round his enemies, for weak eyes and small or sunlit screens. `comfort_test`: 34 checks. It costs one more drawing of each of them; not measured on a phone.
- **Fault found and mended:** an enemy who had been hit once was drawn twice for the rest of his life (the flash of the blow was never taken off him).
- **Words off the screen:** a bot walked parts of all seven chapters (75 seconds each, and four later acts) and every visible word was measured: none outside.
- **Controller**: Settings, Controller puts any action on any button; names of Xbox and PlayStation pads. `pad_test`: 19 checks, with simulated buttons.
- **Seen and mended in films of all seven chapters:** a dark smudge where words had been; at the ford the health bars lay over Pratap's head and the button showed a sword though he shoots a bow; purple trees behind the last duel of the Heir.

**The ladders and the raft (28 Dec 2026). Not tried on a phone.**
- **Ladders at Kumbhalgarh.** Before, they stood up with nobody near them, Pratap was on the rungs in one frame, and at the top he flew over the wall. Now Pratap and two men take them up out of the grass and walk
  them up; he steps on, climbs in pulls, loses his footing when a stone strikes him, and goes through the gap in the parapet. `kumbhalgarh_test`: 56 checks.
- **The raft in the hills.** Before, the boatman held his pole in the air, the men at the shoal appeared above the stones, and the ride ended in midstream. Now he sets the pole and pushes (it does not slip on the bed),
  the raft gives under weight and rides up on the shoal, the men wade out from the bank, and she is made fast at the landing. `raft_test`: 21 checks.
- Whole suite, 58 files: clean, except the four known engine messages of `physics3d` (13 of 13 checks pass).

**The road to the duels: horses, gates, saddle, elephant (28 Dec 2026). Not tried on a phone.**
- **Horses** (`horse_gait.gd`; Chetak, enemy riders, pack ponies). Before, the hooves slid: at a walk they went back about 1 m/s under a horse doing 2.6. Now a hoof that is down stays on its spot; walk, trot
  (new, there is no clip for it) and gallop by speed; the body follows the slope and the arc of a jump; hoof sound and dust come where and when a hoof lands. `gait_test`: slides under 6 cm at 1.2, 2.1, 4, 6.4 and 10 m/s.
- **Gates** (`heavy_door.gd`). Leaves have weight: they rattle, swing, meet the wall and come back a little, or fall slowly and then fast. Kumbhalgarh: Pratap and his captain lift the beam, carry it off and haul the
  leaves open. Chavand: two guards push the gate shut. **Two faults found and mended:** the court gate at Udaipur and one leaf of the palace gate at Kumbhalgarh opened towards the blow; and at Udaipur the men
  coming in cut through the wall when Pratap stood to one side. New sound of a hinge (`tools/make_creak.py`, computed; not judged by ear).
- **Saddle** (`saddling.gd`). Pratap was on the horse in one frame and on the ground in the next; now he swings a leg over and drops, or vaults up. `horse_test`: 28 of 28.
- **Elephant**: its back stayed level on the hill road; now it goes with the slope. `elephant_test`: 63 of 63.
- Whole suite, 58 files: clean, except the four known engine messages of `physics3d` (13 of 13 checks pass).

**The horse and the skills of his arms (28 Dec 2026). Not tried on a phone.**
- The pad is the reins: back slows the horse from the gallop to a walk and to a stand, forward sends him on, and he keeps the pace he is left in. Before, he ran on whenever the
  thumb was lifted. At a walk he stops before stakes without rearing; told to JUMP from too near, he takes his own run-up.
- In the saddle: DODGE hangs at the flank (blows and arrows pass over), pad up stands on the saddle (a cut from there counts 1.5 times), JUMP from there or again in the
  air is a somersault, JUMP on a standing horse makes him rear and puts the small fry before him on their backs. Only where the player has the reins: not in the joust, not
  before Man Singh's elephant, not at Chetak's last leap. `horse_test`: 24 of 24.
- One skill for each of his five blades and three shields, for gold, on the page of his arms (`data/arm_skills.gd`). `skills_test`: 26 of 26.
- **Gold is scarce now** (`GOLD.md`): one march brings about 1,450 (before about 3,500), everything together costs 5,200. `gold_test`: 58 of 58. Without buying anything the bots still
  won 20 of 21 fights (beginner) and 21 of 21 (average) on Normal within three tries, 42 fights at the seven commanders.
- **The Arena**, first stage of `MULTIPLAYER_PLAN.md`: a duel against the computer from the map, and the engine for duels between two phones. `duel_core_test` 55 checks, `arena_test` 25.
  - **Against other players, anywhere** (`MULTIPLAYER_PLAN.md`, stage 2): `arena_server_test` 51 checks (matching, bad lines, leaving, change of network, cheats, floods, 40 players at once, a real server
    process), `arena_line_test` 16 checks (the player's own way from the button to the result and to deleting his record). Until a server stands the page says "Online duels: coming soon" and the store presets have no internet permission. **Not tried:** a rented server, real phones.
  Two simulated phones saw the same duel on six kinds of line, down to every fifth packet lost. **Not tried:** two real phones, a real network.

- **The game closed after Udaipur (crash report from the phone).** Cause: the chapter was left with the **spear** in Pratap's hand. As the scene was taken down the grip of the spear still asked it for the nearest enemy; a release build closes on that. The robe and the Faujdar had nothing to do with it. It could happen on leaving any chapter with the spear out, also from the pause page.
  - Repeated on a PC with a release build: the same last line as on the phone, then signal 11.
  - Now no hold or pose works on a scene that is gone, and `Game` deletes the old scene the moment it is taken down.
  - `leave_test`: out of all seven chapters at many moments, from the last page too, with talwar, spear and bow, 96 of 96. Before: Udaipur failed every time.
- **The torch on the night ride to Chavand floated.** It was fixed to the horse. Now it is in his left hand (`HandTorch`), held out as he lights a beacon; the sword arm is free. The men with torches at Dewair, Kumbhalgarh, the ford and the gate had fire on the hand and no stick: they carry the same torch.
- Not tried on a phone.

## 1.8.4 (code 44), 28 Dec 2026: arms that are a step up, three lives against a commander, a commander who learns, names
- **No arm takes anything away any more.** The First Talwar and the First Dhal are nought in everything; each next blade and shield is nowhere worse than the one before (`prizes_test`, 65 checks,
  `kumbhalgarh_test` and `chavand_test` measure it in the fight). New line **Force**: how much a blow wears down a commander's guard.
- **Three lives, only against the commander** (Normal and Hard). A fall on the road costs nothing but the way back to the checkpoint. After the third lost fight the player chooses the last
  checkpoint or the chapter from its start (`lives_test`, 21 checks). Replaces the rule of 1.8.3.
- **The commander learns:** he notices how he is attacked and how his blows are met, says so in words, and only then uses it; two other openings in a row surprise him (`mind_test`, 31 checks).
- **Every arm has a name of its own**, with what it is and what the word means beside it; seven gold pieces have livelier names.
- **Practice:** two steps for each piece taken, put where the player likes and moved at will; at most six in one line. A spoilt save gives no more than is due.
- **Spear and bow** are as good as his best blade and a little more, and have cards on the arms page. The question whether they are his is built (`data/premium.gd`) and switched off:
  **nothing can be bought, everybody has both** (`BILLING_DESIGN.md`).
- The last three commanders were given 7, 6 and 12 in a hundred more strength, because he now comes to them better armed.
- Commander fights by the average bot on Normal, armed as a player is who wins chapter after chapter, his steps shared between Attack, Defence and Stamina. Tries on average, share won within three:

| | Hills | Dewair | Kumbhalgarh | Udaipur | Chavand | Amar Singh | within three |
|---|---|---|---|---|---|---|---|
| Sword | 1.0 | 1.3 | 1.3 | 1.0 | 1.0 | 1.2 | 21 of 21 |
| Sword, none of the taken arms | - | - | - | 1.2 | 1.0 | 1.2 | 12 of 12 |
| Spear | 1.0 | 1.2 | 1.8 | 1.2 | 1.0 | 1.0 | 24 of 24 |
| Bow with ten arrows, then the sword | - | 1.0 | 1.2 | 1.0 | 1.2 | 1.2 | 20 of 20 |

  Three to four fights each, so a rough picture. The last three columns are with the stronger commanders. With the taken arms he had on average 28 and 25 health more left at the end at Amar Singh's
  battle and at Udaipur; at Chavand 25 less, which is chance in so few fights. The spear now ends fights a little sooner than the sword.
- The same fights again with the commanders who learn, on the final code (Normal, tries on average):

| | Hills | Dewair | Kumbhalgarh | Udaipur | Chavand | Amar Singh | within three |
|---|---|---|---|---|---|---|---|
| Sword | 1.1 | 1.4 | 1.3 | 1.1 | 1.1 | 1.1 | 42 of 42 |
| Spear | 1.2 | 1.2 | 1.5 | 1.5 | 1.5 | 1.0 | 24 of 24 |
| Bow with ten arrows, then the sword | - | 1.2 | 1.2 | 1.0 | 1.0 | 1.0 | 20 of 20 |

  Before the last change he answered a little oftener, and 3 of 42 sword fights took more than three tries; now he rests longer (4.5 s) and keeps less over a fall.
- **Hammering without blocking does not win:** a bot that does nothing else won 3 of 10 fights on Normal, given twelve tries and more for each.
- The bots do not change their ways when they are read, a player can; so how it feels to surprise him is not measured. Haldighati's commander is checked in `mind_test`, not by these bots.
- **Found in the last look through everything, and mended:**
  - On Easy a player who only walks and taps ATTACK could not get past the officer before a commander (since 1.8.0): the officer caught every blow for ever. Now, on Easy only, the sixth blow he
    catches breaks his guard, a commander's eighth (`fair_test`). With that the `newcomer_test` bot finished **all seven chapters on Easy** from a fresh save, nought to two falls each, also the
    Kiladar and the Faujdar whom he had never beaten. With twelve blows for the commanders he did not finish the last two, so it is eight. A bot pressing buttons at random finished all seven too,
    before this change. On the road these bots cannot fall.
  - A commander could speak while far out of sight, and his words could lie over a button. He says each thing in two ways now.
  - The hint for a habit he has read came even if he had lost it again by then.
  - Heads: a turn too small to measure gave an engine error for one frame.
  - The black bands of a scene cut the commander's bars in two; the bars go now.
- All 50 test files, none failed (`physics3d`: the four known picture errors).
- APK made of this state for the phone: 119,366,485 bytes, arm64, target Android 16, signed with the **test** key (not for the Play Store). All seven chapters load from the finished package.
- Not tried on a phone.

## 1.8.3 (code 43), 28 Dec 2026: the button of the final blow
- **The final blow has a button of its own**, large and red: it shows when a commander has a tenth of his strength left, is dim and says GO TO HIM while he is out of reach, and a press
  in the middle of a cut is remembered for two seconds. For five seconds ordinary cuts cannot end him, so nobody loses it by striking on (`moves_test`). It used to share the sun button.
- **Three lives** for a chapter on Normal and Hard, none counted on Easy (`lives_test`, 13 checks: on disk as he falls, not given back by closing the game, the last life, the page at the end, Easy).
- **Ten arrows** for a fight, none comes back by itself; half as deep again into an open guard, and the game says when that is (`hero_bow_test`).
- **Bhala:** goes round once as it is taken in hand, breathes with him, shows a thrust at full length (`bhala_test`).
- Found on the way, older than this version: right after a title a message could be written far below the edge of the screen, and long ones stood off the middle. Mended, and
  `comfort_test` now looks at both.
- APK made of this state for the phone: 119,341,609 bytes, arm64, target Android 16, signed with the **test** key (not for the Play Store). All seven chapters load from the finished package.
- All 49 test files, none failed (`physics3d`: the four known picture errors).
- Commander fights by the average bot on Normal, tries by commander on average and share won within three: sword 1.0 to 2.0, 18 of 18; bow with ten arrows, then the sword, 1.0 to 1.8, 20 of 20;
  bhala 1.0 to 3.0, 22 of 24. The bot ends them with the sun button, which still works; the button of the final blow is checked in `moves_test`.
- How often such a player would lose the last life, reckoned from the falls in these fights and those before the commander: about 6 chapters in 100 at Kumbhalgarh, hardly ever elsewhere. A rough
  figure: two fights for each of the smaller commanders, and falls on the road are not in it.
- Not tried on a phone.

## 1.8.2 (code 42), 28 Dec 2026: the arms of Pratap
- New arms page with names, tales, points and attack patterns; the arms taken from commanders now do in the fight what the page says (`prizes_test`, `chavand_test`, `kumbhalgarh_test` measure it).
- All 48 test files, none failed (`physics3d`: the four known picture errors).
- The commanders were **not** fought again by the bots with the taken arms: the points are small (6 in a hundred at most) and each has its price. Not tried on a phone.

## 1.8.1 (code 41), 28 Dec 2026: the voices taken out
The owner did not find the computer-made voices good enough. Gone with them: 124 sound files, the written lines, the two rows in Settings, the moving of the mouth to words, the credit
and the licence. The mini-bosses, the longer road, the faces, the breath and the gaze of 1.8.0 are untouched, and so are its measurements below.
- All 48 test files, none failed (`physics3d`: the four known picture errors). `champion_test` lost the checks about voices and has 25 left.
- Not tried on a phone.

## 1.8.0 (code 40), 28 Dec 2026: voices, living faces, mini-bosses
All on Linux, headless or software rendering. **Not tried on any phone yet. The voices have not been heard by the developer:** a speech recogniser listened to them.
- All 48 test files, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New: `champion_test`, 31 checks. Nine older tests set the hero down behind a
  mini-boss or counted the men of a place; they were changed to the new road, their checks were not made easier.
- **All seven chapters played from beginning to end** by a practised bot (it rarely falls, a person takes longer), seconds of play before and now:

| Chapter | Commander's fight begins | Whole chapter |
|---|---|---|
| Haldighati | 72 -> 118 | 254 -> 293 |
| Hills | 145 -> 223 | 328 -> 415 |
| Dewair | 152 -> 196 | 255 -> 299 |
| Kumbhalgarh | 257 -> 328 | 325 -> 392 |
| Udaipur | 229 -> 263 | 306 -> 398 |
| Chavand | 270 -> 308 | 444 -> 418 (it fell twice before, not now) |
| Amar Singh | 207 -> 271 | 245 -> 363 |
| **Together** | **+28 %** | **+20 %** (36 -> 43 minutes) |

- **Tries per mini-boss** (Normal, first try begun with 80 of 100 strength), 2 fights each, all 13 men: average player 1 or 2, the Captain of the Camp 3; beginner 1 to 3, nobody more. The
  Captain of the Wall was measured with one fight of the average player only: the measuring script could not set the other fights up. He is beaten in every full run.
- **Tries per commander**, average player, talwar, 3 fights each: 1.3, 1.3, 1.7, 1.3, 1.7, 1.3, all in 3 or fewer (1.7.0: 1.7, 1.0, 1.7, 1.3, 1.3, 1.0). These fights begin whole; in a real run he may
  bring wounds (never under 62 of 100 on the first try, whole again after a fall). Beginner, spear and bow were not measured again for 1.8.0.
- **Found by the bots and mended:** a mini-boss could be pushed to where no blade reached him, or off a roof; one began while the hero ran over the same ground in another scene.
- **An old fault, found by a test that failed now and then** (1 run in 9 with 1.7.0 too): the seven arrows of the Qafila-Salar's volley could wear out a shield that was held up in time, and the rest
  went through. Arrows from the sky now weigh a third on the shield; nine runs of nine pass and the shield lets none through. His fight was measured before this, so it is now slightly easier than the table says.
- **Voices:** 62 lines, each in Hindi and English, 124 files, 2.4 MB. What the recogniser understood was compared with the text, line by line; the worst were rewritten or spoken again.
  Hindi names and short cries are heard less surely than English.
- **Cost:** breath, gaze and faces add about 0.3 ms a frame for 13 to 21 men (headless, this computer). The speed on a phone is not measured.

## 1.7.0 (code 39), 28 Dec 2026: beside a premium game (see COMPARISON.md)
All on Linux, headless or software rendering. **Not tried on any phone yet, and no real controller was used: its buttons were sent by the test.**
- All 47 test files, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New: `comfort_test`, 31 checks: the parry, guard help, shake, word size,
  moved and mirrored buttons by real touch events, saving them, a controller in fight and menu.
- **Found late:** dragging a button in the new editor did nothing, and the first version of the test missed it because it spoke to the editor directly. The test now goes through the screen: 27 of 31 before the repair, 31 of 31 after.
- **Found and mended:** no menu could be used with a controller; titles and words stood on top of each other; the pause button covered the commander's bar.
- **Tries per commander** (Normal, talwar, gear from rewards, help refused, guard help off), bot, 3 fights each, mean, chapters 2 to 7: average player 1.7, 1.0, 1.7, 1.3, 1.3, 1.0, all in 3 tries or fewer;
  beginner 1.7, 5.0, 1.3, 1.7, 2.3, 1.7, 77 % in 3 or fewer. Average player with the spear: 1.0, 1.7, 1.7, 1.3, 2.3, 1.0 (94 % in 3 or fewer); with the bow: 1.3, 1.0, 1.3, 1.0, 1.3, 1.0 (all). Few fights, so rough. Hard was not measured again. **A bot is not a person.**

## 1.6.0 (code 38), 28 Dec 2026: weight for the elephant, the spear and the bow; a better pad
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 46 test files, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New checks: the bow's limbs, the way of the arrow and aiming by thumb; the whip and
  recoil of the spear; the pad past its rim and through a scene; the elephant's feet, its strength and its fall.
- **Found by the suite and mended:** now and then the elephant had three feet off the ground, when it stopped and set off again within a step.
- **The ride, played by a bot:** whoever blocks every flight of arrows arrives with full strength (80 s). Whoever does nothing sees the elephant fall in the second flight, twice in all,
  and still arrives: after each fall it bears a little more.
- **Chapters and scenes once more with the bow and again with the spear in his hand from the start:** Dewair, Kumbhalgarh, Udaipur, Chavand, Amar Singh, the ford, the messengers, the hills,
  the ground, the smoke run, all pass; with the bow also the raft and the stakes, with the spear also Man Singh's elephant and the allies.
- **Tries per commander** (Normal, gear from rewards, help refused), bot, mean:

| Player | Weapon | Fights each | 2 | 3 | 4 | 5 | 6 | 7 | In 3 tries or fewer |
|---|---|---|---|---|---|---|---|---|---|
| **average** | bhala | 4 | 1.2 | 1.8 | 1.5 | 1.0 | 2.0 | 1.0 | **100%** |
| **average** | bow | 4 | - | 1.2 | 1.0 | 1.0 | 2.0 | 1.0 | **100%** |
| beginner | bhala | 3 | - | 2.0 | 2.0 | 1.3 | 5.3 | 1.0 | 86% |
| beginner | bow | 3 | - | 4.0 | 1.3 | 2.7 | 7.0 | 1.3 | 73% |

- Few fights, so these are rough. Hard was not measured again. Chavand is the hardest fight for a beginner. **A bot is not a person.**
- **Cost of a flight of fire arrows:** at most 372 draw calls and 192,000 triangles, against 272 and 150,000 just before it. The speed on a phone is not measured.

## 1.5.0 (code 37), 28 Dec 2026: the bow
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 46 test files, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New: `hero_bow_test`, 42 checks. `bhala_test` was changed on purpose: the
  weapon button now goes sword, spear, bow, so after the spear comes the bow.
- **Chapters and scenes once more with the bow in his hand from the start, on the final code:** Dewair, Kumbhalgarh, Udaipur, Chavand, Amar Singh, the ford, the messengers, the hills, the raft,
  the stakes, the ground, the captured shield and spear, the smoke run: all pass. For the hills, the raft and the stakes the bow was forced open; in the game it opens with chapter 3.
  The chase over the roofs passes 16 of 17: a player who heeds nothing loses one roof there and not two or more, because quick arrows fell the light guards in half the time. Left so.
- **Tries per commander with the bow** (final values, chapters 3 to 7, gear from rewards, help refused), bot, mean; 13 stands for not beaten in 12 tries:

| Difficulty, player | Fights each | 3 | 4 | 5 | 6 | 7 | In 3 tries or fewer |
|---|---|---|---|---|---|---|---|
| **Normal, average** | 6 | 1.2 | 1.0 | 1.0 | 2.3 | 1.2 | **96%** |
| Normal, beginner | 3 | 2.0 | 1.3 | 8.0 | 11.3 | 2.7 | 53% |
| Hard, average | 2 | 1.5 | 3.0 | 2.0 | 5.5 | 1.0 | 70% |

- **For a beginner the bow is clearly harder than sword or spear** (83 % each in the same check), above all at Udaipur and Chavand. It is a choice, not a must.
- **Running away and shooting:** 0 of 5 commanders beaten. **Only tapping ATTACK:** 0 of 4 (the fifth ran into the time limit of the check and is not counted).
- The bot uses neither the forms nor the change of weapon. **A bot is not a person.**

## 1.4.0 (code 36), 28 Dec 2026: the bhala, arrows that no longer stay
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 45 test files, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New: `bhala_test` 33 checks, `arrows_test` 6.
- **The seven chapter tests, the ford, the ground, the allies and the elephant once more with the spear in his hand from the start:** all pass. Found and mended on the way: after the bow
  at the ford he had neither weapon. `moves_test` was not expected to pass with the spear (6 of 45 fail): those checks are about the sword's own moves.
- **Arrows:** before, one stayed in a man 2.3 s, and under steady fire a commander had some in him all the time. Now it drops out after half a second and he never has more than one. Whoever an arrow
  fells still goes down with it.
- **Tries per commander with the bhala** (chapters 2 to 7, gear from rewards, help refused), bot, mean; 13 stands for not beaten in 12 tries:

| Difficulty, player | Weapon | Fights each | 2 | 3 | 4 | 5 | 6 | 7 | In 3 tries or fewer |
|---|---|---|---|---|---|---|---|---|---|
| **Normal, average** | bhala | 10 | 1.0 | 1.1 | 2.3 | 1.4 | 1.7 | 1.1 | **98%** |
| Normal, average (1.3.1) | talwar | 10 | 1.2 | 1.6 | 1.4 | 1.2 | 1.5 | 1.6 | 100% |
| Normal, beginner | bhala | 3 | 1.3 | 1.0 | 3.3 | 2.7 | 3.0 | 1.3 | 83% |
| Normal, beginner | talwar | 3 | 2.0 | 2.0 | 2.3 | 1.3 | 2.3 | 2.3 | 83% |
| Hard, average | bhala | 2 | 1.0 | 1.5 | 3.5 | 2.5 | 3.0 | 1.5 | 91% |

- **Only tapping ATTACK** (Normal): with the bhala 1 of 9 fights won within 3 tries, with the talwar none of 8; 7 of 24 fights ran into the time limit of the check and are not counted.
- The bot stands further off with the spear and uses neither its forms nor the change of weapon. **A bot is not a person.**

## 1.3.1 (code 35), 27 Dec 2026: checkpoints on disk, rewards, gold, armoury
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 43 test files on the final code, none failed (`physics3d` reports its four known picture errors, 13 of 13 checks pass). New: `resume_test` 485 checks, `gear_test` 30,
  `gold_test` 51. `chavand_test`, `kumbhalgarh_test` and `prizes_test` were changed on purpose: captured arms have no bonuses any more.
- **App killed with `kill -9`:** 174 times in the middle of the seven chapters, every record came back as written (before gold existed; four of the seven runs ended at the
  limit of 40 kills, still in the duel). 30 times while buying in the armoury: gold left plus gold spent was always what had been given.
- **Old saves:** one as 1.3.0 wrote it, one with three and one with five chapters won, damaged values. Rewards and gold for those chapters arrive, once. The owner's real save was not at hand.
- **Tries per commander**, bot, mean; "gold" is rewards plus what the gold of one run through the story buys (assumed 170 a chapter from men), as the game suggests it. Help after three falls
  always refused. 13 stands for not beaten in 12 tries, * for a mean with such a fight in it.

| Difficulty, player | Gear | Fights each | 1 | 2 | 3 | 4 | 5 | 6 | 7 | In 3 tries or fewer |
|---|---|---|---|---|---|---|---|---|---|---|
| Easy, average or beginner | none, rewards or gold | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 100% |
| Normal, average | none | 10 | 1.1 | 1.5 | 1.9 | 2.6 | 1.6 | 2.1 | 5.5* | 85% |
| **Normal, average** | **rewards** | 10 | 1.0 | 1.2 | 1.6 | 1.4 | 1.2 | 1.5 | 1.6 | **100%** |
| Normal, average | gold | 10 | 1.0 | 1.3 | 1.3 | 1.2 | 1.0 | 1.0 | 1.2 | 100% |
| Normal, beginner | none | 10 | 1.4 | 1.8 | 5.8 | 4.5 | 3.4 | 7.9* | 11.6* | 52% |
| Normal, beginner | rewards | 10 | 1.6 | 1.7 | 2.8 | 2.3 | 1.6 | 2.4 | 2.6 | 88% |
| Normal, beginner | gold | 10 | 1.4 | 2.7 | 2.5 | 1.4 | 1.4 | 2.9 | 1.6 | 90% |
| Hard, average | none | 2 | 1.5 | 1.5 | 6.0 | 6.0 | 10.5* | 13* | 13* | 42% |
| Hard, average | rewards | 2 | 1.5 | 1.0 | 2.5 | 2.0 | 1.5 | 2.0 | 3.0 | 92% |
| Hard, average | gold | 2 | 1.5 | 1.0 | 1.0 | 1.5 | 1.0 | 2.0 | 2.0 | 100% |
| Hard, beginner | none | 2 | 4.5 | 3.5 | 7.5 | 8.0* | 13* | 13* | 13* | 21% |
| Hard, beginner | rewards | 2 | 4.5 | 2.5 | 5.5 | 7.5* | 3.5 | 4.5 | 4.0 | 57% |
| Hard, beginner | gold | 2 | 6.5 | 2.0 | 2.0 | 2.5 | 4.0 | 3.5 | 3.5 | 64% |

- Two fights a cell say little; differences of less than one try mean nothing there. **A bot is not a person.**
- **Blocking still matters:** a bot that only taps ATTACK, with rewards and gold gear on Normal, lost 11 of 14 fights (12 tries each).
- Gold from men in one run, measured with the newcomer on Easy: 181 Haldighati, 124 hills, 226 Chavand. The other four runs did not finish: the newcomer never blocks and did not beat
  the commanders of Dewair and Kumbhalgarh; Udaipur and Amar Singh's chapter were cut off by the time limit.
- **An engine crash, found and probably dealt with:** 2 of the first 434 bot fights ended with signal 11 in Godot's sound thread, at the same address as a crash seen in a run of the evening before.
  It fits a known fault of the engine (godotengine/godot#124217). The game now waits for the sound thread once a frame. 175 fights since then, no crash; at that rate one would expect fewer than one, so **this is no proof**.
- After the bot fights only the words on Haldighati changed; all 43 test files ran again, none failed.
- Package (76897196 bytes): menu, map, armoury and all seven chapters opened from the package's own files with the five download parts of 0.17.0, no errors. The parts are unchanged.
- **Every chapter inside the Play bundle:** `ajeya-unsigned.aab` is 135013202 bytes. bundletool 1.17.1 accepts it and gives a download of 108.8 to 110.8 MB for a phone.
  Only permission: vibration. An APK cut from this bundle (110861042 bytes, arm64, test key) opened menu, map, armoury and all seven chapters from its own files,
  without download parts and without errors, and removed two old parts put there before. All 43 test files on the final code, none failed. In the run before it one check of `heir_test`
  (arrows find a man without a shield, a matter of chance) failed once; 19 repeats alone passed.
- Not tried: the bundle as Google Play delivers it, in several pieces. The closed test will be the first time.
- Not measured: the time a frame takes on a phone.

## 1.3.0 (code 34), 26 Dec 2026: the dhal does the shielding, the walk under the arrows
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 39 test files (`newcomer_test` is a bot, below) on the final code, none failed. New: `shield_test` 17; `heir_test` now 28 (the walk under the arrows: with the shield nothing gets through, running without it he is hit four times, a fall starts it again). physics3d's screenshot fails headless, as before.
- Duels alone, skilled bot, Normal, one run each: all seven won, no fall, 19-43 s.
- Whole chapters, newcomer bot on Easy (only walks and taps ATTACK, never blocks), one run each: five of seven finished, 1-7 falls. **He still does not beat the Kiladar at Dewair (17 falls) nor the Faujdar at Udaipur (14).**
- Best time a frame, software renderer, Haldighati, 1.1.0 and this one in turn: 100-102 ms and 101-107 ms. The walk under the arrows was not measured.
- Package (76856469 bytes): three menu pages and all seven chapters opened from the package's own files with the five download parts of 0.17.0, no errors. The parts are unchanged.
- Known: the store trailer and store screenshots still show the older look.

## 1.2.0 (code 33), 26 Dec 2026: sword animation, painted strokes, two dead ends removed
All on Linux, headless or software rendering. **On the owner's phone (owner's report, 26 Dec 2026):** works well.
- All 38 test files (`newcomer_test` is a bot, below) on the final code, none failed. New: `held_test` 8. `moves_test` now 45: no bone may leap as a new cut begins (at most 16 degrees measured; single leaps of 43 to 93 were measured in 1.1.0). Its count of light arcs was changed, because the blade itself now paints most strokes: the test sends a burst of twelve. physics3d's screenshot fails headless, as before.
- **Two dead ends found by the bot, both possible in 1.1.0 too:** in the yard of Kumbhalgarh a man running up from the next stretch stood behind the wall, counted as a guard of the yard, and the gate never opened; at Dewair the commander could be drawn out before his duel was called, and it never began. `held_test` sets both up: 1.1.0 fails, this passes. The commanders of Haldighati, the hills, Kumbhalgarh and Udaipur wait behind their line now as well.
- The roof chase of Udaipur: the torch man needs 1.5 s for a roof, was 1.3. With the new swing the test's good player lost two roofs, not one.
- Duels alone, skilled bot, Normal, one run each: all seven won, one fall in all (Dewair), 17-76 s.
- Whole chapters, newcomer bot on Easy, one run each: five of seven finished, 1-9 falls. **He does not beat the Kiladar at Dewair (17 falls) nor the Faujdar at Udaipur (14).** 1.1.0, run beside it, finished two of seven; the "six of seven" written below was a lucky round. Single runs differ much.
- Best time a frame, software renderer, only for comparing: Haldighati 88-89 ms, Chavand 87-95, Udaipur 97-159, as before. Taken without the strokes or the ink frame in the picture; their cost was not measured.
- Package (76842875 bytes): three menu pages and all seven chapters opened from the package's own files with the five download parts of 0.17.0, no errors. The parts are unchanged.
- Known: the store trailer and store screenshots still show the older look.

## 1.1.0 (code 32), 26 Dec 2026: fair fights, forms of the sun, the Six Swords, Amar Singh's first chapter
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- All 37 test files (`newcomer_test` is a bot, below) on the final code, none failed. New: `fair_test` 36, `moves_test` 44, `heir_test` 24; `powers_test` now 92, `elephant_test` 63. physics3d's screenshot fails headless, as before.
- One earlier run of `elephant_test` ended in an engine crash (signal 11). The addresses lie in Godot's own sound mixing thread. It did not come back in 31 further runs and **is not explained**.
- Duels alone, skilled bot, Normal: all seven won, no fall, 22-42 s. A later run of the last one (Sultan Khan) took two falls and 101 s.
- Duels alone, middling bot, Normal: 0-1 falls in five. Abdullah Khan and Sultan Khan were too hard (6-7 falls, not won in time); after their ground wave and riders were made weaker he won all six tries, with 0-7 falls.
- Whole chapters, newcomer bot who only walks and taps ATTACK: on Easy he finishes six of seven, 3-11 falls. **He does not beat the Faujdar at Udaipur** (14 falls). On Normal he wins no duel. That is meant: nothing is given for falling any more.
- Best time a frame, software renderer, only for comparing: Haldighati and Chavand 86-94 ms, Udaipur 97-161, Amar Singh's chapter 85-119.
- Package (76837354 bytes): three menu pages and all seven chapters opened from the package's own files with the five download parts of 0.17.0, no errors. The parts are unchanged.
- Known: the store trailer still shows the elephant with a sword in its trunk. Store screenshot 1 is new, the others are of 1.0.0.

## 1.0.0 (code 31), 26 Dec 2026: Maharana Pratap's story, complete
Six chapters and the Chronicle, a last page announcing Amar Singh as coming soon, a polish pass over every chapter and menu.
All on Linux, headless or software rendering. **On the owner's phone (owner's report, 26 Dec 2026):** everything works well.
- All 34 test files on the final code, none failed: allies 30, asset 35, bow 12, chase 17, chavand 59, combat 28, cry 20, dewair 29, duel again 27, elephant 55, elephant road 17, extras, ford 14, ground 11, hills 53, kumbhalgarh 55, map 37, meta 20, music 34, physics3d 13 (its screenshot fails headless), powers 86, prizes 33, pursuit 15, raft 19, ring 30, robes 24, settings 26, spear 13, stakes, stand 19, standard 11, store 28, suns 19, udaipur 58.
- Whole chapters, newcomer bot: all six finished, 5/5/4/4/4/4 defeats, 508-675 s. Run before the last changes, which touched only pictures, menu text and package lists.
- Duels alone, skilled bot, final code: all six won in 29-59 s, at most one defeat.
- Best time a frame, software renderer, only for comparing: 120-202 ms at six places in three chapters. Other work had just run on the same machine; not compared with 0.19.0 side by side.
- Package (76286184 bytes): menu, Chronicle and all six chapters opened from the package's own files with the five download parts of 0.17.0, no errors. The parts are unchanged. The download over the network was not repeated for this build.
- Found and fixed: grey bushes and dark blots on walls and grass, flags growing out of the wrong end, a flat menu, a Credits page as tall as the screen, a dashed line for a chain in Udaipur, cloths cut in half on its parapets, a hard black strip in the water.
- Trailer (45.9 s) filmed again, two thirds game footage; eight new store screenshots.

## 0.19.0 (code 30), 26 Dec 2026: film pictures, great attacks, taking ground
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- New `ground_test` 11/11: the bowmen answer the cry and hit only enemies; no standard while there is fighting, one when it is quiet, none in a duel. `powers_test` now 86/86: each of the six great attacks catches a man who does nothing, leaves him alive, and its answer spares him at least 45 % of the harm; the stoop; he gets up once in a life, not twice. `map_test` 35/35: the film comes once and a tap ends it.
- Run on 0.19.0, none failed: dewair 29, hills 53, chavand 59, udaipur 58, kumbhalgarh 55 (clean save), ring 30, combat 28, cry 20, asset 35, raft 19, elephant road 17, bow 12, chase 17, ford 14, elephant 55, music 34, meta 20, allies 30, duel again 27, store 28, spear 13, robes 24, prizes 33, settings 26, stand 19, standard 11, suns 19, pursuit 15, stakes, extras.
- Whole chapters, newcomer bot: all six finished, 4/4/4/4/4/6 defeats, 504-712 s. Duels alone, skilled bot: all six won in 29-61 s, at most one defeat; every commander used his great attack.
- Best time a frame, software renderer, only for comparing: 97-211 ms, as in 0.18.0. Taken without the new attacks in the picture.
- Package (78654025 bytes): Haldighati, Dewair, Kumbhalgarh and a story page opened from the files of a build a few text lines older, with the five download parts of 0.17.0: no loading errors.
- Found and fixed: dust was black for as long as a hard blow holds time; a plain DODGE under a charge rolled along with it, now it rolls through.

## 0.18.0 (code 29), 26 Dec 2026: the men look real
Cloth, steel, hide and skin of all men, dust, blood specks, tents. No model and no fight changed. All on Linux, headless or software rendering. **Not tried on any phone yet.**
- Run on 0.18.0, none failed: dewair 29, hills 53, chavand 59, udaipur 58, kumbhalgarh 55 (with a clean save), ring 30, combat 28, powers 43, cry 20, asset 35, map 32, raft 19, elephant road 17, bow 12, chase 17, ford 14, elephant 55, music 34, meta 20, allies 30, duel again 27, store 28, spear 13, robes 24, prizes 33, settings 26, suns 19, stand 19, standard 11, pursuit 15, stakes. Each suite in its default part.
- After those runs one more fault was found by looking at the pictures: the new skin shading made the war elephants shine like metal. They got a hide of their own. Run again on the final code after that: elephant 55, elephant road 17, kumbhalgarh, ring, asset and robes. The other suites were not run again.
- Package (77,166,967 bytes): Haldighati, Chavand and Kumbhalgarh opened from the package's own files with the five download parts, no errors.
- Best time a frame, software renderer, only for comparing, new (two rounds) against old: Haldighati ride 105-108 / 89 ms, its duel 90 / 86; Chavand camp 97-111 / 91, duel 87-96 / 84; Udaipur court 160-218 / 162, duel 95-116 / 107. The lighter picture keeps the plain look. The elephants' hide was not measured.
- The bots did not play whole chapters again: nothing they meet has changed but the dust of the ground wave.
- Known: menu and chapter pictures and the trailer still show the men as they were in 0.17.0.

## 0.17.0 (code 28), 25 Dec 2026: real-looking land everywhere, the two standards, powers and commanders' tricks
All on Linux, headless or software rendering. **On the owner's phone (owner's report, 26 Dec 2026):** everything works well. No other phone tried yet.
- New `powers_test` 43/43: each of the eight tricks catches a man who does nothing and misses one who gives its answer; the charge stops at a wall; the shield of the sun turns two blows, not three.
- Run on the final code, none failed: dewair 29, hills 53, chavand 59, udaipur 58, kumbhalgarh 55, ring 30, combat 28, cry 20, asset 35, map 32, raft 19, elephant road 17, bow 12, chase 17, ford 14, elephant 55, music 34, meta 20, allies 30, duel again 27, store 28, spear 13, robes 24, prizes 33, settings 26, suns 19, stand 19, standard 11, pursuit 15, stakes. Each suite in its default part.
- Whole chapters, newcomer bot: all six finished, 6/5/6/4/5/6 defeats, 521-701 s. Duels alone, skilled bot: all six won in 29-55 s, at most one defeat.
- Found and fixed: at the ends of a duelling ground a man could stand outside the picture; after the charge Pratap was half out of it.
- APK 76.2 MB. The unpacked package with the five new parts in place starts the hills, Kumbhalgarh, Udaipur and Chavand without errors, and Haldighati without the parts.
- Not measured: whether the tricks feel fair to a person. The bots know nothing of surprise.

## 0.16.0 (code 27), 25 Dec 2026: trial of real-looking land in Haldighati
All on Linux, headless or software rendering. **Not tried on any phone yet.**
- Every `*_test` suite in `tests/` was run in its default part and none failed (elephant, elephant road, ford, raft and chase have further parts, not run). Robes 24/24 after `robes_test` was changed: his chest is steel now, so the dye is measured on the skirt.
- Whole Haldighati by bots: skilled 244 s, 0 defeats; masher 331 s, 3; newcomer 524 s, 6; from the duel on, skilled 180 s, 0 and masher 252 s, 3. The other chapters were not played through; they only share the new models.
- Best time a frame at eight places, software renderer, only for comparing: 81-113 ms, before 122-189 ms; at most 114k triangles, before 172k.
- APK 76.3 MB. The unpacked package starts Haldighati without errors.
- Known: menu and chapter cards still show the old armour; the plants are flat pictures, seen only from the side.


## 0.15.1 (code 26), 25 Dec 2026: new icon and wide picture
Only pictures and version changed. Debug package built (74.9 MB), all scripts parse, store 28/28, settings 26/26; the icons inside the
package were looked at. Themed icons showed the engine's robot; they now show a sun with a spear. Not tried on a phone; other suites not run again.

## 0.15.0 (code 25), 25 Dec 2026: ready for the store's rules
All on Linux, headless or software rendering. Not tried on any phone yet. Back, the pause on leaving the game and the automatic picture depend on the phone and are the things to try.
- Built for Android 16 (API 36), filed as a game, no billing permission; read back from the built package. The store bundle builds unsigned (94.9 MB, two processor types), and signing it by hand with a test key works. Never uploaded to Google Play.
- New `store_test` 28/28: a broken or missing save falls back to the one before, Back pauses and goes on, Back closes the menu's pages, the lighter picture steps down, is taken back when it does not help, and can be set by hand, the licence texts are there.
- Kumbhalgarh ride good 10, fall 4, guns 8. Chavand ford good 9, waves 5, duel 6, after 8. Hills raft good 10. Udaipur chase good 7, fall 8. The other parts of the chapter suites were not run this time.
- map 32, meta 20, music 34, settings 26, combat 28, prizes 33, bow 12, standard 11, allies 30, spear 13, cry 20, robes 24, physics3d 13, suns 19, stand 19, duel again 27, dewair 29, pursuit 15, smoke: none failed. `stakes_test` was not run.
- Whole chapters: Haldighati, skilled 229 s, 0 defeats; hills, skilled 318 s, 0; Dewair, skilled 265 s, 0; Udaipur, masher 363 s, 3.
- Found while preparing: Back closed the whole game in the middle of a fight; a call did not pause it; a phone dying while saving could have lost all progress.

## 0.14.0 (code 24), 25 Dec 2026: the elephant at Kumbhalgarh and the bow at Chavand
All on Linux, headless or software rendering. **On the owner's Samsung S24 Ultra (owner's report):** both new events work well. No other phone tried yet.
- New `elephant_road_test`: good 10, idle 3, fall 4. New `ford_test`: good 9, poor 3, idle 2. None failed. The good part of each was also run on the slim package with the downloaded parts, before the plants in front of the ford were changed.
- Kumbhalgarh climb 16, wall 7, gate 8, guns 8, duel 16. Chavand ride 9, log 4, rope 8, torch 7, waves 5, camp 4, joust 8, duel 6, after 8. Haldighati's elephant (same script) come 11, shield 9, brow 15, after 14; ring open 7. Hills raft good 10, duel 7. Udaipur chase good 7, duel 14.
- map 32, meta 20, music 34, settings 26, combat 28, prizes 33, bow 12, standard 11, allies 30, spear 13, cry 20, robes 24, physics3d 13, suns 19, stand 19, duel again 27, dewair 29, pursuit 15, stakes, smoke: none failed. `physics3d` cannot save its four pictures without a screen.
- Not run this time: the other parts of the hills, Udaipur and the ring. Nothing in them changed.
- Whole chapters: Kumbhalgarh, skilled 318-329 s, 0-2 defeats; masher 423 s, 5; newcomer 603 s, 5. Chavand, skilled 381-389 s, 1; masher 452 s, 4; newcomer 675 s, 6. Every button at random: Kumbhalgarh five seeds, Chavand two, all reach the end.
- Found and fixed: whoever kept tapping ATTACK on the elephant stopped it with every empty swing and needed about 400 s for the ride. An empty swing now counts once in 7 s; the newcomer's whole chapter went from 887 to 603 s.
- `newcomer_test` was changed twice. It gives up after 900 s, not 700, because the chapters are longer. It counts height as getting on: on the ladder it had called a player stuck who was climbing up and down.
- Best time a frame, software renderer, only for comparing: elephant ride 171-188 ms, ford 163-174 ms; elsewhere in those chapters 97-200 ms.
- APK 73.9 MB. No artwork changed; the five files in the `extras` release stay as they are, their SHA-256 values match.

## 0.13.0 (code 23), 25 Dec 2026: the raft and the chase over the roofs
All on Linux, headless or software rendering. **On the owner's Samsung S24 Ultra (owner's report):** the raft and the rooftop chase are both fun. No other phone tried yet.
- New `raft_test`: good 10, idle 3, fall 6. New `chase_test`: good 7, slow 2, fall 8. None failed. The good and idle raft parts and the good and fall chase parts were also run on the slim package with the downloaded parts.
- Hills watch 9, road 13, run 10, duel 7, camp 14. Udaipur lake 12, boats 10, ghat 5, roofs 11, court 6, duel 14. Kumbhalgarh climb 16, gate 7, duel 16. Chavand ride 9, camp 4, duel 6. Haldighati's ring open 7, fall 6, jhala 9.
- map 32, meta 20, music 34, settings 26, combat 28, prizes 33, bow 12, standard 11, allies 30, spear 13, cry 20, robes 24, physics3d 13, suns 19, stand 19, duel again 27, dewair 29, pursuit 15, stakes, smoke: none failed.
- `prizes_test` failed at first: since 0.12.0 Dewair ends only after the ride, and the test waited for the old end. The game was right, the test was brought up to date. It had not been run for 0.12.0.
- Not run this time: Kumbhalgarh wall and guns, Chavand log, rope, torch, waves, joust and after, Haldighati's ring rounds and elephant. Nothing in those chapters changed.
- Whole chapters: hills, skilled 318 s without a defeat (218 s in 0.11.0), masher 434 s, 4 defeats, newcomer 518 s. Udaipur, skilled 303 s, 1 defeat (269 s in 0.11.0), masher 379 s, 3 defeats, newcomer 668 s. Every button at random: both reach the end.
- Best time a frame, software renderer, only for comparing: raft 152-162 ms (rest of the hills 133-151), chase 178-198 ms (rest of Udaipur 205-219).
- APK 73.9 MB. No artwork changed, so the five files in the `extras` release stay as they are; their SHA-256 values match.

## 0.12.0 (code 22), 25 Dec 2026: a small package, the later chapters by download
All on Linux, headless or software rendering. **On the owner's Samsung S24 Ultra (owner's report, 25 Dec):** the download finished in about 10 seconds, the game ran well, the music is calm enough, the ride at Dewair is fun. No other phone tried yet. The download passed against a local server and, later the same day, against the public GitHub release `extras` (all five parts intact, all chapters open).
- APK 73.9 MB (0.11.0: 226.8 MB). Artwork stored as lossy WebP (quality .92, normal maps .95), engine library compressed, 198 files moved to 5 parts (35.2 MB).
- `extras_test`, run on the exported slim pack: download, waiting chapter opens by itself, all five chapters open, next start needs no network. Missing file, damaged file, connection cut half way, no server: stops with the reason, keeps only checked parts, second try completes. This test found that the menu opened instead of the waiting chapter (fixed).
- On the slim pack without any download: ring_test open 7, rounds 8, fall 6, jhala 9; elephant_test come 11, shield 9, fall 6; stand_test 19/19; no missing file. `smoke` opens every chapter, so there it stops at the download screen.
- With all files: dewair 29, map 32/32, combat 28/28, physics3d 13/13 (its screenshots fail headless), music 34, settings 26/26, smoke bad=0, pursuit 15; hills watch 9, road 13, run 10, duel 7, camp 14; Kumbhalgarh climb 16, gate 7, duel 16; Udaipur lake 12, boats 10, duel 14; Chavand ride 9, camp 4, duel 6. The other parts of those suites were not run again.
- Dewair with the ride, whole chapter: skilled bot 266 s, no defeat; masher 371 s, 4 defeats; newcomer 562 s, 6 falls.

## 0.11.0 (25 Dec 2026)
Godot 4.5.2, Linux, no phone, no GPU, no speakers. Bots do not show how it feels, and nobody here has heard the music or the new sounds.
| Check | Result |
|---|---|
| New suites: `stand_test`, `spear_test`, `robes_test`, `duel_again_test`, `suns_test`, `cry_test`, `standard_test` | 19/19, 13/13, 24/24, 27/27, 19/19, 20/20, 11/11 |
| Haldighati: ring (open 7, rounds 8, fall 6, Jhala Man 9), elephant (come 11, shield 9, brow 15, after 14) | all passed; shield last run before the final fixes |
| `hills_test` (watch 9, road 13, run 10, duel 7, camp 14) | all passed; camp last run before the standard-bearers |
| `kumbhalgarh_test` (climb 16, wall 7, gate 7, guns 8, duel 16), `udaipur_test` (lake 12, boats 10, ghat 5, roofs 11, court 5, duel 14) | all passed |
| `chavand_test` (ride 9, log 4, rope 8, waves 5, camp 4, duel 6) | all passed; torch 7, joust 8, after 8 were last run earlier in 0.11.0 |
| `dewair_test` / `allies_test` / `map_test` / `music_test` / `combat_test` | 28, 30, 32, 34, 28, none failed |
| `prizes_test` / `settings_test` / `bow_test` / `meta_test` | 32, 26, 12, 20, none failed; last run earlier in 0.11.0 |
| `physics3d` / `smoke` | 13/13 (four pictures could not be saved: no screen), clean |
| `stakes_test`: never jumps, jumps, reins in, on foot | all four pass |
| `newcomer_test`: walks right and taps ATTACK, nothing else | reaches the end of all six chapters, 5-8 min, 4-7 lost duels |
| The same, pressing every button at random; and once more, able to fall anywhere | reaches the end of all six, both times |
| Whole chapters, practised bot, defeats | Haldighati 234 s, 0; hills 218 s, 0; Dewair 225 s, 0; Kumbhalgarh 272 s, 2; Udaipur 269 s, 1; Chavand 314 s, 0 |
| Whole chapters, clumsy bot, defeats | Haldighati 320 s, 4; Dewair 336 s, 5. Before the standard-bearers: hills 294 s, 3; Kumbhalgarh 390 s, 7; Udaipur 341 s, 4; Chavand 416 s, 5 |
| Endless ring | practised and clumsy bots: 4-7 rounds, 24-56 men, 99-227 s |
| Best time a frame, software renderer, only for comparing | Haldighati x 60 166 ms, x 150 138 ms; the crowd in the distance costs nothing that could be measured (163-169 without, 166-176 with) |

Found by testing and fixed:
- **Dewair could not be finished by anyone who let the alarm be raised**: an extra soldier waited out of sight and the fight at the gate never ended. In every build since 0.5.0.
- Haldighati: holding the stick forward cut Chetak's run-up short, so he refused the stakes for ever.
- Kumbhalgarh: the hint at the ladder was overwritten and did not come back. Udaipur: whoever did not find JUMP fell between the boats for ever.
- The page of captured arms ran off the screen once all six were won (0.10.0).
- A cut with nobody near rooted Pratap to the spot and cut a jump short.
- Hints could lie under the buttons or half off the screen while a chapter's title was leaving.

## 0.10.0 (24-25 Dec 2026)
| Check | Result |
|---|---|
| `chavand_test` / `hills_test` / `kumbhalgarh_test` / `udaipur_test` / `dewair_test` | 59, 39, 54, 57, 28, none failed |
| Elephant (come 11, shield 9, brow 15, after 12, fall 6) | none failed |
| `music_test` / `bow_test` / `combat_test` / `allies_test` / `meta_test` / `settings_test` / `map_test` / `prizes_test` | 34, 12, 28, 30, 20, 26, 32, 32, none failed |
| `physics3d` / `smoke` / `stakes_test` | 13/13, clean, passed |
| Whole chapters, practised bot, defeats | hills 200 s, 0; Kumbhalgarh 285 s, 2; Udaipur 268 s, 1; Chavand 343 s, 0; Haldighati 157 s, 0; Dewair 257 s, 1 |
| Whole chapters, clumsy bot, defeats | hills 301 s, 5; Kumbhalgarh 381 s, 6; Udaipur 344 s, 3; Haldighati 271 s, 4; Dewair 302 s, 4 |
| Best time a frame, software renderer | hills 182, 206, 155 ms (were 204, 238, 189); Haldighati 157; Dewair 153; Kumbhalgarh 156, 73; Udaipur 87, 73; Chavand 130, 121 |
| Package | version code 20, target 35, arm64-v8a, v2 signature verified |
| Browser, phone-sized window, 41 s | no script errors |

0.9.0 (Chavand, menu with moving pictures, campaign in order) was replaced by 0.10.0 the same night. Its numbers were not kept separately.

## 0.8.0: Udaipur (24-25 Dec 2026)
Godot 4.5.2, Linux, no phone, no GPU, no speakers. Bots do not show how it feels, and nobody here has heard the music.
| Check | Result |
|---|---|
| `udaipur_test` (new: lake 12, boats 10, ghat 5, roofs 11, court 5, duel 14) | 57/57 |
| `kumbhalgarh_test` / `hills_test` / `dewair_test` / `allies_test` | 54/54, 39/39, 28/28, 30/30 |
| `prizes_test` / `music_test` / `map_test` / `bow_test` / `combat_test` | 32/32, 34/34, 19/19, 12/12, 28/28 |
| `physics3d` / `settings_test` / `meta_test` / `smoke` | 13/13, 24/24, 20/20, clean |
| Udaipur, whole chapter | practised bot, 4 runs: finished each time, 0-2 defeats, 256-286 s; clumsy bot, 3 runs: finished each time, 3-4 defeats, 327-347 s. All defeats in the duel |
| Men on both sides, two whole runs | none off the ground, none running on the spot, none standing idle beside the hero over 6 s |
| Arrows, one whole run | 79 watched: none hung in the air |
| Best time a frame, software renderer, only for comparing chapters | Udaipur 196-232 ms, Dewair 254-259, Kumbhalgarh 85-153 |

Found by testing and fixed:
- Even the practised bot fell twelve seconds into the duel: he came to it with half his strength from the court. He gets his breath back on the way now.
- The street and the roofs took 238-259 ms a frame. Buildings are now drawn only near the screen, the far rows throw no shadow, and a wall reads only the pictures it needs. Every fort in the game gains by it.
- A man struck down at the edge of a boat lay on the air beside it. He goes overboard now.
- In the court there were as many of his men as of theirs. Three more of the garrison come out.

## 0.7.0: Kumbhalgarh (24 Dec 2026)
Godot 4.5.2, Linux, no phone, no GPU, no speakers. Bots do not show how it feels, and nobody here has heard the music.
| Check | Result |
|---|---|
| `kumbhalgarh_test` (new: climb 16, wall 7, gate 7, guns 8, duel 16) | 54/54 |
| `hills_test` / `dewair_test` / `allies_test` / `prizes_test` | 39/39, 28/28, 30/30, 30/30 |
| `music_test` / `map_test` / `bow_test` / `combat_test` | 32/32, 17/17, 12/12, 28/28 |
| `physics3d` / `settings_test` / `meta_test` / `smoke` | 13/13, 24/24, 20/20, clean |
| Kumbhalgarh, whole chapter | practised bot, 5 runs: finished each time, 1-2 defeats, 252-284 s; clumsy bot, 1 run: won the duel after 328 s with 6 defeats (one on the stairs with the logs, one on the road under the guns, four in the duel). The run was cut off before the end card |
| Haldighati, the hills and Dewair, whole chapters | practised bot 1, 0 and 0 defeats; clumsy bot 4 and 4 (Haldighati, Dewair) |
| Men on both sides, whole run | none off the ground, none running on the spot, none standing idle beside the hero over 6 s |
| Arrows, one whole run | 6 watched: none hung in the air |
| Time a frame, software renderer, only for comparing chapters | Kumbhalgarh: wall and duel 104-145 ms, foot of the wall 184-191, gate and road 170-232. The hills 164-178, Dewair 155-268 |
| Browser, phone-sized window, 38 s | ran without script errors; sound peaked at 0.74 of full scale; one stall of 1.2 s while playing (software renderer, two browsers at once) |

Found by testing and fixed:
- The clumsy bot was beaten six times on the ladder in one run. Each fall now slows the stones and softens them; in the last run it climbed at the first try.
- A mace that costs almost twice as much to block made the duel too hard; his health and blows were cut, and after two defeats he tires.
- The captured mace stood on its handle in the ground and in its picture. It rests on its head now.
- With four chapters and six arms, the chapter list and the list of arms no longer fitted the screen of a phone.
- Water spouts on the wall baked dark smudges, single slabs faced down and were black, and paving ended along a ruler.

## 0.6.0: the Aravalli hills (24 Dec 2026)
Godot 4.5.2, Linux, no phone, no GPU, no speakers. Bots do not show how it feels, and nobody here has heard the music.
| Check | Result |
|---|---|
| `hills_test` (new: watch 9, road 13, run 10, duel 7) | 39/39 |
| `bow_test` (new: how archers hold, draw and loose) | 12/12 |
| `prizes_test` / `allies_test` / `dewair_test` / `music_test` | 30/30, 30/30, 28/28, 30/30 |
| `map_test` / `physics3d` / `combat_test` / `settings_test` / `meta_test` / `smoke` | 16/16, 13/13, 28/28, 24/24, 20/20, clean |
| The hills, whole chapter, 2 runs each | practised bot 0 defeats, 175-192 s; clumsy bot 3-4 defeats, all in the duel, about 255 s |
| The high path only, a careful bot, 5 arrival times | seen by 0, 1, 1, 1 and 2 of 10 men; the bots that walk straight on are seen 3-4 times |
| Haldighati and Dewair, whole chapters | practised bot 0-1 defeats in each, clumsy bot 4 and 4 (clumsy not rerun after the bow change) |
| Arrows in the hills, two whole runs | 87 watched: none hung in the air |
| His men and the pursuers, one whole run | none off the ground, none over the cut gorge, none fighting nobody |
| Time a frame, software renderer, only for comparing chapters | the hills 204-229 ms, Haldighati 157-243, Dewair's gate 177-181 |
| Browser, phone-sized window, 38 s | ran without script errors; sound peaked at 0.35 of full scale |

Found by testing and fixed:
- Every archer's bow floated beside him and neither hand held it. Now it is in his fist, and he draws the string to his cheek with an arrow on it (`bow_hold.gd`).
- The forest cost up to 60% more a frame than Dewair, though it had fewer triangles: leaves drawn over leaves, and again for their shadows.
- The careful bot could not get past the last two groups unseen: there was no grass between the men. Now there is.
- Two arrows stuck in the bridge would have hung in the air when it fell. The volleys stop short of it now.
- After the bridge was cut, his men could stand on the air where it had been.

## 0.5.1: captured arms, commanders, new music (24 Dec 2026)
Godot 4.5.2, Linux, no phone, no GPU, no speakers. Bots do not show how it feels, and nobody here has heard the music.
| Check | Result |
|---|---|
| `prizes_test` / `allies_test` / `dewair_test` / `music_test` | 26/26, 30/30, 28/28, 28/28 |
| `map_test` / `physics3d` / `combat_test` / `settings_test` / `meta_test` / `smoke` | 14/14, 13/13, 28/28, 24/24, 20/20, clean |
| Haldighati, whole chapter | practised bot finished with 1 defeat; Pratap felled 14, his men 7 |
| Dewair, whole chapter | practised bot 0-1 defeats, clumsy bot 4; Pratap felled 34-36, his men 33-35 |
| Bahlol Khan's duel, 4 seeds each | patient 20 s, 0 defeats; practised 30-75 s, 0-2; clumsy 114-129 s, 4 (before he tired: 2 of 4 ran out of 150 s) |
| Arrows, both chapters | 125 watched: none hung in the air, all gone within about 5 s of landing |
| Cost, software renderer | Dewair court up to 336k triangles and 221 draw calls; Haldighati ghati up to 229k and 227 |
| Music | 80-112 s a piece, -21 to -23 LUFS, no clipping, no step where it loops, layers of equal length |
| The game's own mix, recorded from the engine, about 30 s of each | Before: loud seconds peaked at -1.2 dB. After (effects 3 dB lower, limiter on the output): -3.7 dB in the ride, -5.0 dB in the duel, no clipping |
| Browser, phone-sized window, 38 s of Haldighati and of the duel | Ran without script errors; sound peaked at 0.50 of full scale (1.31 before) |


## 0.5.0: Dewair (24 Dec 2026)
Godot 4.5.2, Linux, no phone and no GPU. Bots do not show how it feels to a person.
| Check | Result |
|---|---|
| `dewair_test` / `allies_test` / `map_test` / `physics3d` | 28/28, 20/20, 14/14, 13/13 |
| `combat_test` / `settings_test` / `meta_test` / `smoke` | 28/28, 24/24, 20/20, clean |
| Dewair, whole chapter | practised bot finished with 1 defeat (231 s), clumsy bot with 4 (326 s) |
| The Kiladar's duel only | patient bot 32 s, 0 defeats; practised 48-58 s, 0-1; clumsy 146 s, 5 |
| Haldighati, whole chapter | practised bot finished with 1 defeat, clumsy bot with 6 |
| Clumsy bot, Bahlol Khan duel only, 8 seeds, 150 s limit | before and after the shared changes: 2 of 8 ran out of time |


## Milestone 5: difficulty tuning (19 Dec 2026)
| Suite | Result |
|---|---|
| Practised-player bot, Normal, all 17 data-driven levels (seed 4) | all finished; 0-2 deaths up to Level 4, 2-3 on finales |
| First-time-player bot, Easy, all 17 | all finished, at most 1 death in a level |
| First-time-player bot, Normal, all 17 | all finished, at most 2 deaths in a level |
| Practised-player bot, Hard, 4 finales + Pratap 4 | all finished, 0-4 deaths |
| `playtest.tscn` / `playtest_m2` / `playtest_m3` / `asset_test` / `smoke` | 50/50, 21/21, 15/15, 35/35, clean |

Details, rules changed and the limits of bot-based tuning: `DIFFICULTY.md`.
Bot fixes along the way: it now notices wind-ups anywhere on screen (it used to look only between moves), keeps the
shield up for arrows in flight, can cancel a heavy charge to block, and no longer mistakes a tall step for a pit.

Engine: Godot 4.3-stable (Linux), gl_compatibility renderer, under Xvfb (Mesa llvmpipe), 1280x720.

## Milestone 4: four heroes, twenty levels (14 Nov 2026)
| Suite | Result |
|---|---|
| `tests/smoke.tscn`: all 17 data-driven levels build; all 20 levels load; menu, hero select, level select open | pass, no script errors |
| `tests/playtest_campaign.tscn`: bot plays all 17 data-driven levels start to finish | **all 17 completed**; every arena fought, all 9 bosses beaten, Lakshmibai's mounted finale ridden, stars saved, next level unlocked |
| `tests/playtest.tscn` (Mission 1) | 50/50 run alone |
| `tests/playtest_m2.tscn` / `playtest_m3.tscn` | 21/21, 15/15 |
| `tests/asset_test.tscn` | 35/35 run alone |

Bot run (game seconds / falls+defeats), last passing run of each level:
Pratap 4: 194 / 1, Pratap 5: 270 / 2 | Shivaji 1-5: 57 / 0, 109 / 0, 149 / 0, 199 / 0, 356 / 1 |
Lakshmibai 1-5: 83 / 0, 235 / 0, 210 / 0, 144 / 0, 354 / 0 | Lachit 1-5: 76 / 0, 135 / 0, 159 / 0, 173 / 0, 251 / 0.

### What these numbers do and do not show
- **The bot heals itself** whenever its health drops below 45, and it never dodges. A completed run proves the level can
  be traversed and its systems work. It says nothing reliable about difficulty for a person.
- Even with self-healing the bot was defeated 1-2 times in several tier-5 levels and, before the last tuning pass,
  7 times in Lakshmibai 5. Late levels are probably **too hard for most players as they stand** and need hand tuning.
- A human will take roughly 2-4x the bot's time: an estimated 3-12 minutes a level, not measured.
- `playtest.tscn` and `asset_test.tscn` each failed 1-2 timing checks (multi-touch jump, hurt animation) when four
  Godot processes ran at once on this 4-core machine, and passed when run alone. The multi-touch check was already
  recorded as intermittent in Milestone 3.

### Bugs found and fixed by the bot
- A step or wall placed directly after a pit left no landing ground (unreachable ledge): the builder now guarantees
  180 px of flat ground after every pit.
- Stepping-stone pillars were narrower than a sprint jump, so sprinting overshot them: widened to 200 px, gaps capped at 140.
- Soldiers that walked into a pit fell forever; they are now retired.
- A soldier whose target was freed on respawn raised a script error every frame.
- Torches at negative x requested a negative animation frame (engine error spam).

### Not verified
- Android build and on-device behaviour: still not built or run.
- Audio playback (no sound device here; files load).
- Level select, hero unlocks and the star panel were exercised by scripts and screenshots, not by hand.
- Historical text for the three new heroes: not source-checked (see HISTORICAL_REFERENCES.md).

---

# Earlier milestones

## Milestone 3: Mewar 2D Asset Pack v1 integration (14 Nov 2026)
| Suite | Result |
|---|---|
| `godot --headless --import` (pack + project) | no errors |
| `tools/build_tileset.gd` | TileSet saved: 36 tiles, 18 solid, 3 one-way, 4 hazard-tagged |
| `tests/asset_test.tscn` (new: Asset Test Room) | **35/35 passed** |
| `tests/playtest.tscn` (Mission 1) | 50/50 in 3 of 4 runs; **1 run failed "multi-touch moves and jumps"** (jump touch not registered; intermittent, not yet diagnosed) |
| `tests/playtest_m2.tscn` / `playtest_m3.tscn` | 21/21, 15/15 |
| Screenshots `tests/screens3.tscn` | reviewed: feet on tiles, plank landing, rider in saddle, backgrounds placed correctly after fix |

Asset test covers: 8 Pratap animations configured (4 frames each); idle/walk/run/jump/attack (frames 0-3 step with the hit timing)/
block/hurt/victory triggered by real input; standing on TileMapLayer floor; landing on all 3 one-way tiles at the drawn plank height
(-86/-144/-204 px); jumping up through a one-way tile; solid tile tower; ladder onto the tower; Chetak's 4 animations while ridden;
rider upper-body crop anchored to the saddle; dismount; imperial soldier sheet walk/attack/hurt in a real fight; ally standee;
slash and spark effects spawned; asset icons on touch buttons; painted background layers present.

Fixed during this milestone: attack/dodge animation overwritten in the same frame; ladder top re-grab loop; climbing stuck under one-way lips;
painted backgrounds misplaced under camera zoom.

## Milestone 2: Missions 2 and 3 (14 Nov 2026)
| Suite | Result |
|---|---|
| `tests/playtest.tscn`: Mission 1 regression after refactor to MissionBase | **50/50 passed** |
| `tests/playtest_m2.tscn`: Mission 2 Haldighati | **21/21 passed** (bot: 0 falls, ~95 s) |
| `tests/playtest_m3.tscn`: Mission 3 Chetak's ride | **15/15 passed** (bot: 0 falls) |
| `godot --headless --import` | no parse errors |
| Engine error output during all suites | none (after fix below) |
| Screenshots `tests/screens2.tscn` (12 views) | reviewed manually |

### Mission 2 checks (all pass)
4 enemy archetypes present; allies present; shield blocks a frontal arrow; bot fights through the pass and battlefield;
archers fire; **allies damage enemies on their own**; chokepoint locks, all 3 waves cleared, exit opens; rear guard
with carts, ditches and arrow volleys crossed; mount Chetak; dismount locked during escape; escape ride reaches the hills;
mission completes as survival; Mission 3 unlocks; outro states the imperial army held the field.

### Mission 3 checks (all pass)
Starts mounted, mounted touch layout; **jumping into a low branch makes Chetak balk**; **a falling stone striking Chetak
makes him balk**; full course ridden (gaps, rope bridge, slopes, stream, passage, descent, crumbling ground, final leap);
stream slows Chetak; final sequence: rider dismounts, Chetak rests (calm pose), control returns, "Stay a while" prompt,
farewell, memorial shown, mission completes; outro labelled as traditional account.

### Bugs found and fixed by testing
- **Unfair horse obstacle spacing**: landing from one obstacle put Chetak straight into the next gap (Mission 2 escape),
  rocks sat under a low branch, and the final stream was wider than a full-gallop leap plus the horse's length (Mission 3).
  Fixed with a spacing rule of at least ~600 px at gallop.
- Soldiers spawned inside a physics callback caused engine errors; the chokepoint now starts deferred.
- Chetak's rest pose read as collapsed; it now shows legs folded and head up.

## Milestone 1 (Mission 1) - still covered by the regression suite above
Movement, jump/buffer, combo/heavy/block/parry/dodge, AI, ladder, crumbling slab, respawn, mount, gallop,
full horse course, dismount, multi-touch (move + jump together), mission complete, save/load.

## Not verified
- **Android APK: not built.** Google's Android SDK download is blocked here. export_presets.cfg is included.
- On a real phone: feel, performance, notches, pause on app switch. Audio playback (no sound device; files load).
- Difficulty with human players: bots heal themselves in fights and read obstacle positions from the level data.
- Mission 3 runs ~25 s for a perfect bot; a human will take longer, but it is probably still short.

## Known issues
- All art and audio are placeholders (see ASSET_MANIFEST.md). Mounted enemy soldiers are not implemented (scope).
- Godot prints harmless "resources still in use at exit" warnings.

## Milestone 6 - daily loop, Endless, 3D Arena, game feel (Godot 4.5.1)
| Suite | Result |
|---|---|
| smoke | OK, 0 bad |
| combat_test | 28/28 |
| meta_test (streak, quests, achievements, mastery, Endless, Raid) | 20/20 |
| screens3d (3D fort + 3D Arena) | 11/11 |
| playtest_campaign, chapter-2 levels + Gauntlet, "good" bot, Normal | 9/9 completed |

Deaths with the "good" bot (reacts like a practised player, not perfectly), Normal:
Kumbhalgarh 0, Bhamashah 1, Agra 3, Sinhagad 6 -> **1** after easing its last arena wave, Kalpi 1, Gwalior 1,
Fireboats 3, Hills 2. **Gauntlet 21 -> 4-6** (two seeds) after replacing the brute + musket wave and the boss's brute add
(the "perfect" bot: 0). Turning the new lights/bloom off made no difference, so effects were not the cause.

Not verified: phones (frame rate with lights on mid-range Android), purchases and Play Games on a device, human players.
