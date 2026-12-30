# Visual style and sound

**[Agreed]** Simple 3D art, with *Raft* as the reference. Sunny days, moonlit nights, fireflies.

**[Agreed]** First person.

**[Agreed]** Fishing and racing look different, because players should notice different things.

| | Fishing | Racing |
|---|---|---|
| Players should think | "What a beautiful place" | "Those rocks really hurt" |
| Look | Rich trees, grass, light, and shadows | Flat, bold colors and plain shapes |
| Computer | An average or low-to-mid gaming PC | Any computer |
| Files | `lake_scenery.gd`, `paddling_lake.tscn` | `race_scenery.gd`, `simple_plant_shapes.gd`, `buoy_race.tscn` |

Both share the lake's shape, the boat, the paddling, and the wave motion, so a fix to those helps both.
In the race, scenery stays light and quiet, and anything you can hit stands out. The outer edge of a rock's white foam is
where a boat hits it. The race has no shadows, bloom, grass, or water ripples.

**[Proposed]**
- The visible player is only hands, a paddle, and a rod. No full body model.
- The bow of the boat stays in view, with room for the cat to sit there later.
- Chunky low-poly shapes, with most of the effort spent on water, sky, and light.
- Sound and rumble carry gameplay information, especially while paddling and at night.

## Light and surfaces [Proposed]

This is about the fishing look, unless it says otherwise.

An experiment to judge by playing. Most settings are in `game/world/paddling_lake.tscn`.

| To change | Where |
|---|---|
| Overall brightness and contrast | Environment: Tonemap (ACES), Exposure |
| Bloom | Environment: Glow, Intensity |
| How dark shadows are | Environment: Ambient Light, Color and Energy |
| How strong all colors are | Environment: Adjustments, Contrast and Saturation |
| Fill light in the shade | Environment: Ambient Light, Color and Energy. Energy only works while Sky Contribution is below 1. More also pales the water |
| Water color and ripples | Water: Look |
| Oar and paddle blade shape | `SPOON` and `TOURING` in `oar_shapes.gd` |
| Boat outline | `HALF_WIDTHS` in `hull_placeholder_shape.gd` |
| Kinds of tree | `TREES` in `plant_shapes.gd`, then bake the distant trees again |
| Tree colors, and where detail changes | The numbers at the top of `forest.gd` |
| Grass and sand | `GROUND_COLORS` and the `GRASS` numbers in `lake_scenery.gd` |
| Wind | The two sway numbers in `lake_scenery.gd` |
| How a splash grows and fades | `game/effects/splash_over_life.tres`. X is drops, Y is mist, Z is how solid both look |
| How misty splashes are | `mist_share`, `mist_size`, and `swirl` in `splash_motion.gdshader`, and `mist_strength` in `splash_look.gdshader` |
| Clouds and sun | `bake_sky_and_textures.gd`, or replace `sunny_sky.exr` with any panorama. Turn both suns to match |

Shapes are built in code by `shape_builder.gd`. Edges you see up close are softened so they catch the light.
Rocks keep flat faces. Shade, moss, wet wood, and worn paint are colors on the shape's corners, not pictures.
For why things look the way they do, and how to add more, see [how we build shapes and plants](how-we-build-shapes-and-plants.md).

The game uses Godot's Mobile renderer. On the Intel laptop it was faster than Forward+ and Compatibility, used less
memory than Forward+, and looked the same as it. Computers without Vulkan fall back to Compatibility, where shadows and colors look much harsher.
The depth prepass is off because it left holes in bumpy surfaces on Intel graphics.

Splashes fade where they meet the water by comparing with the wave height. The usual depth picture leaves out
see-through water. Using it for the boat as well cost about 2 ms a frame and looked the same.

The sky and textures are drawn by our own script, so they need no license.

## Who makes what
- **[Agreed]** Music and sound effects: probably the game's owner.
- **[Agreed]** Art source is decided later. Use plain placeholder shapes until then.
- **[Proposed]** Record the source and license of every outside asset when it is added.

Music direction has not been discussed.
