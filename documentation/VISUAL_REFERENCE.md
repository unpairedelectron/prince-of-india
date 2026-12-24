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
| | Accept when | Today |
|---|---|---|
| Silhouette | Known in solid black at duel size: turban, moustache, cloak, sword | Turban and coat read; the cloak is a stiff board |
| Face | Adult Rajput man, sharp dark moustache, stern; holds up in a close-up | **Fails**: a pale smudge, no features |
| Costume | Indigo coat, deep red sash or cloak, saffron-gold turban; gold only on edges | Colours right; flat cloth, blurry yellow hem |
| Cloth | Cloak and skirt follow the body, no holes | **Fails**: white leg shows through the coat |
| Sword | Curved talwar, a clean thin arc | **Fails**: the trail is large yellow triangles |

## Chetak
| | Accept when | Today |
|---|---|---|
| Anatomy | Reads as a powerful war horse: arched neck, deep chest, strong quarters | **Fails**: thin body, long head, mule-like |
| Coat | Near-white, soft grey muzzle and lower legs, visible muscle | Grey plastic, no muscle |
| Mane and tail | Layered hair that flows | **Fails**: hard strips; the tail is a stiff rod |
| Tack | One red cloth, gold border, tassels, sits on the back | Pattern good; breaks up at the rump |
| Gallop | Clear airborne moment, weight on landing, rider moves with it | Not judged from stills |

## Haldighati
| | Accept when | Today |
|---|---|---|
| Depth | Five layers: dark foreground, path, middle, hazy hills, fort | Foreground and haze missing |
| Light | Low sun behind the hero, bright rim, cool shadows | Flat and even; everything the same tan |
| Place | Narrow rocky pass with yellowish soil, Aravalli scrub | **Fails**: an open plain with umbrella-shaped African-looking trees |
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
