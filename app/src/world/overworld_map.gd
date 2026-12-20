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
const TRANSPARENT_ATLAS_PATH: String = (
	"res://assets/kenney-1bit-pack/Tilesheet/" + "colored-transparent.png"
)

const CASTLE_CENTER: Vector2i = Vector2i(64, 48)
const ROAD_STRAIGHT: Vector2i = Vector2i(8, 0)  # Atlas #0008: outlined dirt track.
const ROAD_CORNER: Vector2i = Vector2i(9, 0)  # Atlas #0009: curved dirt track.
const ROAD_TEE: Vector2i = Vector2i(10, 0)  # Atlas #0010: three-way junction.
const ROAD_CROSS: Vector2i = Vector2i(11, 0)  # Atlas #0011: four-way junction.
const ROAD_CAP: Vector2i = Vector2i(12, 0)  # Atlas #0012: rounded road end.
const RIVER_STRAIGHT: Vector2i = Vector2i(8, 4)  # Atlas #0204.
const WATER_FULL: Vector2i = Vector2i(8, 5)  # Atlas #0253.
const WATER_SHORE: Vector2i = Vector2i(9, 5)  # Atlas #0254.
const WATER_ROUNDED_CORNER: Vector2i = Vector2i(10, 5)  # Atlas #0255.
const BRIDGE_DECK: Vector2i = Vector2i(7, 4)  # Atlas #0203.
const WATCHTOWER: Vector2i = Vector2i(2, 19)  # Atlas #0933.
const CASTLE_KEEP: Vector2i = Vector2i(3, 19)  # Atlas #0934.
const BOULDER_CLUSTER: Vector2i = Vector2i(5, 2)  # Atlas #0103.
# Atlas #0522-#0524.
const RESOURCE_GEMS: Array[Vector2i] = [Vector2i(32, 10), Vector2i(33, 10), Vector2i(34, 10)]
const PICKAXE: Vector2i = Vector2i(43, 5)  # Atlas #0288.
const MINECART: Vector2i = Vector2i(15, 13)  # Atlas #0652.
const RAIL_TRACK: Vector2i = Vector2i(0, 5)  # Atlas #0245.
const CAVE_ENTRANCE: Vector2i = Vector2i(5, 16)  # Atlas #0789: arched cave mouth.
const GOLD_PILE: Vector2i = Vector2i(41, 4)  # Atlas #0237.
const COIN_POUCH: Vector2i = Vector2i(42, 4)  # Atlas #0238.
const SUPPLY_CRATE: Vector2i = Vector2i(23, 2)  # Atlas #0121.
const RED_PENNANT: Vector2i = Vector2i(17, 9)  # Atlas #0458.

const TOWER_DEFENSE_BOUNDS: Rect2i = Rect2i(7, 36, 22, 24)
const RESOURCE_VALLEY_BOUNDS: Rect2i = Rect2i(99, 36, 22, 24)

const DIR_NORTH: int = 1
const DIR_EAST: int = 2
const DIR_SOUTH: int = 4
const DIR_WEST: int = 8
const ROTATE_90_CW: int = (
	TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_H
)
const ROTATE_180: int = TileSetAtlasSource.TRANSFORM_FLIP_H | TileSetAtlasSource.TRANSFORM_FLIP_V
const ROTATE_270_CW: int = (
	TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_V
)

var _tile_set: TileSet
var _ground_layer: TileMapLayer
var _water_layer: TileMapLayer
var _path_layer: TileMapLayer
var _bridge_layer: TileMapLayer
var _wall_layer: TileMapLayer
var _building_layer: TileMapLayer
var _detail_layer: TileMapLayer
var _flora_layer: TileMapLayer


func _ready() -> void:
	_tile_set = _build_tile_set()
	_ground_layer = _make_layer("Kenney Dirt, Cobble, and Courtyard", 0)
	_water_layer = _make_layer("Kenney Rivers and Castle Moat", 1)
	_path_layer = _make_layer("Kenney Dirt Road Network", 2)
	_bridge_layer = _make_layer("Kenney Bridge Decks", 3)
	_wall_layer = _make_layer("Kenney Platform Walls and Ridge Rocks", 4)
	_building_layer = _make_layer("Castle, Watchtowers, and Mine", 5)
	_detail_layer = _make_layer("Gems, Cart, Tools, and Supplies", 6)
	_flora_layer = _make_layer("Kenney Trees and Ground Cover", 7)

	_fill_ground()
	_place_zone_floors()
	_place_waterways()
	_place_paths()
	_place_bridges()
	_place_castle()
	_place_distant_kingdom_gates()
	_place_tower_defense_area()
	_place_resource_valley()
	_place_flora()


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


