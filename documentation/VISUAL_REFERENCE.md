# Visual quality reference (approved by the owner, 24 December 2026)

No asset is made, bought or replaced until the device test in `DEVICE_TEST.md` has passed.

![Top: target. Bottom: the game today.](reference/target_vs_current.jpg)

Top: the owner's concept images 3 (left) and 4 (right). Bottom: 0.4.1 today, on
a PC. The bottom row is well below the top row.

**Approved bar:** image 4 for costume, horse and light; image 3 for the haze,
the fort and Pratap's portrait (dark moustache). Not to be copied: the blond
portraits in images 1, 2 and 4, and the fantasy leather armour. For motion and
readability: Grimvalor first, then Prince of Persia: The Lost Crown. The concepts
are paintings; the game must match their shapes, colour and light, not each stroke.

## Palette (sampled from the concepts)
| Use | Colour |
|---|---|
| Sky by the sun | `#eec38e` |
| Hazy hills | `#eeb58b` |
| Fort stone in light | `#bc7659` |
| Foreground rock | `#4a2c1e` |
| Indigo coat, shaded side | `#1f0f23` |
| Red horse cloth, shaded side | `#520905` |
| White horse in evening shade | `#a9847c` |

The difference that matters: the target runs from near-black foreground to pale
haze. Today the ground (`#cc9364`) and sky (`#f5cd91`) are close in tone, so
nothing stands out.

## Maharana Pratap
The "Today" notes marked 0.4.6 are the developer's own view; the owner has not approved them yet.
![Top: 0.4.5. Bottom: 0.4.6.](reference/models_045_vs_046.jpg)

| | Accept when | Today |
|---|---|---|
| Silhouette | Known in solid black at duel size: turban, moustache, cloak, sword | 0.4.6: turban, moustache and flowing cloak read at duel size |
| Face | Adult Rajput man, sharp dark moustache, stern; holds up in a close-up | 0.4.6: clear features and a sharp moustache; still a smooth game face, not the painted portrait |
| Costume | Indigo coat, deep red sash or cloak, saffron-gold turban; gold only on edges | 0.4.6: indigo, red scarf and sash, gold only on edges; one plain weave, little embroidery |
| Cloth | Cloak and skirt follow the body, no holes | 0.4.6: coat recut from the whole body, no holes seen; separate riding skirt |
| Sword | Curved talwar, a clean thin arc | **Fails**: the trail is large yellow triangles |

## Chetak
| | Accept when | Today |
|---|---|---|
| Anatomy | Reads as a powerful war horse: arched neck, deep chest, strong quarters | 0.4.6: deep barrel, arched neck, stronger legs; still a simple base model |
| Coat | Near-white, soft grey muzzle and lower legs, visible muscle | 0.4.6: near-white, grey lower legs and muzzle; muscle is soft |
| Mane and tail | Layered hair that flows | 0.4.6: layered strand locks; the mane still looks a little like shingles up close |
| Tack | One red cloth, gold border, tassels, sits on the back | 0.4.6: one red cloth, gold border, fringe and tassels |
| Gallop | Clear airborne moment, weight on landing, rider moves with it | Not judged from stills |

## Haldighati
| | Accept when | Today |
|---|---|---|
| Depth | Five layers: dark foreground, path, middle, hazy hills, fort | Foreground and haze missing |
| Light | Low sun behind the hero, bright rim, cool shadows | Flat and even; everything the same tan |
| Place | Narrow rocky pass with yellowish soil, Aravalli scrub | 0.10.0: steep hills on both sides, yellow ground, dhok trees and thor (cactus-like spurge); judged from stills only |
| Fort | Weathered hill fort on a crag, softened by haze | Sharp, clean, sits on the plain |
| Focus | Fighters are the strongest contrast on screen | They blend into the ground |

## History check
- Image 4's hill fort is mood, not a record: no fort is claimed to have stood
  over the battlefield.
- Pratap's exact dress that day is not documented here. The costume is an
  interpretation until a source is added to `HISTORICAL_REFERENCES.md`.

## The gate
An asset enters the game only if all of these are true:
1. In a still at phone size beside the image above, it does not look like the
   weakest thing on screen.
2. The owner approves that still. The developer does not approve their own work.
3. It holds the frame rate on the S24 Ultra (measured, 60 fps).
4. Its licence is recorded in `ASSET_MANIFEST.md`.

**My assessment:** more scripted tailoring of free models will not reach this
bar for Pratap and Chetak. Those two need a professional character artist or
high-quality licensed models. The light, haze, palette, trees and sword trail
can be fixed in the project.
