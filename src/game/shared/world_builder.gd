class_name WorldBuilder
extends RefCounted
## Builds scenery for the scrolling game modes from assets/sprites/world/world_tileset.png:
## a TileSet made in code, ground/ceiling strips with random decorations, and a
## repeating parallax background.

const TILESET_TEXTURE := "res://assets/sprites/world/world_tileset.png"
const TILE := 16

## Ground styles: [top tile, fill tile] atlas coordinates.
const GROUND_STYLES := {
	"grass": [Vector2i(0, 0), Vector2i(0, 1)],
	"sand": [Vector2i(2, 0), Vector2i(2, 1)],
	"stone": [Vector2i(8, 0), Vector2i(8, 1)],
	"pink": [Vector2i(5, 0), Vector2i(5, 1)],
	"ice": [Vector2i(7, 0), Vector2i(6, 1)],
}
## Single-tile decorations that can stand on the ground.
const DECORATIONS: Array[Vector2i] = [
	Vector2i(1, 4), Vector2i(1, 5), Vector2i(1, 6), Vector2i(5, 6), Vector2i(6, 7),
	Vector2i(8, 5), Vector2i(8, 6), Vector2i(8, 7), Vector2i(8, 8), Vector2i(4, 8),
	Vector2i(0, 7), Vector2i(1, 7), Vector2i(5, 8), Vector2i(6, 8),
]
const BACKGROUNDS: Array[String] = [
	"res://assets/sprites/backgrounds/desert.jpeg",
	"res://assets/sprites/backgrounds/dusk.jpeg",
	"res://assets/sprites/backgrounds/night.jpeg",
]

static var _tileset: TileSet


static func tileset() -> TileSet:
	if _tileset == null:
		_tileset = TileSet.new()
		_tileset.tile_size = Vector2i(TILE, TILE)
		var source := TileSetAtlasSource.new()
		source.texture = load(TILESET_TEXTURE)
		source.texture_region_size = Vector2i(TILE, TILE)
		var used: Array[Vector2i] = []
		for style in GROUND_STYLES.values():
			used.append_array(style)
		used.append_array(DECORATIONS)
		for coords in used:
			if not source.has_tile(coords):
				source.create_tile(coords)
		_tileset.add_source(source, 0)
	return _tileset


## A TileMapLayer using tileset().
static func make_layer(layer_name: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tileset()
	return layer


## Fills a strip of ground from tile column [param from_x] to [param to_x]:
## the top tile on row [param top_y] and [param depth] fill rows below it
## (or above it when [param upside_down], for ceilings).
static func fill_strip(layer: TileMapLayer, from_x: int, to_x: int, top_y: int, depth: int,
		style: String, upside_down: bool = false) -> void:
	var tiles: Array = GROUND_STYLES.get(style, GROUND_STYLES["grass"])
	var step := -1 if upside_down else 1
	var flip := TileSetAtlasSource.TRANSFORM_FLIP_V if upside_down else 0
	for x in range(from_x, to_x):
		layer.set_cell(Vector2i(x, top_y), 0, tiles[0], flip)
		for d in range(1, depth + 1):
			layer.set_cell(Vector2i(x, top_y + d * step), 0, tiles[1], flip)


## Scatters decorations on row [param row] (the row above the ground).
static func decorate(layer: TileMapLayer, from_x: int, to_x: int, row: int, chance: float) -> void:
	for x in range(from_x, to_x):
		if randf() < chance:
			layer.set_cell(Vector2i(x, row), 0, DECORATIONS.pick_random(), 0)


## A background image that repeats horizontally and scrolls slower than the
## camera. [param height] is the visible height in world pixels.
static func make_parallax(texture_path: String, height: float, scroll_scale: float = 0.25) -> Parallax2D:
	var parallax := Parallax2D.new()
	parallax.name = "Background"
	parallax.scroll_scale = Vector2(scroll_scale, 1.0)
	var sprite := Sprite2D.new()
	sprite.texture = load(texture_path)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var scale := height / sprite.texture.get_height()
	sprite.scale = Vector2(scale, scale)
	parallax.add_child(sprite)
	parallax.repeat_size = Vector2(sprite.texture.get_width() * scale, 0.0)
	parallax.repeat_times = 4
	parallax.z_index = -50
	return parallax
