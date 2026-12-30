extends RefCounted
## Where each picture sits in textures/plant_atlas.png. The bake script draws here, and plant shapes read from here.

const SIZE := 1024

const FULL_BOUGH := Rect2i(0, 0, 512, 512)
const THIN_BOUGH := Rect2i(512, 0, 512, 512)
const GRASS: Array[Rect2i] = [Rect2i(0, 512, 256, 256), Rect2i(256, 512, 256, 256), Rect2i(512, 512, 256, 256)]
const NEEDLES := Rect2i(768, 512, 256, 256)
const BARK := Rect2i(0, 768, 1024, 256)  ## The full width, so it can repeat.

## Distant trees, in textures/tree_impostors.png: one row for each kind of tree, one column for each side.
const IMPOSTOR_SIDES := 4
const IMPOSTOR_CELL := Vector2i(128, 256)
const IMPOSTOR_SIZE := Vector2(4.0, 8.0)  ## Metres covered by one cell.
const IMPOSTOR_SUNK := 0.35  ## Metres of it below the ground, which leaves a clear gap around every picture.


## From 0 to 1, a few pixels in from the edge so blurred copies stay clean.
static func uv(region: Rect2i, inset := 10.0) -> Rect2:
	return Rect2((Vector2(region.position) + Vector2.ONE * inset) / SIZE, (Vector2(region.size) - Vector2.ONE * inset * 2.0) / SIZE)
