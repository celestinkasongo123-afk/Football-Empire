# Footballer asset pipeline

The game never needs this folder. It only loads the finished files in `art/athlete/`, `art/*.png` and `data/*.json`, which are committed. Use these scripts to change a body, kit, face or hairstyle and rebuild those files.

## Inputs

| Input | Licence | Revision used |
|---|---|---|
| MakeHuman base mesh, morph targets and rig weights (`makehuman/data`) | CC0 1.0, `LICENSE.md` section C | `makehumancommunity/makehuman` `a8bc2d54ff0ac92e78ff71431b1023eda42bf482` |
| MakeHuman system assets: skins, eyes, eyebrows and five hairstyles | CC0 1.0, stated in each asset header | release pack of `makehumancommunity/mh2_asset_repository_cco` at `333eea9e8244482ff22b4b0a8944696a4a12be4e` |

Use only files whose own header states CC0. The MakeHuman program code is AGPL and is not used here, and neither are community recolours that carry another licence or none.

The shirt, shorts, socks, boots, gloves, numerals, patterns, sponsors and club crests are original to this project.

## Rebuild

Python 3.13 with `bpy` 5.1.2, `numpy`, `scipy` and `pillow`. Folders in angle brackets can be anywhere outside the repository.

```bash
python tools/athlete/drape.py <makehuman data> <cache>
python tools/athlete/build.py <makehuman data> <system assets> <cache> <work>
godot --headless --path . --script tools/build_athlete.gd -- <work>
python tools/bake_letters.py
python tools/bake_textures.py
godot --headless --path . --import
python tools/set_imports.py
godot --headless --path . --import
```

`build.py` also accepts single jobs after the four folders: `mesh`, `kit`, `hair`, `masks`, `light`, `olive`, `mature`, `dark`, `deep`. Delete a cached `.pkl` to redo that step.

The supporter atlas is rendered from the finished model, so it needs a display:

```bash
godot --rendering-driver opengl3 --script tools/bake_crowd.gd
```

## Movement

`tools/bake_motion.py` puts Mixamo and Quaternius clips on this skeleton and `tools/build_motion.gd` packs them into `art/athlete/motion.res`.

## What each file does

- `human.py`: loads the base mesh and applies morph targets.
- `body.py`: the athletic body, its 27-bone rig and skin weights, in game space (metres, facing -Z).
- `cloth.py`, `drape.py`: shirt and shorts patterns and the cloth simulation.
- `garments.py`: turns draped cloth and body shells into game-ready kit parts.
- `heads.py`, `proxy.py`, `people.py`: twelve face shapes with blend shapes, eyes, brows, limbs and hair.
- `skins.py`, `raster.py`: skin, mask and detail textures.
- `suit.py`: jackets in four cuts, trousers, shirts, ties, waistcoat and shoes. Run `python tools/athlete/suit.py <makehuman data> <system assets> <work>` and then `tools/build_athlete.gd` with the same `<work>`.
- `export.py`: decimation, fold and cavity bakes, and the binary read by `tools/build_athlete.gd`.

`ink.py` draws the tattoo sheets (job `ink`). `people.py` also builds hair strips (`cards`), locks and braids (`ropes`), the scalp for strands and the slider tables. `heads.py` lists the 25 sliders in `SLIDERS` and the shared proportions in `SETTLE`.
