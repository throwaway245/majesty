class_name OverworldMap
extends Node2D


const TILE_SIZE: int = 16
const MAP_COLUMNS: int = 128
const MAP_ROWS: int = 96
const MAP_PIXEL_SIZE: Vector2 = Vector2(2048.0, 1536.0)
const ATLAS_COLUMNS: int = 49
const ATLAS_ROWS: int = 22
const ATLAS_SEPARATION: int = 1
const COLORED_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored.png"
const TRANSPARENT_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const LAKE_CENTER: Vector2i = Vector2i(44, 43)
const LAKE_RADIUS: Vector2i = Vector2i(9, 7)
const CASTLE_CENTER: Vector2i = Vector2i(64, 48)

var _tile_set: TileSet
var _terrain_layer: TileMapLayer
var _water_layer: TileMapLayer
var _road_layer: TileMapLayer
var _flora_layer: TileMapLayer
var _castle_floor_layer: TileMapLayer
var _castle_wall_layer: TileMapLayer
var _building_layer: TileMapLayer


func _ready() -> void:
	_tile_set = _build_tile_set()
	_terrain_layer = _make_layer("Land Tiles", 0)
	_water_layer = _make_layer("Lake Tiles", 1)
	_road_layer = _make_layer("Road Tiles", 2)
	_flora_layer = _make_layer("Grass and Tree Tiles", 3)
	_castle_floor_layer = _make_layer("Castle Courtyard Tiles", 4)
	_castle_wall_layer = _make_layer("Castle Wall Tiles", 5)
	_building_layer = _make_layer("Keep and Hamlet Tiles", 6)

	_fill_terrain()
	_place_lake()
	_place_roads()
	_place_flora()
	_place_castle()
	_place_hamlets()


func get_map_size() -> Vector2:
	return MAP_PIXEL_SIZE


func get_map_center() -> Vector2:
	return MAP_PIXEL_SIZE * 0.5


func _build_tile_set() -> TileSet:
	var result: TileSet = TileSet.new()
	result.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	result.add_source(_build_atlas_source(COLORED_ATLAS_PATH), 0)
	result.add_source(_build_atlas_source(TRANSPARENT_ATLAS_PATH), 1)
	return result


func _build_atlas_source(texture_path: String) -> TileSetAtlasSource:
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = load(texture_path) as Texture2D
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	atlas.margins = Vector2i.ZERO
	atlas.separation = Vector2i(ATLAS_SEPARATION, ATLAS_SEPARATION)
	for row: int in range(ATLAS_ROWS):
		for column: int in range(ATLAS_COLUMNS):
			atlas.create_tile(Vector2i(column, row))
	return atlas


func _make_layer(layer_name: String, layer_z: int) -> TileMapLayer:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = _tile_set
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.z_index = layer_z
	add_child(layer)
	return layer


func _fill_terrain() -> void:
	for cell_y: int in range(MAP_ROWS):
		for cell_x: int in range(MAP_COLUMNS):
			var terrain_cell: Vector2i = Vector2i(1, 0)
			var pattern: int = abs(cell_x * 17 + cell_y * 31 + cell_x * cell_y) % 41
			if pattern == 0:
				terrain_cell = Vector2i(2, 0)
			elif pattern == 1:
				terrain_cell = Vector2i(3, 0)
			elif pattern == 2:
				terrain_cell = Vector2i(4, 0)
			_terrain_layer.set_cell(Vector2i(cell_x, cell_y), 0, terrain_cell)


func _place_lake() -> void:
	for cell_y: int in range(LAKE_CENTER.y - LAKE_RADIUS.y - 1, LAKE_CENTER.y + LAKE_RADIUS.y + 2):
		for cell_x: int in range(LAKE_CENTER.x - LAKE_RADIUS.x - 1, LAKE_CENTER.x + LAKE_RADIUS.x + 2):
			if _is_lake_cell(Vector2i(cell_x, cell_y)):
				var water_tile: Vector2i = _water_variant(cell_x, cell_y)
				_water_layer.set_cell(Vector2i(cell_x, cell_y), 0, water_tile)


