# 3D character pipeline

Turns free, permissively licensed sources into game-ready 3D characters for the
3D mode (`scenes/3d/`), fully scripted (no manual Blender work).

| Step | Script | What it does |
|---|---|---|
| 1 | `build_character.py <id> <out.blend>` | MakeHuman body via MPFB2 (sex, age, muscle, build, ethnicity mix), South Asian skin tone (CC0 light and dark skin textures blended), eyes, brows, lashes, hair, CMU-compatible rig (`cmu_mb`). Period costume: a CC0 MakeHuman outfit repainted as angarkha + churidar, plus a pleated jama skirt, sash, turban / jiretop / Ahom head-cloth / helmet, talwar or hengdang, round dhal. |
| 2 | `retarget.py <in.blend> <out.glb>` | Imports CMU motion capture (BVH), retargets 10 clips (idle, walk, run, 3 attacks, heavy, dodge, jump, death) onto the character: per-bone world rotation relative to the T-pose, heading drift removed, in-place root. Applies MakeHuman's mask modifiers, bakes shape keys, caps textures at 1024 px, exports glTF. |
| 3 | `body_shell.py <anim.blend> <src/x_shell.npz>` | Saves the whole body (the game models drop what clothes hide). Only needed if a body changes. |
| 4 | `tailor.py -- <character.glb> <recipe> <out.glb>` | The costume now in the game: coat and trousers cut from the body shell, scarf, plate, sash, skirt (Pratap also gets a riding skirt), cloak, moustache and beard from strand cards, baked shade. Env: `PIPE_WORK` (scratch folder), `HAIR_TEX` (`src/hair.png`). |
| 5 | `retarget.py <clips> <in.glb> <out.glb>` | KinemIQ sword clips on the tailored model, into `assets/3d/cast/`. |
| horse | `build_chetak.py -- src/quaternius_horse.glb src/caparison.jpg src/hair.png assets/3d/chetak/chetak.glb` | Reshapes the horse, adds mane, tail and tack, and refreshes the pictures beside the model. |
| art | `caparison.py`, `hair_tex.py` | Draw the saddle cloth and the strand texture. |
| - | `render_preview.py`, `render_frames.py` | Cycles previews of a character / an animation strip. |
| all | `build_all.sh` | Every character. |

Recipes (colours, headgear, weapons, build) are the `CHARACTERS` table in `build_character.py`.

## Setup
1. Python 3.11 + `pip install bpy==4.2.0 numpy pillow`.
2. MPFB2 (https://github.com/makehumancommunity/mpfb2): link `src/mpfb` to
   `~/.config/blender/4.2/extensions/user_default/mpfb`.
3. MakeHuman system assets (CC0):
   https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip
   unzipped to `$MH_ASSETS`, and each subfolder linked into MPFB's user data folder
   (`~/.config/blender/4.2/extensions/.user/user_default/mpfb/data/`).
4. CMU motion capture, MotionBuilder-friendly BVH conversion
   (https://github.com/una-dinosauria/cmu-mocap), files used: 02_01, 02_07, 02_08, 02_09,
   09_01, 13_11, 77_09, 82_08, 90_16. Set `$CMU_BVH` to its `data` folder.

## Licences
- MakeHuman base mesh, targets and system assets: **CC0** (public domain). The exported
  characters contain only CC0 material plus our own procedural textures.
- MPFB2 code (GPL) is a build tool only; it is not shipped in the game.
- CMU Graphics Lab Motion Capture Database: free for commercial use. Credit requested:
  "The data used in this project was obtained from mocap.cs.cmu.edu. The database was
  created with funding from NSF EIA-0196217." (shown in the game's credits).

## Honest quality notes
Bodies and faces are realistic (MakeHuman). The costumes are procedural approximations
(a repainted modern shirt base, a cone skirt, sphere-based turbans): fine for a preview,
not final art. Beards and moustaches are our own strand cards. For release quality a character
artist should model the costumes (or retopologise sculpted garments) on these same rigs;
the retargeting and game code stay the same.

## Faces and hair (1.8.0)
After a model is built: `paint_hair.py <makehuman/data> <skin.png>` (once, on the unpainted picture) and
`face_shapes.py <makehuman/data> <model.glb>` (refuses a model that already has shapes). Both need MakeHuman's
`data` folder (`3dobjs/base.obj`, `targets/expression`), CC0.