func _fill_ground() -> void:
	# Source 0's first row is the pack's dirt, pebble, cobble, and flagstone ground set.
	for cell_y: int in range(MAP_ROWS):
		for cell_x: int in range(MAP_COLUMNS):
			var variation: int = abs(cell_x * 17 + cell_y * 31 + cell_x * cell_y) % 53
			var ground_cell: Vector2i = Vector2i(1, 0)
			if variation < 10:
				ground_cell = Vector2i(2, 0)
			elif variation < 14:
				ground_cell = Vector2i(3, 0)
			elif variation == 14:
				ground_cell = Vector2i(4, 0)
			_ground_layer.set_cell(Vector2i(cell_x, cell_y), 0, ground_cell)


func _place_zone_floors() -> void:
	# A denser paved base marks the defense arena; the mine valley stays rough dirt.
	_fill_ground_patch(TOWER_DEFENSE_BOUNDS, Vector2i(3, 0))
	_fill_valley_floor()
	_fill_ground_patch(Rect2i(62, 46, 5, 5), Vector2i(4, 0))


func _fill_ground_patch(bounds: Rect2i, source_tile: Vector2i) -> void:
	for cell_y: int in range(bounds.position.y, bounds.position.y + bounds.size.y):
		for cell_x: int in range(bounds.position.x, bounds.position.x + bounds.size.x):
			_ground_layer.set_cell(Vector2i(cell_x, cell_y), 0, source_tile)


func _fill_valley_floor() -> void:
	for cell_y: int in range(37, 60):
		var distance_from_middle: int = abs(cell_y - 48)
		var inset: int = maxi(0, int((distance_from_middle - 5) / 2))
		var left_edge: int = 99 + inset
		var right_edge: int = 120 - inset
		for cell_x: int in range(left_edge, right_edge + 1):
			_ground_layer.set_cell(Vector2i(cell_x, cell_y), 0, Vector2i(1, 0))


func _place_waterways() -> void:
	# One-cell rivers visibly flank the north/south road, using the pack's river tile.
	for cell_y: int in range(MAP_ROWS):
		_water_layer.set_cell(Vector2i(63, cell_y), 1, RIVER_STRAIGHT)
		_water_layer.set_cell(Vector2i(65, cell_y), 1, RIVER_STRAIGHT)

	# A one-cell-wide water ring hugs the castle instead of reading as a broad blue square.
	for cell_y: int in range(45, 52):
		for cell_x: int in range(61, 68):
			var is_moat_edge: bool = cell_x == 61 or cell_x == 67 or cell_y == 45 or cell_y == 51
			if not is_moat_edge:
				continue
			var shoreline_tile: Vector2i = WATER_FULL
			var shoreline_transform: int = 0
			if cell_x == 61 and cell_y == 45:
				shoreline_tile = WATER_ROUNDED_CORNER
			elif cell_x == 67 and cell_y == 45:
				shoreline_tile = WATER_ROUNDED_CORNER
				shoreline_transform = ROTATE_90_CW
			elif cell_x == 67 and cell_y == 51:
				shoreline_tile = WATER_ROUNDED_CORNER
				shoreline_transform = ROTATE_180
			elif cell_x == 61 and cell_y == 51:
				shoreline_tile = WATER_ROUNDED_CORNER
				shoreline_transform = ROTATE_270_CW
			elif cell_x == 61:
				shoreline_tile = WATER_SHORE
			elif cell_x == 67:
				shoreline_tile = WATER_SHORE
				shoreline_transform = TileSetAtlasSource.TRANSFORM_FLIP_H
			elif cell_y == 45:
				shoreline_tile = WATER_SHORE
				shoreline_transform = ROTATE_90_CW
			elif cell_y == 51:
				shoreline_tile = WATER_SHORE
				shoreline_transform = ROTATE_270_CW
			_water_layer.set_cell(Vector2i(cell_x, cell_y), 1, shoreline_tile, shoreline_transform)


