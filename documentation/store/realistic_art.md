# Realistic store art (Kling AI), 25 Dec 2026
Made on the owner's paid Kling plan (Standard), downloaded in Kling's own version without marks. Check the plan's page for its commercial
terms before publishing: that site could not be opened from here. **None of it shows gameplay**; the store screenshots stay real pictures
of the game, and a store video must be mostly real play.

| Piece | Model | Settings | Credits |
|---|---|---|---|
| Look of the hero (reference) | kling-image-v4_0, text to image | 16:9, 2k | 2 |
| Wide picture | kling-image-v4_0, image to image, two rounds | 16:9, 2k | 4 |
| Poster | the same, two rounds | 2:3, 2k | 4 |
| Icon | the same, one round | 1:1, 2k | 2 |
| Last frame of the video | the same | 16:9, 2k | 2 |
| Video, one shot, with sound | kling-video-v4_5_preview, from the reference to the last frame | 16:9, 20 s: 480p draft, then 1080p | 80 + 300 |

Titles: `tools/ui/title_on_art.py` (`banner` or `poster`). Icons for phone and store: `tools/ui/make_icons_from_art.py`.

**The hero, in every prompt.** No portrait from his lifetime is known; this follows the later Mewar tradition (mail, long spear, great moustache).
The turban's shape and the sun on the breastplate are our choice for a clear emblem, not a record of what he wore.
Tall, lean, long face, strong aquiline nose, large eyes, sharp upswept pointed moustache, clean chin, red tilak, gold earrings, pearls; wound saffron
and gold turban with jewelled sarpech and short dark plume; chain-mail, steel breastplate with the golden sun face, steel arm guards; saffron sash with two
swords; long indigo battle coat; great steel-tipped spear. Chetak: blue-grey Marwari stallion, dark mane, red and gold trappings. Saffron-red sun
banner. No text, no logo, no blood.

**Video:** one unbroken shot. Gallop towards the camera, spear swung forward, through a line of foot soldiers, the elephant with the red howdah out
of the dust, Chetak rears before it, the elephant turns away, the camera comes round to his face.
An invented scene in the spirit of Haldighati: label it GAMEPLAY - FICTIONAL wherever the game itself shows it.

## Store trailer (46 s, 1920x1080, 60 frames)
`tools/ui/make_trailer.py` cuts it: 67 % play from all six chapters, 33 % cinematic, each labelled on the picture, cuts on the beat of the
game's duel music. Play is filmed through the player's own camera by the test bots, buttons hidden, the hero's health kept full.
The effects are from a second run of the same play with the music off; in a few takes that run differs slightly.

## Real-looking land for the game itself (trial: Haldighati, 0.16.0)
Ten pictures, kling-image-v4_0, text to image, 2 credits each (20 in all). `tools/environment_pipeline/make_photo.py RAW OUT` cuts them out of their
blue ground and packs them into `assets/env/photo/`; the breastplate goes to `tools/character_pipeline/src/cuirass.png`.
Asked for each time: "ultra realistic photograph", Aravalli hills of Rajasthan, low golden evening sun from the upper left, no people or buildings.

| Picture | Prompt in short |
|---|---|
| ground, rock | seamless surfaces seen straight on in flat light: dry ochre earth with small stones; bedded, cracked yellow sandstone |
| trees, plants, rocks | cut-out sheets on pure blue #0000FF, seen from the side: dhok, acacia, bushes; thor (Euphorbia caducifolia), grasses, thorn; crags, boulders |
| hills, hills2 | a continuous range, 21:9, 4k, pure blue above the skyline: cliffs and scree; rounded, broken hills |
| sky | evening sky, 21:9, 4k, no land, no sun disc |
| cuirass | sixteenth century Rajput steel breastplate, embossed golden sun with a face, gold border, straight on, even light |
| hide | short coat of a dappled blue-grey horse, straight on, flat light |

The sun on the breastplate and the blue-grey dapples follow the later Mewar tradition and are our choice, not a record.

## Real-looking land in the other chapters (0.17.0)
Sixteen pictures, the same model and price (32 credits in all). `tools/environment_pipeline/make_photo2.py RAW OUT` packs them into `assets/env/photo2/`.

| Picture | Prompt in short |
|---|---|
| trees, plants, rocks | cut-out sheets on pure blue, seen from the side: monsoon trees with mango, bamboo and creepers; ferns, reeds, bushes; mossy rocks |
| hillsg, wood | forested Aravalli range under pure blue; the edge of a dense monsoon forest |
| falls | wall of wet dark rock with one waterfall (the water moves in the game) |
| earth, turf, wall, paving, plaster | seamless surfaces in flat light: damp forest path; wild grass; dressed sandstone in level courses; worn slabs; old polished lime plaster |
| sky_rain, sky_dawn, sky_night | monsoon cloud; early morning; moonlit night |
| city, kumbh | a white lake-side town as Udaipur might have looked; a forested ridge with a long wall and round bastions |

The town and the fort ridge are pictures of a kind of place, not records of Udaipur or Kumbhalgarh in the 1580s. The flags are not made with Kling;
they are drawn by `tools/environment_pipeline/make_flags.py`.


## Chapter pictures and the film of the fort taken (0.19.0)
Sixteen pictures (fifteen used; the first "home" made him look seventy, he died at 56), `kling-image-v4_0`, 2k, 21:9, 2 credits each. Every one had an earlier
picture of ours as its reference, so that the face, the turban and the sun armour stay the same: haldighati, elephant, ring, gift, hills, dewair, ride, climb,
kumbhalgarh, duel, udaipur, chavand, joust, home, faujdar. `tools/ui/make_art.py` makes the files for the game.

Film: `kling-video-v4_5_preview`, 10 s, 21:9, first picture "climb", last picture "kumbhalgarh", draft in 480p (40 credits), then 1080p (150 credits). It plays
once, before the page of Udaipur, and a tap ends it. In the game: Ogg Theora, 1248 x 528.

What is shown is invented: no record tells how Kumbhalgarh was entered or who planted what on its wall. The credits say that pictures and film are art made with Kling AI.
