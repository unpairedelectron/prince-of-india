# Asset manifest

## Licensed asset pack (integrated 14 Nov 2026)
**Prince of India - Mewar 2D Asset Pack v1**: `res://assets/mewar_pack_v1/`. Original artwork created for this project;
licence `_source/LICENSE.txt` (use in the game and compiled builds; do not resell or redistribute the pack). Status: **starter /
prototype art** (per the pack README), not final. Details, mapping and known problems: `ASSET_INTEGRATION.md`.
In use: Pratap (8 anims), Chetak (4), imperial soldier (4), ally standees, fort tileset (TileSet resource), 3 backgrounds +
3 silhouettes, props, combat effects, UI icons.

## Procedural placeholders still in use

The table directly below describes the ORIGINAL 2D game: placeholder art and audio, drawn in code or synthesised by script. Since 0.4.5 most sound effects are edited recordings from third parties; see `AUDIO_CREDITS.md` (**one source requires credit**). Music is still synthesised.

| Asset | Where | Status | Licence | Final replacement |
|---|---|---|---|---|
| Maharana Pratap figure + all 25 poses | scripts/systems/human_rig.gd | Placeholder (procedural vector) | Original | Hand-animated sprite sheets in the same 21+ states, Mewar painting-inspired |
| Practice opponents | human_rig.gd palette in soldier.gd | Placeholder | Original | Sprite sheets per enemy archetype |
| Imperial soldiers (sword, spear, archer, armoured) + Mewar allies + Bhil archer ally | soldier.gd palettes + human_rig.gd (spear/bow) | Placeholder | Original | Sprite sheets per archetype; respectful, period-appropriate dress researched with a costume reference |
| Arrows, arrow volleys | arrow.gd, falling_stones.gd | Placeholder | Original | Painted projectile + VFX |
| Chetak + 10 states (incl. calm "rest" pose) | scripts/companions/horse_rig.gd | Placeholder | Original | Hand-animated horse sheets (idle, walk, trot, gallop, jump, land, rear, turn, mount) |
| Terrain (sandstone, earth, planks) | scripts/environments/terrain_block.gd | Placeholder | Original | Painted tilesets |
| Haldighati backdrops (yellow rock outcrops, distant generic troop columns), Aravalli forest | backdrop.gd | Placeholder | Original | Painted parallax layers |
| Water stream, low branches, sloped terrain, rope bridge | water_zone.gd, low_branch.gd, terrain_poly.gd, crumbling_platform.gd | Placeholder | Original | Painted tiles/props |
| Memorial (generic chhatri platform, not a reconstruction) | gogunda_decor.gd `_memorial` | Placeholder | Original | Painted prop; keep generic or consult ASI imagery licence |
| Parallax (Aravalli ridges, hill-fort wall, Gogunda town, foreground) | backdrop.gd | Placeholder | Original | Painted parallax layers |
| Set dressing (arcades, torches, stable, racks, signs) | gogunda_decor.gd | Placeholder | Original | Painted props |
| Objects (lamp checkpoints, ladders, gates, hurdles, leaves) | scripts/objects/*.gd | Placeholder | Original | Painted props |
| UI theme, touch icons | ui_kit.gd, touch_button.gd | Placeholder | Original | Designed UI kit |
| App icon, themed icon, wide store picture | assets/ui/store/ | Final (0.15.1) | Made with Kling AI on the owner's paid plan; themed icon original | See documentation/store/realistic_art.md |
| Haldighati: ground, rock, hills, sky, plants, crags; Chetak's coat; Pratap's breastplate | assets/env/photo/, tools/character_pipeline/src/cuirass.png | Trial (0.16.0) | Made with Kling AI on the owner's paid plan, cut and packed by tools/environment_pipeline/make_photo.py | See documentation/store/realistic_art.md |
| Chapters 2 to 6: forest, ridges, walls, plaster, paving, city of Udaipur, falls, skies | assets/env/photo2/ | In the game (0.17.0) | Made with Kling AI on the owner's paid plan, cut and packed by tools/environment_pipeline/make_photo2.py | See documentation/store/realistic_art.md |
| Standards of Mewar and of the Mughal army | assets/env/photo/flags.webp, flag_thread.webp | In the game (0.17.0) | Original, drawn by tools/environment_pipeline/make_flags.py | See HISTORICAL_REFERENCES.md, "The two standards" |
| Surfaces of the men (cotton, steel, hide, skin), dust, specks | assets/3d/surface/ | In the game (0.18.0) | Original, computed by tools/character_pipeline/make_surfaces.py | - |
| Menu, chapter and story pictures; the film after Kumbhalgarh | `assets/ui/art/*.webp`, `assets/film/kumbhalgarh.ogv` | 0.19.0. Made with Kling AI from our own directions, see store/realistic_art.md. Art, not scenes of the game | tools/ui/make_art.py |
| Last page: the next legend | `assets/ui/art/next.webp` | 1.0.0. Original: silhouettes of the game's own models over a painted dusk | tools/teaser/ |
| Remaining synthesised effects: cannon, collect, dummy, gate, musket, splash, stone, supply, tired, yield | assets/audio/sfx/*.wav | Placeholder (synthesised) | Original | Recorded/licensed foley |
| All other effects, river and wind | assets/audio/sfx/*.ogg, assets/audio/music/{river,pass_air}.ogg | Edited recordings | See AUDIO_CREDITS.md | Listening pass by a person |
| Typefaces Rozha One, Mukta 600 | assets/ui/fonts/ | Final | SIL OFL 1.1 (licence files alongside) | - |
| Music | assets/audio/music/*.ogg | Replaced in 0.5.1 | See AUDIO_CREDITS.md | A recording session with real players |

Generator script for audio/icon: tools/make_assets.py

## Added with the four-hero structure (all placeholder, all original)
| What | Where | How it is made |
|---|---|---|
| Shivaji Maharaj, Rani Lakshmibai, Lachit Borphukan (player figures) | `HumanRig` + `Campaigns.HEROES[..].look` | Code-drawn puppet: palette, headgear (jiretop / battle turban with plait / Ahom head-cloth), beard, twin swords. **Needs real character art; does not match the Mewar pack style.** |
| Faction soldiers (Bijapur, Mughal, Orchha, Company, Ahom / Maratha / Jhansi allies) | `Soldier` + `Campaigns.FACTIONS` | Same puppet recoloured, with helmet / shako / turban; musketeer weapon; gold-armoured boss with plume. No faith symbols. |
| Terrain styles basalt, grass, deck | `TerrainBlock` | Code-drawn |
| Backdrops ghats, river, fortline, fleet; rain; river water | `Backdrop`, `MissionCampaign` | Code-drawn |
| Spear trap, raft / boat / lift | `SpikeTrap`, `MovingPlatform` | Code-drawn |
| Ambience: rain (its music was replaced in 0.5.1) | `assets/audio/music/` | `tools/make_audio_campaigns.py` (synthesised) |
| SFX: spike, musket, cannon | `assets/audio/sfx/` | same script |

Priority order for commissioned art: (1) the three new heroes, to the same standard as a re-drawn Pratap; (2) one enemy
sheet per faction with side-on attack frames; (3) a tileset and two backgrounds each for the Sahyadri, Jhansi and Assam.

## Models rebuilt in 0.4.6
| Asset | Files | Source and licence |
|---|---|---|
| Pratap, Bahlol Khan, sipahi, paidal, Mewar swordsman (`mewar`), Bhil archer (`bhil`) | `assets/3d/cast/*.glb` | MakeHuman body, CC0; costume cut by our own `tailor.py`; KinemIQ sword clips, CC0 |
| Chetak | `assets/3d/chetak/chetak.glb` | Quaternius horse, CC0; reshaped and dressed by our own `build_chetak.py` |
| Hair strands, saddle cloth | `*_hair.png`, `chetak_caparison.jpg` | Original, drawn by `hair_tex.py` and `caparison.py` |

A MakeHuman beard pack was tried and left out: its page says CC0 but some files inside say AGPL3.

## Dewair (0.5.0)
| Asset | Files | Source and licence |
|---|---|---|
| Fort parts: gatehouse, doors, wall, bastion, gallery, hall, chhatri, ram, gun, beacon, brazier, stores | `assets/env/fort/*.glb` | Original, modelled by our own `tools/environment_pipeline/build_fort.py`. A generic Rajput and Mughal hill post, not a reconstruction of Dewair |
| Green hills after the rains, dawn sky, wall relief, paving | `assets/env/hills_*.webp`, `sky_dawn.jpg`, `wall_n.jpg`, `paving.jpg` | Original, rendered by `render_dewair.py` and `make_dewair.py` |
| The Kiladar | `assets/3d/cast/kiladar.glb` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0 |

## Captured arms, commanders and music (0.5.1)
| Asset | Files | Source and licence |
|---|---|---|
| Khan's tegha, the Kiladar's gilt shield | in the cast models; pictures `assets/ui/arms/*.webp` | Original, modelled by our own `tailor.py` |
| Hakim Khan Sur, Amar Singh | `assets/3d/cast/hakim.glb`, `amar.glb` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. No portrait was copied; faces are not likenesses |
| Five pieces of music | `assets/audio/music/*.ogg` | Original compositions; instruments MuseScore General, MIT (`AUDIO_CREDITS.md`) |

## The Aravalli hills (0.6.0)
| Asset | Files | Source and licence |
|---|---|---|
| Teak, bamboo, ferns, shrubs, creepers, cliffs, the falls, deadwood | `assets/env/props/{teak,bamboo,fern,shrub,creeper,cliff,deadwood}*.glb`, `fallscliff.glb`, `leaves.png` | Original, modelled and drawn by our own `tools/environment_pipeline/build_hills.py` |
| Platforms, bridge posts and planks, logs, grain sacks, falling water | `assets/env/hills/*.glb` | Same |
| Monsoon forest, rain sky | `assets/env/nal_*.webp`, `sky_rain.jpg` | Original, rendered by `render_hills.py` and `make_hills.py` |
| Rana Punja, the Qafila-Salar, his shamshir | `assets/3d/cast/punja.glb`, `salar.glb`; the sword is in `pratap.glb` too | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. Faces are not likenesses |
| Pack pony | `assets/3d/pony/pony.glb` | Quaternius horse, CC0, as Chetak; reshaped and loaded by our own `build_chetak.py` |
| Watcher's eye | `assets/ui/eye.png` | Original |
| Music `varsha` and its battle layer | `assets/audio/music/varsha*.ogg` | Original (`AUDIO_CREDITS.md`) |

## Campaign map (0.4.7)
| Asset | File | Source and licence |
|---|---|---|
| Map of Mewar | `assets/map/mewar.jpg` | Painted by our own `tools/map/paint_mewar.py` from Mapzen Terrain Tiles (AWS Open Data). Credit required and given in the game: Mapzen; SRTM courtesy of the U.S. Geological Survey. Terms: https://github.com/tilezen/joerd/blob/master/docs/attribution.md |

## Kumbhalgarh (0.7.0)
| Asset | Files | Source and licence |
|---|---|---|
| The great wall, walk, stairs, gate, beam, ladder, temple, lamp, palace front, railing | `assets/env/kumbhal/*.glb` | Original, modelled by our own `tools/environment_pipeline/build_kumbhal.py`. Not a reconstruction of the fort |
| Hills and far walls, night and morning sky, sea of cloud | `assets/env/kumbh_*.webp`, `sky_night.jpg`, `clouds.webp` | Original, rendered by `render_kumbhal.py` and `make_kumbhal.py` |
| Bhamashah, Abdullah Khan, the flanged mace | `assets/3d/cast/{bhama,abdulla}.glb`, `assets/ui/arms/khan_gurz.webp` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. Not likenesses |
| Hands and feet on the ladder | `scripts/3d/climb_hold.gd` | Original: placed by calculation, no recorded clip |
| Night music `raat` | `assets/audio/music/raat*.ogg` | Original; see `AUDIO_CREDITS.md` |

## Udaipur (0.8.0)
| Asset | Files | Source and licence |
|---|---|---|
| Boats, ghat, landing, gate, houses and roofs, court, terrace pavilions, railings, pots, awning frame | `assets/env/udai/*.glb` | Original, modelled by our own `tools/environment_pipeline/build_udai.py`. Not a reconstruction of the city |
| The city across the water, hills, day and evening sky | `assets/env/udai_*.webp`, `sky_lake.jpg`, `sky_eve.jpg` | Original, rendered by `render_udai.py` and `make_udai.py` |
| Water, lamps on the water, cloth of the awning, pigeons | `shaders/{lake,lamps,awning,bird}.gdshader`, `scripts/side/pigeons.gd` | Original |
| The Faujdar, his steel shield and second sword | `assets/3d/cast/faujdar.glb`, `assets/ui/arms/faujdar_dhal.webp` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. Not a likeness |
| Music `sanjh` | `assets/audio/music/sanjh*.ogg` | Original; see `AUDIO_CREDITS.md` |

## Chavand and the menu pictures (0.9.0)
| Asset | Files | Source and licence |
|---|---|---|
| Palisade, gate, beacon, cribs of rocks, tents, cart, well, huts, houses, temple, pavilion | `assets/env/chavand/*.glb` | Original, modelled by our own `tools/environment_pipeline/build_chavand.py`. Not a reconstruction |
| The Harawal-Sardar, village men and women, the axe | `assets/3d/cast/{harawal,kisan,stri}.glb`, `assets/ui/arms/sardar_tabar.webp` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. Not likenesses |
| The bay horse and the black horse | `assets/3d/chetak/chetak.glb`, other colours set in `chetak.gd` | As Chetak: Quaternius horse, CC0, reworked by us |
| Pictures of the menu and the story pages, film | `assets/ui/art/*.webp`, `assets/film/` | Made with Kling AI (paid plan) from our own directions |

## Haldighati, rebuilt (0.10.0), and the last stand (0.11.0)
| Asset | Files | Source and licence |
|---|---|---|
| Steep hills with yellow ground, crags, dhok trees, thor scrub, wreckage of the battle, royal umbrella | `assets/env/ghati_*.webp`, `assets/env/props/{crag,dhok,thor,wreck,chhatra}*.glb` | Original, by our own scripts in `tools/environment_pipeline/` (`build_scrub.py` and others) |
| Man Singh's elephant: body, war dress, howdah, skeleton, six movements | `assets/3d/elephant/` | Original, made by our own `tools/character_pipeline/build_elephant.py` and `elephant_tex.py`. Not a likeness of a recorded animal |
| Trumpet, tread, peacock's call, kettledrums, war cry (drums, conch, men answering) | `assets/audio/sfx/{trumpet,elephant_step,peacock,nagara,war_cry}_*.ogg` | Original, computed by `tools/audio_pipeline/elephant_sfx.py`; no recording used |
| Jhala Man | `assets/3d/cast/jhala.glb` | As the other cast: MakeHuman body, CC0; our own `tailor.py`; KinemIQ clips, CC0. Not a likeness: no portrait is known to us |
| Men fighting in the distance | `assets/env/crowd.webp`, `shaders/crowd.gdshader` | Original: pictures of our own cast, taken by `tools/crowd/crowd_atlas.gd` |
| Spears, standard | drawn in code: `scripts/side/war_standard.gd`, `scripts/side/bhala.gd`, `scripts/3d/spear_hold.gd` | Original |

## The hidden camp and the robes (0.11.0)
| Asset | Files | Source and licence |
|---|---|---|
| Chests, bags of coin, hand mill, hearth, lean-to, bedroll | `assets/env/hills/{chest,chest_shut,bags,chakki,hearth,lean,bedroll}.glb` | Original, modelled by `tools/environment_pipeline/build_camp.py` |
| Pictures of the menu and the story pages, film | `assets/ui/art/*.webp`, `assets/film/` | Made with Kling AI (paid plan) from our own directions |
| Pratap's five robes | `data/robes.gd`, `assets/ui/robes/*.webp` | Original: the cloth of his own model dyed in code; the pictures are taken from the game |

## 1.1.0
| What | File | Source and licence |
|---|---|---|
| Light on the blades | `shaders/element_noise.gdshaderinc`, `element_trail.gdshader`, `element_arc.gdshader`, `ink.gdshader` | Painted strokes and the one frame in ink are our own work; the noise is adapted from EDGEFLUX in `kai777123/godot-4-free-vfx`, MIT, (c) 2026 gennai. Notice in `assets/ui/fonts/edgeflux_shaders_MIT.txt`, shown under Credits > Licences |
| Battle layer of Amar Singh's music | `assets/audio/music/virasat_fight.ogg` | Original composition; instruments as the other music |
| War elephant | `assets/3d/elephant/elephant.glb` | Rebuilt by our own `build_elephant.py`: no sword, a trunk that strikes |

## 1.8.0
| What | File | Source and licence |
|---|---|---|
| Faces that move | in `assets/3d/cast/*.glb` of twelve named men | MakeHuman expression targets, CC0, laid on by our own `face_shapes.py` |
| Hair at the temples | `assets/3d/cast/*_skin_*.png` | Painted by our own `paint_hair.py` |
| Voices | `assets/audio/voice/{hi,en}/*.ogg` | Our own words, spoken by Kokoro-82M v1.0, Apache License 2.0; see AUDIO_CREDITS.md |