func _place_paths() -> void:
	var road_cells: Array[Vector2i] = []
	var road_cell_lookup: Dictionary = {}
	_add_road_route([Vector2i(64, 0), Vector2i(64, 95)], road_cells, road_cell_lookup)
	_add_road_route([Vector2i(28, 48), Vector2i(99, 48)], road_cells, road_cell_lookup)

	# The left branch folds through the watchtower arena before ending at its spawn flag.
	_add_road_route(
		[
			Vector2i(28, 48),
			Vector2i(25, 48),
			Vector2i(25, 41),
			Vector2i(12, 41),
			Vector2i(12, 55),
			Vector2i(21, 55),
		],
		road_cells,
		road_cell_lookup
	)

	# The right spur links the basin entrance to the minecart and gem deposits.
	_add_road_route(
		[
			Vector2i(99, 48),
			Vector2i(106, 48),
			Vector2i(106, 43),
			Vector2i(115, 43),
			Vector2i(115, 41),
		],
		road_cells,
		road_cell_lookup
	)
	_add_road_route(
		[Vector2i(106, 48), Vector2i(115, 48), Vector2i(115, 54)], road_cells, road_cell_lookup
	)
	_draw_road_cells(road_cells, road_cell_lookup)


func _add_road_route(
	points: Array[Vector2i], road_cells: Array[Vector2i], road_cell_lookup: Dictionary
) -> void:
	if points.size() < 2:
		return
	for point_index: int in range(points.size() - 1):
		var start: Vector2i = points[point_index]
		var finish: Vector2i = points[point_index + 1]
		if start.y == finish.y:
			var step_x: int = 1 if finish.x >= start.x else -1
			for distance: int in range(abs(finish.x - start.x) + 1):
				var cell: Vector2i = Vector2i(start.x + step_x * distance, start.y)
				_append_road_cell(cell, road_cells, road_cell_lookup)
		elif start.x == finish.x:
			var step_y: int = 1 if finish.y >= start.y else -1
			for distance: int in range(abs(finish.y - start.y) + 1):
				var cell: Vector2i = Vector2i(start.x, start.y + step_y * distance)
				_append_road_cell(cell, road_cells, road_cell_lookup)


func _append_road_cell(
	cell: Vector2i, road_cells: Array[Vector2i], road_cell_lookup: Dictionary
) -> void:
	if road_cell_lookup.has(cell):
		return
	road_cell_lookup[cell] = true
	road_cells.append(cell)


func _draw_road_cells(road_cells: Array[Vector2i], road_cell_lookup: Dictionary) -> void:
	for road_cell: Vector2i in road_cells:
		var connection_mask: int = 0
		if road_cell_lookup.has(road_cell + Vector2i.UP):
			connection_mask = connection_mask | DIR_NORTH
		if road_cell_lookup.has(road_cell + Vector2i.RIGHT):
			connection_mask = connection_mask | DIR_EAST
		if road_cell_lookup.has(road_cell + Vector2i.DOWN):
			connection_mask = connection_mask | DIR_SOUTH
		if road_cell_lookup.has(road_cell + Vector2i.LEFT):
			connection_mask = connection_mask | DIR_WEST
		var road_tile: Vector2i = ROAD_STRAIGHT
		var transform: int = 0
		if connection_mask == (DIR_NORTH | DIR_SOUTH):
			road_tile = ROAD_STRAIGHT
		elif connection_mask == (DIR_EAST | DIR_WEST):
			road_tile = ROAD_STRAIGHT
			transform = ROTATE_90_CW
		elif connection_mask == (DIR_NORTH | DIR_EAST | DIR_SOUTH | DIR_WEST):
			road_tile = ROAD_CROSS
		elif connection_mask == (DIR_NORTH | DIR_SOUTH | DIR_EAST):
			road_tile = ROAD_TEE
		elif connection_mask == (DIR_NORTH | DIR_SOUTH | DIR_WEST):
			road_tile = ROAD_TEE
			transform = ROTATE_180
		elif connection_mask == (DIR_EAST | DIR_SOUTH | DIR_WEST):
			road_tile = ROAD_TEE
			transform = ROTATE_90_CW
		elif connection_mask == (DIR_NORTH | DIR_EAST | DIR_WEST):
			road_tile = ROAD_TEE
			transform = ROTATE_270_CW
		elif connection_mask == (DIR_EAST | DIR_SOUTH):
			road_tile = ROAD_CORNER
		elif connection_mask == (DIR_SOUTH | DIR_WEST):
			road_tile = ROAD_CORNER
			transform = ROTATE_90_CW
		elif connection_mask == (DIR_NORTH | DIR_WEST):
			road_tile = ROAD_CORNER
			transform = ROTATE_180
		elif connection_mask == (DIR_NORTH | DIR_EAST):
			road_tile = ROAD_CORNER
			transform = ROTATE_270_CW
		else:
			road_tile = ROAD_CAP
			if connection_mask == DIR_WEST:
				transform = ROTATE_90_CW
			elif connection_mask == DIR_NORTH:
				transform = ROTATE_180
			elif connection_mask == DIR_EAST:
				transform = ROTATE_270_CW
		_path_layer.set_cell(road_cell, 1, road_tile, transform)


