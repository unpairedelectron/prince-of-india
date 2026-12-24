# Campaign: Winning Back Mewar

Status: **map built in 0.4.7, allies in 0.4.8, Dewair in 0.5.0; the other chapters are not built yet** (24 December 2026). The owner's idea: beat a commander, take over his army,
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
| 2 | Aravalli hills | Supply columns, by ambush | Bhil archers | Bhil support: record. The raids shown: fiction |
| 3 | Dewair, 1582 (built) | The Mughal post and its commander | The garrison that surrenders | Battle: record. Numbers: disputed, so none are shown |
| 4 | Kumbhalgarh | Climb and storm the hill fort | Fort guns | Won back after Dewair: secondary sources only |
| 5 | Gogunda and Udaipur | Two gates, last commander | Mewar's own banner | Same |
| 6 | Chavand | Epilogue, no fight | The new capital | Record |

Chittor stays green on the map to the end. Pratap never won it back, and that is a strong last picture.

## Order of work
1. Done in 0.4.7: map screen, with only finished places open (no buttons that lead nowhere).
2. Done in 0.4.8: allies in the Haldighati chapter (below).
3. Done in 0.5.0: Dewair as the second full chapter, with its own fort, light and commander (below).
4. Then the hills, Kumbhalgarh, Gogunda and Udaipur, one at a time.

## How the allies work (0.4.8)
- `scripts/side/warrior.gd` is a man, `clash.gd` a fight between two of them, `war_band.gd` the group. Use the same three in Dewair.
- Every fight is a pair with real opponents: the shield is up when the blade lands. Nobody swings at the air.
- They have no physics bodies and are not targets, so they cannot block Pratap or Chetak or take his blows.
- When three or more men come at Pratap at once, a comrade draws one off the lane. Never the nearest, never a commander or a brute.
- Bhil archers shoot only at men still coming, never at the one Pratap is fighting. Their arrows pass him by.
- The duel is his alone: both sides stand and watch.
- After Bahlol Khan falls, four of his men lay down their swords and join (GAMEPLAY - FICTIONAL).
- Cost, software renderer: usually 115-245k triangles and 150-250 draw calls (was 75-150k and 100-180). Not measured on a phone yet.

## How Dewair works (0.5.0)
On the road: Haldighati, then Dewair; the hills chapter is not built, so the map sends the player on to the next place that is.
`scripts/side/dewair.gd` runs it, `fort_kit.gd` builds the fort from parts, `ram.gd` is the ram and its crew.
1. **The hills, before dawn.** Pickets in the mist. One runs to light the beacon. Caught, the fort sleeps on. If he lights it, arrows fall on the road and the first men out of the gate are one more.
2. **The ram.** It rolls only while Pratap is near and nobody is fighting beside it.
3. **The gate.** Three waves while the ram beats on the doors. Archers on the wall loose together: RAISE SHIELD, and a raised shield stops arrows from above whichever way he faces. A fall repeats the wave, not the whole gate.
4. **The courtyard,** in full sun.
5. **The Kiladar.** He holds some cuts back to make you flinch. At half strength he stands off behind his shield and calls archers to the gallery; the Bhils clear them, and he comes on again. From the second fall on he hits a little softer and slower.
6. The garrison lays down its swords and is spared (GAMEPLAY - FICTIONAL). The flags change.

Cost, software renderer: 130-285 draw calls and 130-310k triangles, the most at the gate (Haldighati: usually 150-250 and 115-245k). **Not measured on a phone.** If the gate is slow on the S24, take men off the band or the wall first.
Test entry points: `Dewair.start_at` = `gate`, `yard` or `duel`; the debug menu has a button for the gate. Suite: `tests/dewair_test.tscn`.

## Idea from the owner: arms taken from commanders (24 December 2026, NOT built)
Beat a commander and take up something he fought with; wear it and fight differently. Perhaps also for sale.
Proposal, waiting for the owner's yes:
- One piece per commander, on the ground after the duel, picked up by Pratap: Bahlol Khan's sword (harder blows), the Kiladar's shield (blocks cost less).
- Chosen on the campaign map, beside "March out", and seen in Pratap's hand. Small gains (about 10-15%), so the duel's timing stays right; the bots re-run with each piece.
- Every chapter can be won with what he starts with. Anything for sale must not beat what is earned.
- What exists: `data/armoury.gd`, `armoury_panel.gd` and `store.gd` from the old 2D game (coins, six weapons, Google Play purchases). The 2.5D game uses none of it, and real purchases need a Play Console account and a Play release.
- Label: GAMEPLAY - FICTIONAL.

## The map
The land is painted from real elevation data by `tools/map/paint_mewar.py`; places sit at their real
coordinates (the hills stop is only a general area). The coloured ground around a place shows who holds it in the
game. It is not a record of historical borders.

## Rules
- Story cards keep the labels HISTORICAL RECORD, TRADITIONAL ACCOUNT, GAMEPLAY - FICTIONAL.
- The hero never kills men who have surrendered.
- Pratap's son Amar Singh killing the commander at Dewair, and 36,000 men surrendering, are popular claims
  found on general websites. Find an academic source before either is shown as fact.
- Allies cost frame rate: measure on the S24 before raising their number.

## Sources so far (all secondary)
- https://en.wikipedia.org/wiki/Maharana_Pratap
- https://wikiwand.com/simple/Battle_of_Dewair
- https://www.rajras.in/1582-battle-of-dewair/
- See `HISTORICAL_REFERENCES.md` for Dewair in detail
