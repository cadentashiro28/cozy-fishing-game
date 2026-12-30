# How we build shapes and plants

**[Proposed]** Light notes, so new things match the old ones. Everything is built in code, from our own pictures.

These notes are for the fishing look. The race is plain on purpose: see [visual style](visual-style-and-sound.md).

## The look
- Chunky, readable outlines first. Detail comes second, and only where players get close.
- Things people make (boat, oars, buoys) have soft edges. Rocks keep flat faces.
- Real proportions where people know the object. Oars have round handles and spoon blades, like real ones,
  and the blade stands up to pull and lies flat on the way back.
- Shade is painted into shapes: dark inside a tree, under branches, near the water, and at the foot of grass.

## Trees
| Choice | Why |
|---|---|
| Branches are flat pictures on bent, folded planes | Looks full with few triangles |
| Normals point out from the middle of the tree | Lights it like one soft shape, not a pile of cards |
| A dark cone of needles inside | Nobody sees daylight through the trunk |
| Full tree to 38 m, simple to 85 m, then a flat picture | Detail only where it shows. Each tree switches by itself and dissolves, so nothing pops |
| The simple tree keeps every branch of the full one | With fewer rings, you saw gaps between them and the tree looked hollow |
| One material for bark and leaves | Each kind of tree is drawn in one go |

## Pictures
Plant pictures store no color. Each channel is a different picture, and the shader adds the color.
One atlas can then make a fir, a yellow birch, or dry reeds.

- `plant_atlas.png`: red = brightness, green = dark to light color, blue = leaf or bark, alpha = cutout.
- `ground_detail.png`: red = grass blades, green = sand grains, blue = soft patches.
- Always import with mipmaps and VRAM compression. Cutouts also need "Preserve Alpha Test Coverage", or leaves vanish far away.

## Adding things

**A new kind of tree**
1. Add a line to `TREES` in `plant_shapes.gd`: height, width, rings of branches, and droop.
2. Run `bake_tree_impostors.gd`, then import. The commands are at the top of that file.

**A new leaf or flower**
1. Give it a place in `plant_atlas_layout.gd`, and draw it in `bake_plant_textures.gd`.
2. Bake and import, then bake the distant trees again.

**A new small plant** (ferns, lily pads, flowers)
1. Add a function like `grass()` in `plant_shapes.gd`, and pick two colors in `Plants.swaying()`.
2. Scatter it with `scattered_copies.gd`, with a simple version and a distance where it disappears.

**A new solid object**
1. Use `shape_builder.gd`: `add_round` for turned things, `add_sheet` for curved skins, `add_box` for soft-edged boxes.
2. Put all its parts in one mesh. Use `surface_looks.gd` for materials.

**Always:** compare `measure_visuals.gd` before and after, and look at it from the seat of the boat.