func _is_lake_cell(cell: Vector2i) -> bool:
	var normalized_x: float = (float(cell.x) + 0.5 - float(LAKE_CENTER.x)) / float(LAKE_RADIUS.x)
	var normalized_y: float = (float(cell.y) + 0.5 - float(LAKE_CENTER.y)) / float(LAKE_RADIUS.y)
	var uneven_edge: float = 0.035 * sin(float(cell.x) * 1.7) + 0.035 * cos(float(cell.y) * 1.3)
	return normalized_x * normalized_x + normalized_y * normalized_y <= 1.0 + uneven_edge


func _water_variant(cell_x: int, cell_y: int) -> Vector2i:
	var variant: int = abs(cell_x * 7 + cell_y * 11) % 3
	if variant == 0:
		return Vector2i(8, 5)
	if variant == 1:
		return Vector2i(10, 5)
	return Vector2i(11, 5)


func _place_roads() -> void:
	_draw_road_segment(Vector2i(CASTLE_CENTER.x, CASTLE_CENTER.y + 8), Vector2i(CASTLE_CENTER.x, MAP_ROWS - 1), true)
	_draw_road_segment(Vector2i(LAKE_CENTER.x + LAKE_RADIUS.x - 1, LAKE_CENTER.y), Vector2i(CASTLE_CENTER.x - 9, CASTLE_CENTER.y), false)
	_draw_road_segment(Vector2i(CASTLE_CENTER.x, CASTLE_CENTER.y - 8), Vector2i(CASTLE_CENTER.x, 0), true)


func _draw_road_segment(start_cell: Vector2i, end_cell: Vector2i, vertical: bool) -> void:
	var distance_x: int = end_cell.x - start_cell.x
	var distance_y: int = end_cell.y - start_cell.y
	var steps: int = maxi(abs(distance_x), abs(distance_y))
	for step: int in range(steps + 1):
		var progress: float = float(step) / float(maxi(steps, 1))
		var center_cell: Vector2i = Vector2i(
			roundi(float(start_cell.x) + float(distance_x) * progress),
			roundi(float(start_cell.y) + float(distance_y) * progress)
		)
		for width_offset: int in range(2):
			var road_cell: Vector2i = center_cell + (Vector2i(width_offset, 0) if vertical else Vector2i(0, width_offset))
			if not _is_lake_cell(road_cell) and not _is_castle_footprint(road_cell):
				_road_layer.set_cell(road_cell, 0, Vector2i(2, 0))


func _place_flora() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20260414

	for grass_index: int in range(1200):
		var grass_cell: Vector2i = Vector2i(rng.randi_range(1, MAP_COLUMNS - 2), rng.randi_range(1, MAP_ROWS - 2))
		if _is_lake_cell(grass_cell) or _is_castle_footprint(grass_cell) or _is_road_cell(grass_cell):
			continue
		if rng.randi_range(0, 3) == 0:
			var grass_variant: int = 5 + rng.randi_range(0, 2)
			_flora_layer.set_cell(grass_cell, 1, Vector2i(grass_variant, 0))

	for tree_index: int in range(1050):
		var tree_cell: Vector2i = Vector2i(rng.randi_range(2, MAP_COLUMNS - 3), rng.randi_range(2, MAP_ROWS - 3))
		if _is_lake_cell(tree_cell) or _is_castle_clearing(tree_cell) or _is_road_cell(tree_cell):
			continue
		if rng.randi_range(0, 4) > 2:
			continue
		var tree_variant: int = rng.randi_range(0, 4)
		var tree_source: Vector2i = Vector2i(tree_variant, 1)
		if tree_variant == 3:
			tree_source = Vector2i(3, 2)
		elif tree_variant == 4:
			tree_source = Vector2i(4, 2)
		_flora_layer.set_cell(tree_cell, 1, tree_source)