func _place_bridges() -> void:
	# Bridge decks cover the north/south moat crossings.
	for cell_y: int in [43, 44, 45, 51, 52, 53]:
		_bridge_layer.set_cell(Vector2i(64, cell_y), 1, BRIDGE_DECK, ROTATE_90_CW)

	# The horizontal castle exits bridge the west and east moat arms.
	for cell_x: int in [59, 60, 61, 63, 65, 67, 68, 69]:
		_bridge_layer.set_cell(Vector2i(cell_x, 48), 1, BRIDGE_DECK)


func _place_castle() -> void:
	# Atlas platform border tiles form an exact five-by-five castle wall.
	for cell_x: int in range(63, 66):
		if cell_x != CASTLE_CENTER.x:
			_wall_layer.set_cell(Vector2i(cell_x, 46), 1, Vector2i(19, 0))
			_wall_layer.set_cell(Vector2i(cell_x, 50), 1, Vector2i(19, 2))
	for cell_y: int in range(47, 50):
		if cell_y != CASTLE_CENTER.y:
			_wall_layer.set_cell(Vector2i(62, cell_y), 1, Vector2i(18, 1))
			_wall_layer.set_cell(Vector2i(66, cell_y), 1, Vector2i(20, 1))

	_wall_layer.set_cell(Vector2i(62, 46), 1, Vector2i(18, 0))
	_wall_layer.set_cell(Vector2i(66, 46), 1, Vector2i(20, 0))
	_wall_layer.set_cell(Vector2i(62, 50), 1, Vector2i(18, 2))
	_wall_layer.set_cell(Vector2i(66, 50), 1, Vector2i(20, 2))

	# The courtyard path remains continuous through all four gates.
	for court_cell: Vector2i in [
		Vector2i(63, 47), Vector2i(65, 47), Vector2i(63, 49), Vector2i(65, 49)
	]:
		_building_layer.set_cell(court_cell, 1, WATCHTOWER)
	_building_layer.set_cell(Vector2i(65, 49), 1, CASTLE_KEEP)


func _place_distant_kingdom_gates() -> void:
	# Paired watchtowers mark both long north/south routes without blocking the road.
	for tower_cell: Vector2i in [
		Vector2i(62, 5), Vector2i(66, 5), Vector2i(62, 90), Vector2i(66, 90)
	]:
		_building_layer.set_cell(tower_cell, 1, WATCHTOWER)


func _place_tower_defense_area() -> void:
	_draw_platform_frame(TOWER_DEFENSE_BOUNDS, "east")

	# Watchtowers guard the S-bend lane and its entry point.
	for tower_cell: Vector2i in [
		Vector2i(10, 39),
		Vector2i(25, 39),
		Vector2i(10, 57),
		Vector2i(25, 57),
		Vector2i(18, 45),
		Vector2i(18, 52)
	]:
		_building_layer.set_cell(tower_cell, 1, WATCHTOWER)
	_detail_layer.set_cell(Vector2i(9, 48), 1, RED_PENNANT)


func _place_resource_valley() -> void:
	# Boulders make an irregular basin edge; this is intentionally not a second walled arena.
	for rock_cell: Vector2i in [
		Vector2i(102, 38),
		Vector2i(107, 37),
		Vector2i(114, 37),
		Vector2i(119, 39),
		Vector2i(100, 43),
		Vector2i(99, 46),
		Vector2i(99, 52),
		Vector2i(102, 57),
		Vector2i(108, 59),
		Vector2i(115, 58),
		Vector2i(120, 54),
		Vector2i(119, 45)
	]:
		_wall_layer.set_cell(rock_cell, 1, BOULDER_CLUSTER)

	# A separate arched cave-mouth tile makes the path destination read as a mine entrance.
	_building_layer.set_cell(Vector2i(115, 39), 1, CAVE_ENTRANCE)

	# Three distinct Kenney gem tiles mark resources in the valley.
	for deposit: Vector2i in [
		Vector2i(105, 42), Vector2i(116, 42), Vector2i(108, 54), Vector2i(117, 53)
	]:
		var gem_variant: int = abs(deposit.x + deposit.y) % RESOURCE_GEMS.size()
		_building_layer.set_cell(deposit, 1, RESOURCE_GEMS[gem_variant])

	# Mining kit and haul-out props use the atlas's mining cart, rail, pickaxe, crate, and coin cells.
	for rail_y: int in range(49, 52):
		_building_layer.set_cell(Vector2i(112, rail_y), 1, RAIL_TRACK)
	_building_layer.set_cell(Vector2i(112, 49), 1, MINECART)
	_detail_layer.set_cell(Vector2i(106, 51), 1, PICKAXE)
	_detail_layer.set_cell(Vector2i(118, 48), 1, PICKAXE)
	_detail_layer.set_cell(Vector2i(110, 46), 1, GOLD_PILE)
	_detail_layer.set_cell(Vector2i(105, 55), 1, COIN_POUCH)
	for crate_cell: Vector2i in [Vector2i(104, 45), Vector2i(114, 47), Vector2i(110, 55)]:
		_detail_layer.set_cell(crate_cell, 1, SUPPLY_CRATE)


