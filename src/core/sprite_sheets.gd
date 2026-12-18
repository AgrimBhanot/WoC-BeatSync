class_name SpriteSheets
extends RefCounted
## Builds SpriteFrames from the sprite sheets in assets/sprites, so every scene
## shares the same animations without copying frame lists around.
## Results are cached; call e.g. SpriteSheets.knight() and assign it to an
## AnimatedSprite2D's sprite_frames.

const KNIGHT := "res://assets/sprites/characters/knight.png"
const SLIME_GREEN := "res://assets/sprites/characters/slime_green.png"
const SLIME_PURPLE := "res://assets/sprites/characters/slime_purple.png"
const DESERT_HERO := "res://assets/sprites/characters/desert_enemy_sheet.png"
const COIN := "res://assets/sprites/world/coin.png"
const SMOKE := "res://assets/sprites/effects/smoke_sheet.png"
const LIGHTNING := "res://assets/sprites/effects/lightning_sheet.png"
const ARROWS := "res://assets/sprites/ui/arrows.png"

static var _cache := {}


## Knight (32x32 cells): idle, run, roll, hit, death.
static func knight() -> SpriteFrames:
	return _cached("knight", func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		_add_row(frames, "idle", KNIGHT, Vector2i(32, 32), 0, 4, 6.0, true)
		_add_frames(frames, "run", KNIGHT, Vector2i(32, 32),
				_cells(Vector2i(0, 2), 8) + _cells(Vector2i(0, 3), 8), 16.0, true)
		_add_row(frames, "roll", KNIGHT, Vector2i(32, 32), 5, 8, 18.0, false)
		_add_row(frames, "hit", KNIGHT, Vector2i(32, 32), 6, 4, 14.0, false)
		_add_row(frames, "death", KNIGHT, Vector2i(32, 32), 7, 4, 6.0, false)
		return frames)


## Slime (24x24 cells): "move" and "hit". [param purple] picks the purple slime.
static func slime(purple: bool) -> SpriteFrames:
	var path := SLIME_PURPLE if purple else SLIME_GREEN
	return _cached("slime_%s" % purple, func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		_add_frames(frames, "move", path, Vector2i(24, 24), _cells(Vector2i(0, 0), 4) + _cells(Vector2i(0, 1), 4), 10.0, true)
		_add_frames(frames, "hit", path, Vector2i(24, 24), [Vector2i(2, 2)], 1.0, false)
		return frames)


## Desert warrior used in gravity mode (97x98 cells starting at x = 198):
## attack, death, hurt, idle, walk. The sprite faces left.
static func desert_hero() -> SpriteFrames:
	return _cached("desert_hero", func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		var rows := [["attack", 5, 22.0, false], ["death", 5, 8.0, false], ["hurt", 2, 8.0, false],
				["idle", 4, 6.0, true], ["walk", 5, 12.0, true]]
		var texture: Texture2D = load(DESERT_HERO)
		for row in rows.size():
			var anim: String = rows[row][0]
			frames.add_animation(anim)
			frames.set_animation_speed(anim, rows[row][2])
			frames.set_animation_loop(anim, rows[row][3])
			for i in rows[row][1]:
				frames.add_frame(anim, _atlas(texture, Rect2(198 + 97 * i, 98 * row, 97, 98)))
		return frames)


## Spinning coin (16x16, 12 frames).
static func coin() -> SpriteFrames:
	return _cached("coin", func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		_add_row(frames, "spin", COIN, Vector2i(16, 16), 0, 12, 12.0, true)
		return frames)


## Smoke puff (5 frames of 256x256).
static func smoke() -> SpriteFrames:
	return _cached("smoke", func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		_add_row(frames, "puff", SMOKE, Vector2i(256, 256), 0, 5, 18.0, false)
		return frames)


## Lightning bolt (6 frames of 195x853).
static func lightning() -> SpriteFrames:
	return _cached("lightning", func() -> SpriteFrames:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		_add_row(frames, "strike", LIGHTNING, Vector2i(195, 853), 0, 6, 20.0, false)
		return frames)


## Arrow key icon from arrows.png (885x828 each): "up" or "down".
static func arrow(direction: String) -> Texture2D:
	return _cached("arrow_" + direction, func() -> Texture2D:
		var row := 0 if direction == "up" else 1
		return _atlas(load(ARROWS), Rect2(885, 828 * row, 885, 828)))


static func _cached(key: String, build: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = build.call()
	return _cache[key]


static func _cells(start: Vector2i, count: int) -> Array:
	var cells := []
	for i in count:
		cells.append(start + Vector2i(i, 0))
	return cells


static func _add_row(frames: SpriteFrames, anim: String, path: String, cell: Vector2i,
		row: int, count: int, fps: float, loop: bool) -> void:
	_add_frames(frames, anim, path, cell, _cells(Vector2i(0, row), count), fps, loop)


static func _add_frames(frames: SpriteFrames, anim: String, path: String, cell: Vector2i,
		cells: Array, fps: float, loop: bool) -> void:
	var texture: Texture2D = load(path)
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	for c in cells:
		frames.add_frame(anim, _atlas(texture, Rect2(Vector2(c * cell), Vector2(cell))))


static func _atlas(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return atlas