func _place_castle() -> void:
	var left: int = CASTLE_CENTER.x - 9
	var right: int = CASTLE_CENTER.x + 9
	var top: int = CASTLE_CENTER.y - 8
	var bottom: int = CASTLE_CENTER.y + 8

	for cell_y: int in range(top + 1, bottom):
		for cell_x: int in range(left + 1, right):
			_castle_floor_layer.set_cell(Vector2i(cell_x, cell_y), 0, Vector2i(2, 0))

	for cell_x: int in range(left + 1, right):
		if cell_x != CASTLE_CENTER.x:
			_castle_wall_layer.set_cell(Vector2i(cell_x, top), 1, Vector2i(17, 16))
			_castle_wall_layer.set_cell(Vector2i(cell_x, bottom), 1, Vector2i(17, 18))
	for cell_y: int in range(top + 1, bottom):
		if cell_y != CASTLE_CENTER.y:
			_castle_wall_layer.set_cell(Vector2i(left, cell_y), 1, Vector2i(16, 17))
			_castle_wall_layer.set_cell(Vector2i(right, cell_y), 1, Vector2i(18, 17))

	_castle_wall_layer.set_cell(Vector2i(left, top), 1, Vector2i(16, 16))
	_castle_wall_layer.set_cell(Vector2i(right, top), 1, Vector2i(18, 16))
	_castle_wall_layer.set_cell(Vector2i(left, bottom), 1, Vector2i(16, 18))
	_castle_wall_layer.set_cell(Vector2i(right, bottom), 1, Vector2i(18, 18))
	_castle_wall_layer.set_cell(Vector2i(CASTLE_CENTER.x, bottom), 1, Vector2i(12, 17))
	_castle_wall_layer.set_cell(Vector2i(left, CASTLE_CENTER.y), 1, Vector2i(12, 17))

	var keep_left: int = CASTLE_CENTER.x - 3
	var keep_right: int = CASTLE_CENTER.x + 3
	var keep_top: int = CASTLE_CENTER.y - 4
	var keep_bottom: int = CASTLE_CENTER.y + 2
	for cell_y: int in range(keep_top, keep_bottom + 1):
		for cell_x: int in range(keep_left, keep_right + 1):
			_building_layer.set_cell(Vector2i(cell_x, cell_y), 1, Vector2i(10, 17))

	for window_cell: Vector2i in [Vector2i(CASTLE_CENTER.x - 2, CASTLE_CENTER.y - 2), Vector2i(CASTLE_CENTER.x + 2, CASTLE_CENTER.y - 2), Vector2i(CASTLE_CENTER.x - 2, CASTLE_CENTER.y), Vector2i(CASTLE_CENTER.x + 2, CASTLE_CENTER.y)]:
		_building_layer.set_cell(window_cell, 1, Vector2i(11, 17))
	_building_layer.set_cell(Vector2i(CASTLE_CENTER.x, keep_bottom), 1, Vector2i(12, 17))
	_building_layer.set_cell(Vector2i(CASTLE_CENTER.x, keep_top), 1, Vector2i(5, 19))

	var tower_cells: Array[Vector2i] = [
		Vector2i(left + 1, top + 1),
		Vector2i(right - 1, top + 1),
		Vector2i(left + 1, bottom - 1),
		Vector2i(right - 1, bottom - 1),
	]
	for tower_index: int in range(tower_cells.size()):
		_building_layer.set_cell(tower_cells[tower_index], 1, Vector2i(2, 19))


func _place_hamlets() -> void:
	var houses: Array[Vector2i] = [
		Vector2i(22, 62),
		Vector2i(26, 65),
		Vector2i(91, 27),
		Vector2i(94, 30),
		Vector2i(92, 70),
		Vector2i(30, 25),
	]
	var house_tiles: Array[Vector2i] = [
		Vector2i(2, 20),
		Vector2i(3, 20),
		Vector2i(4, 20),
		Vector2i(5, 20),
		Vector2i(6, 20),
		Vector2i(2, 21),
	]
	for house_index: int in range(houses.size()):
		_building_layer.set_cell(houses[house_index], 1, house_tiles[house_index])


func _is_castle_footprint(cell: Vector2i) -> bool:
	return abs(cell.x - CASTLE_CENTER.x) <= 10 and abs(cell.y - CASTLE_CENTER.y) <= 9


func _is_castle_clearing(cell: Vector2i) -> bool:
	return abs(cell.x - CASTLE_CENTER.x) <= 15 and abs(cell.y - CASTLE_CENTER.y) <= 13


func _is_road_cell(cell: Vector2i) -> bool:
	if cell.y >= CASTLE_CENTER.y + 7 and abs(cell.x - CASTLE_CENTER.x) <= 2:
		return true
	if cell.y <= CASTLE_CENTER.y - 7 and abs(cell.x - CASTLE_CENTER.x) <= 2:
		return true
	return cell.x >= LAKE_CENTER.x + LAKE_RADIUS.x - 2 and cell.x <= CASTLE_CENTER.x - 8 and abs(cell.y - CASTLE_CENTER.y) <= 2