func _draw_platform_frame(bounds: Rect2i, open_side: String) -> void:
	var left: int = bounds.position.x
	var top: int = bounds.position.y
	var right: int = left + bounds.size.x - 1
	var bottom: int = top + bounds.size.y - 1
	for cell_x: int in range(left + 1, right):
		_wall_layer.set_cell(Vector2i(cell_x, top), 1, Vector2i(19, 0))
		_wall_layer.set_cell(Vector2i(cell_x, bottom), 1, Vector2i(19, 2))
	for cell_y: int in range(top + 1, bottom):
		if not (open_side == "west" and cell_y == CASTLE_CENTER.y):
			_wall_layer.set_cell(Vector2i(left, cell_y), 1, Vector2i(18, 1))
		if not (open_side == "east" and cell_y == CASTLE_CENTER.y):
			_wall_layer.set_cell(Vector2i(right, cell_y), 1, Vector2i(20, 1))
	_wall_layer.set_cell(Vector2i(left, top), 1, Vector2i(18, 0))
	_wall_layer.set_cell(Vector2i(right, top), 1, Vector2i(20, 0))
	_wall_layer.set_cell(Vector2i(left, bottom), 1, Vector2i(18, 2))
	_wall_layer.set_cell(Vector2i(right, bottom), 1, Vector2i(20, 2))


func _place_flora() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261220

	for grass_index: int in range(1100):
		var grass_cell: Vector2i = Vector2i(
			rng.randi_range(1, MAP_COLUMNS - 2), rng.randi_range(1, MAP_ROWS - 2)
		)
		if _is_reserved_cell(grass_cell) or rng.randi_range(0, 3) == 0:
			continue
		var grass_tile: Vector2i = Vector2i(rng.randi_range(5, 7), 0)
		_flora_layer.set_cell(grass_cell, 1, grass_tile)

	for tree_index: int in range(700):
		var tree_cell: Vector2i = Vector2i(
			rng.randi_range(2, MAP_COLUMNS - 3), rng.randi_range(2, MAP_ROWS - 3)
		)
		if _is_reserved_cell(tree_cell) or rng.randi_range(0, 3) != 0:
			continue
		var tree_tile: Vector2i = Vector2i(rng.randi_range(0, 5), 1)
		_flora_layer.set_cell(tree_cell, 1, tree_tile)


func _is_reserved_cell(cell: Vector2i) -> bool:
	var outside_map: bool = cell.x < 0 or cell.x >= MAP_COLUMNS or cell.y < 0 or cell.y >= MAP_ROWS
	var river_or_main_road: bool = cell.x >= 62 and cell.x <= 66
	var near_castle_moat: bool = (
		abs(cell.x - CASTLE_CENTER.x) <= 6 and abs(cell.y - CASTLE_CENTER.y) <= 6
	)
	var in_tower_defense_area: bool = (
		cell.x >= TOWER_DEFENSE_BOUNDS.position.x - 1
		and cell.x <= TOWER_DEFENSE_BOUNDS.position.x + TOWER_DEFENSE_BOUNDS.size.x
		and cell.y >= TOWER_DEFENSE_BOUNDS.position.y - 1
		and cell.y <= TOWER_DEFENSE_BOUNDS.position.y + TOWER_DEFENSE_BOUNDS.size.y
	)
	var in_resource_valley: bool = (
		cell.x >= RESOURCE_VALLEY_BOUNDS.position.x - 1
		and cell.x <= RESOURCE_VALLEY_BOUNDS.position.x + RESOURCE_VALLEY_BOUNDS.size.x
		and cell.y >= RESOURCE_VALLEY_BOUNDS.position.y - 1
		and cell.y <= RESOURCE_VALLEY_BOUNDS.position.y + RESOURCE_VALLEY_BOUNDS.size.y
	)
	var on_lateral_route: bool = abs(cell.y - CASTLE_CENTER.y) <= 2
	return (
		outside_map
		or river_or_main_road
		or near_castle_moat
		or in_tower_defense_area
		or in_resource_valley
		or on_lateral_route
	)
