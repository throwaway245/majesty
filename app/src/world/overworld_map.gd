class_name OverworldMap
extends Node2D

signal building_placed(building_name: String, cell: Vector2i)
signal building_destroyed(building_name: String, cell: Vector2i)
signal building_rejected(reason: String)
signal pipe_placed(cell: Vector2i)
signal pipe_destroyed(cell: Vector2i)
## Emitted when the player places a Watchtower, with its world position, so
## the wave director can start shooting from it.
signal defense_tower_placed(world_position: Vector2)
## Emitted when a player-placed Watchtower is demolished, so the wave
## director can take it off the firing line.
signal defense_tower_removed(world_position: Vector2)
signal trade_wagon_home
signal build_cursor_changed(
	outline_rect: Rect2,
	preview_rect: Rect2,
	is_valid: bool,
	atlas_tile_id: int,
	has_preview: bool
)
## Emitted when a click gathers from a terrain resource node.
signal resource_gathered(resource_type: String, amount: int, at: Vector2)
## Emitted when the cursor hovers (or leaves) a clickable terrain resource.
signal resource_hover_changed(
	has_target: bool,
	screen_center: Vector2,
	screen_radius: float,
	resource_type: String,
	caption: String,
	tint: Color
)

const TILE_SIZE: int = 16
const MAP_COLUMNS: int = 128
const MAP_ROWS: int = 96
const MAP_PIXEL_SIZE: Vector2 = Vector2(2048.0, 1536.0)
const ATLAS_COLUMNS: int = 49
const ATLAS_ROWS: int = 22
const ATLAS_SEPARATION: int = 1
const BORDERLESS_SPRITE_SOURCE_ID: int = 1
const OUTLINED_SPRITE_SOURCE_ID: int = 2
const FOG_SOURCE_ID: int = 3
const PIPE_TILES_SOURCE_ID: int = 4
const OUTLINED_ATLAS_PATH: String = (
	"res://assets/kenney-1bit-pack/Tilesheet/" + "colored-outlined-18.png"
)
# Fog-of-war reveal sources are deliberately narrow. Only these tiles clear
# fog (each in its own radius): castle tiles, castle-bridge deck tiles, and
# buildings placed on the western tower-defense side or the eastern (right)
# side of the map. Roads never reveal fog — not the north-south trade route,
# not the defense road, not the east-west stub — and neither do scenery,
# terrain resources or deposits: you light up new ground by building on it.
const BUILDING_REVEAL_RADIUS: int = 5
const CASTLE_REVEAL_RADIUS: int = 6
const BRIDGE_REVEAL_RADIUS: int = 3
const FOG_COLOR: Color = Color("#080a0e")
const COLORED_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored.png"
const PIPE_TILES_PATH: String = "res://assets/pipes/pipe_tiles.png"
const PIPE_TILE_COUNT: int = 5
const TRANSPARENT_ATLAS_PATH: String = (
	"res://assets/kenney-1bit-pack/Tilesheet/" + "colored-transparent.png"
)
const TRADE_WAGON_TEXTURE_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
const TRADE_HORSE_TILE_ID: int = 371
const TRADE_CART_TILE_ID: int = 1039
# Castle dressing: extra outlined sprites placed freely (not grid aligned)
# around the keep and walls to make the castle read as a built-up stronghold.
const CASTLE_DRESSING_Z: int = 6
const CASTLE_DRESSING_TINT: Color = Color(1.0, 1.0, 1.0, 1.0)
const CASTLE_ROOF_TILE_ID: int = 934
const CASTLE_BANNER_TILE_ID: int = 409
const CASTLE_PENNANT_TILE_ID: int = 458
const CASTLE_BRAZIER_TILE_ID: int = 740
const CASTLE_TORCH_TILE_ID: int = 739
# Outlined heart sprites from the same 18px atlas: 529 is the full heart, 530
# its hollow outline, and 531/532 are the half-filled variants (kept for later
# partial-damage states).
const HEART_FULL_TILE_ID: int = 529
const HEART_EMPTY_TILE_ID: int = 530
const HEART_SPRITE_SIZE: float = 18.0
const HEART_SPRITE_SPACING: float = 23.0
const HEART_SPRITE_OFFSET: Vector2 = Vector2(0.0, -62.0)
const HEART_LOST_TINT: Color = Color(0.62, 0.56, 0.60, 0.9)
# A black, semi-transparent copy of each heart is drawn just below it as a
# cast shadow on the castle wall.
const HEART_SHADOW_OFFSET: Vector2 = Vector2(0.0, 7.5)
const HEART_SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.42)
const HEART_SHADOW_Z: int = 11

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
const RED_PENNANT: Vector2i = Vector2i(17, 9)  # Atlas #0458.
# Existing Kenney rubble mounds and boulder clusters compose the mountain ridge.
const MOUNTAIN_TILES: Array[Vector2i] = [
	Vector2i(16, 12), Vector2i(5, 2), Vector2i(17, 12), Vector2i(19, 1)
]
const FOREST_TREE_TILES: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(4, 1), Vector2i(3, 2), Vector2i(4, 2)
]

const TOWER_DEFENSE_BOUNDS: Rect2i = Rect2i(38, 36, 22, 24)
# Suggested tower pads in the arena. They start EMPTY — no watchtowers are
# pre-placed; the player buys and builds them (Watchtower tool, key 7).
const TOWER_DEFENSE_SITES: Array[Vector2i] = [
	Vector2i(41, 39),
	Vector2i(56, 39),
	Vector2i(41, 57),
	Vector2i(56, 57),
	Vector2i(49, 45),
	Vector2i(49, 52),
]
const RESOURCE_VALLEY_BOUNDS: Rect2i = Rect2i(68, 36, 22, 24)
const IRON_RESOURCE_CELLS: Array[Vector2i] = [
	Vector2i(75, 41), Vector2i(76, 41), Vector2i(82, 45),
	Vector2i(83, 45), Vector2i(76, 53), Vector2i(77, 53)
]
const GOLD_RESOURCE_CELLS: Array[Vector2i] = [
	Vector2i(82, 41), Vector2i(83, 41), Vector2i(83, 52),
	Vector2i(84, 52), Vector2i(73, 55), Vector2i(74, 55)
]
# The intake dock sits at the eastern (right-hand) end of the castle bridge,
# marked by the red industrial pipe sprite; pipes must reach this tile.
const PIPE_INTAKE_CELL: Vector2i = Vector2i(69, 48)
const PIPE_INTAKE_ATLAS_ID: int = 596  # "Red industrial pipe" from the pack.
const PIPE_BRIDGE_DOCKS: Array[Vector2i] = [PIPE_INTAKE_CELL]
const PIPE_DIRECTIONS: Array[Vector2i] = [
	Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT
]
const PIPE_OVERLAY_SCRIPT: GDScript = preload("res://src/game/pipe_overlay.gd")
const RESOURCE_NODE_SCRIPT: GDScript = preload("res://src/game/resource_node.gd")
# Clickable terrain resources sit on the eastern (industry) side of the level.
const RESOURCE_NODE_TINTS: Dictionary = {
	"wood": Color("#ffffff"),
	"stone": Color("#d3dae0"),
	"food": Color("#ffd98f"),
	"iron": Color("#aeb9c2"),
	"gold": Color("#ffe17a"),
	"water": Color("#8fd6ef"),
}
const RESOURCE_NODE_FOREST_TILES: Array[int] = [0, 1, 2, 3, 4, 5]
# Keep a clear rim around the valley mouth and the trade road so clicks near
# the bridge always belong to the bridge.
const RESOURCE_NODE_EXCLUSION_ROWS: int = 1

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
var _fog_layer: TileMapLayer
var _selected_building_name: String = ""
var _selected_building_atlas_cell: Vector2i = Vector2i.ZERO
var _hovered_cell: Vector2i = Vector2i(-1, -1)
var _hovered_cell_valid: bool = false
var _hovered_preview_cell: Vector2i = Vector2i(-1, -1)
var _has_hovered_cell: bool = false
var _revealed_cells: Array[Vector2i] = []
var _revealed_cell_lookup: Dictionary = {}
## Cells of player-placed Watchtowers (the only defense towers that exist).
var _defense_tower_cells: Array[Vector2i] = []
## Player-placed buildings by cell (name). Only these can be demolished;
## castle/gate fixtures placed by the map itself are never tracked here.
var _placed_buildings: Dictionary = {}
var _pipe_cells: Dictionary = {}
var _pipe_packets: Array[Dictionary] = []
var _pipe_overlay: Node2D
var _last_pipe_drag_cell: Vector2i = Vector2i(-1, -1)
var _last_destroy_drag_cell: Vector2i = Vector2i(-1, -1)
var _resource_economy: Node
var _castle_hearts: Node2D
var _castle_heart_sprites: Array[Sprite2D] = []
var _castle_heart_shadows: Array[Sprite2D] = []
var _trade_wagon: Node2D
var _trade_wagon_tween: Tween
var _click_command: RefCounted
var _enemy_targeting: Node2D
var _resource_nodes: Array[Node2D] = []
var _resource_node_lookup: Dictionary = {}
var _hovered_resource_node: Node2D
var _resource_nodes_built: bool = false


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
	_fog_layer = _make_layer("Opaque Fog of War", 8)
	_fill_ground()
	_place_zone_floors()
	_place_waterways()
	_place_paths()
	_place_bridges()
	_place_castle()
	_place_distant_kingdom_gates()
	_place_tower_defense_area()
	_place_resource_valley()
	_place_resource_mountains()
	_place_flora()
	_place_tower_forest()
	_place_resource_deposits()
	_apply_fog_of_war()
	_pipe_overlay = PIPE_OVERLAY_SCRIPT.new() as Node2D
	_pipe_overlay.name = "ResourcePipeOverlay"
	_pipe_overlay.z_index = 6
	add_child(_pipe_overlay)
	_pipe_overlay.call("configure", _ground_layer, _tile_set)
	_refresh_pipe_network()
	_create_castle_hearts_display()
	_create_trade_wagon()
	_place_resource_nodes()


func configure_economy(economy: Node) -> void:
	_resource_economy = economy


func configure_click_command(click_command: RefCounted) -> void:
	_click_command = click_command


## Lets build placement yield to the click verbs when the cursor is over a
## raider, so a click on an enemy always strikes instead of laying a building.
func configure_enemy_targeting(targeting: Node2D) -> void:
	_enemy_targeting = targeting


func get_click_command() -> RefCounted:
	return _click_command


func get_resource_nodes() -> Array[Node2D]:
	return _resource_nodes


## Registers one clickable terrain resource. Each node is a plain Node2D with a
## child sprite; its pick radius is measured from the node's center.
func _register_resource_node(resource_type: String, cell: Vector2i, sprite: Sprite2D) -> Node2D:
	var node: Node2D = RESOURCE_NODE_SCRIPT.new() as Node2D
	var tint: Color = RESOURCE_NODE_TINTS.get(resource_type, Color.WHITE) as Color
	node.name = "%sNode_%d_%d" % [resource_type.capitalize(), cell.x, cell.y]
	node.set("resource_type", resource_type)
	node.call("configure_node", resource_type, TILE_SIZE, tint)
	node.position = _ground_layer.to_global(_ground_layer.map_to_local(cell))
	node.z_index = 7
	add_child(node)
	node.call("register_visual", sprite)
	_resource_node_lookup[cell] = node
	_resource_nodes.append(node)
	return node


## Re-homes an existing deposit sprite onto a clickable node so the art on the
## map and the clickable resource are the same object.
func _adopt_deposit_sprite(resource_type: String, cell: Vector2i, sprite: Sprite2D) -> Node2D:
	var node: Node2D = _register_resource_node(resource_type, cell, sprite)
	sprite.get_parent().remove_child(sprite)
	sprite.position = Vector2.ZERO
	# The node carries z_index 7; the deposit sprite's own z_index 7 was meant
	# for when it hung directly under the map. Keeping both would stack to 14
	# and draw the deposit on top of the fog layer (z_index 8).
	sprite.z_index = 0
	node.add_child(sprite)
	return node


func _place_resource_nodes() -> void:
	if _resource_nodes_built:
		return
	_resource_nodes_built = true
	_adopt_existing_deposits()
	_place_valley_common_nodes()
	_place_meadow_and_water_nodes()
	_place_valley_reserve_nodes()


## Iron and gold outcrops are already sprites on the map; make them clickable.
func _adopt_existing_deposits() -> void:
	for resource_type: String in ["iron", "gold"]:
		var prefix: String = "%sDeposit_" % resource_type.capitalize()
		for child: Node in get_children():
			if not (child is Sprite2D) or not child.name.begins_with(prefix):
				continue
			var sprite: Sprite2D = child as Sprite2D
			var cell: Vector2i = _ground_layer.local_to_map(_ground_layer.to_local(sprite.position))
			_adopt_deposit_sprite(resource_type, cell, sprite)


## Places a clickable node over existing map art (trees, boulders, water).
func _place_node_over_scenery(
	resource_type: String, cell: Vector2i, atlas_texture: AtlasTexture, scale_factor: float
) -> Node2D:
	if _resource_nodes_built and _resource_node_lookup.has(cell):
		return _resource_node_lookup[cell] as Node2D
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "%sScenery" % resource_type.capitalize()
	sprite.texture = atlas_texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(scale_factor, scale_factor)
	var node: Node2D = _register_resource_node(resource_type, cell, sprite)
	node.add_child(sprite)
	# Terrain resources are scenery: they never clear fog on their own.
	return node


func _place_valley_common_nodes() -> void:
	# A handful of hand-placed anchors keep the important valleys clickable; the
	# rest of the nodes are picked from the actual tree/rock/water art below.
	_place_configured_tree_nodes()
	_place_configured_rock_nodes()


func _place_configured_tree_nodes() -> void:
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	var placed: int = 0
	for cell_y: int in range(RESOURCE_VALLEY_BOUNDS.position.y + 2, RESOURCE_VALLEY_BOUNDS.position.y + RESOURCE_VALLEY_BOUNDS.size.y - 2):
		for cell_x: int in range(RESOURCE_VALLEY_BOUNDS.position.x + 2, RESOURCE_VALLEY_BOUNDS.position.x + RESOURCE_VALLEY_BOUNDS.size.x - 2):
			if placed >= 8:
				return
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if not _is_clickable_tree_cell(cell):
				continue
			var texture: AtlasTexture = _outlined_atlas_texture(atlas, _flora_layer.get_cell_atlas_coords(cell))
			_place_node_over_scenery("wood", cell, texture, 1.0)
			placed += 1


func _place_configured_rock_nodes() -> void:
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	var placed: int = 0
	for cell_y: int in range(RESOURCE_VALLEY_BOUNDS.position.y + 1, RESOURCE_VALLEY_BOUNDS.position.y + RESOURCE_VALLEY_BOUNDS.size.y - 1):
		for cell_x: int in range(RESOURCE_VALLEY_BOUNDS.position.x + 1, RESOURCE_VALLEY_BOUNDS.position.x + RESOURCE_VALLEY_BOUNDS.size.x - 1):
			if placed >= 8:
				return
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if not _is_clickable_rock_cell(cell):
				continue
			var texture: AtlasTexture = _outlined_atlas_texture(atlas, _wall_layer.get_cell_atlas_coords(cell))
			_place_node_over_scenery("stone", cell, texture, 1.0)
			placed += 1


func _place_meadow_and_water_nodes() -> void:
	# Food groves and water wells are denser near the terrace edge so the
	# player always has a clickable node in view while building.
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	var meadow_cells: Array[Vector2i] = _collect_meadow_tree_cells()
	for meadow_index: int in range(mini(6, meadow_cells.size())):
		var cell: Vector2i = meadow_cells[meadow_index]
		var texture: AtlasTexture = _outlined_atlas_texture(atlas, _flora_layer.get_cell_atlas_coords(cell))
		_place_node_over_scenery("food", cell, texture, 1.0)
	var water_cells: Array[Vector2i] = _collect_water_cells()
	for water_index: int in range(mini(4, water_cells.size())):
		var cell: Vector2i = water_cells[water_index]
		var texture: AtlasTexture = _outlined_atlas_texture(atlas, _water_layer.get_cell_atlas_coords(cell))
		_place_node_over_scenery("water", cell, texture, 1.0)


func _place_valley_reserve_nodes() -> void:
	# Fallback anchors in case the valley is sparse: a few guaranteed nodes so
	# the feature is always demonstrable on the test map.
	if _resource_node_lookup.is_empty():
		var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
		var fallback_cells: Array[Vector2i] = [
			Vector2i(72, 44), Vector2i(79, 47), Vector2i(86, 51)
		]
		for cell: Vector2i in fallback_cells:
			var texture: AtlasTexture = _outlined_atlas_texture(atlas, FOREST_TREE_TILES[0])
			_place_node_over_scenery("wood", cell, texture, 1.0)


func _is_clickable_tree_cell(cell: Vector2i) -> bool:
	if _resource_node_lookup.has(cell) or _is_resource_deposit_cell(cell):
		return false
	if cell.y == CASTLE_CENTER.y and cell.x <= RESOURCE_VALLEY_BOUNDS.position.x + 6:
		return false
	if _flora_layer.get_cell_source_id(cell) != OUTLINED_SPRITE_SOURCE_ID:
		return false
	return FOREST_TREE_TILES.has(_flora_layer.get_cell_atlas_coords(cell))


func _is_clickable_rock_cell(cell: Vector2i) -> bool:
	if _resource_node_lookup.has(cell) or _is_resource_deposit_cell(cell):
		return false
	if cell.y == CASTLE_CENTER.y and cell.x <= RESOURCE_VALLEY_BOUNDS.position.x + 6:
		return false
	if _wall_layer.get_cell_source_id(cell) != OUTLINED_SPRITE_SOURCE_ID:
		return false
	var atlas_cell: Vector2i = _wall_layer.get_cell_atlas_coords(cell)
	return MOUNTAIN_TILES.has(atlas_cell) or atlas_cell == BOULDER_CLUSTER


func _collect_meadow_tree_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var valley_left: int = RESOURCE_VALLEY_BOUNDS.position.x
	for cell_y: int in range(CASTLE_CENTER.y - 9, CASTLE_CENTER.y - 3):
		for cell_x: int in range(valley_left - 1, valley_left + 6):
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if _resource_node_lookup.has(cell):
				continue
			if _flora_layer.get_cell_source_id(cell) != OUTLINED_SPRITE_SOURCE_ID:
				continue
			if not FOREST_TREE_TILES.has(_flora_layer.get_cell_atlas_coords(cell)):
				continue
			cells.append(cell)
	return cells


func _collect_water_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var valley_left: int = RESOURCE_VALLEY_BOUNDS.position.x
	for cell_y: int in range(CASTLE_CENTER.y + 4, CASTLE_CENTER.y + 11):
		for cell_x: int in range(valley_left - 1, valley_left + 8):
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if _resource_node_lookup.has(cell):
				continue
			if _water_layer.get_cell_source_id(cell) < 0:
				continue
			cells.append(cell)
	return cells


func _outlined_atlas_texture(atlas: Texture2D, atlas_cell: Vector2i) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = atlas
	texture.region = Rect2(float(atlas_cell.x * 18), float(atlas_cell.y * 18), 18.0, 18.0)
	return texture


func get_resource_node_at(world_position: Vector2) -> Node2D:
	if _resource_nodes.is_empty():
		return null
	var best_node: Node2D = null
	var best_ratio: float = INF
	for node_variant: Variant in _resource_nodes:
		var node: Node2D = node_variant as Node2D
		if not is_instance_valid(node):
			continue
		if not bool(node.call("contains_point", world_position)):
			continue
		var radius: float = float(node.get("hit_radius"))
		var ratio: float = node.global_position.distance_to(world_position) / maxf(1.0, radius)
		if ratio < best_ratio:
			best_ratio = ratio
			best_node = node
	return best_node


## Applies a click on the terrain. Returns the amount gathered (0 if nothing).
func gather_resource_at(world_position: Vector2) -> int:
	var node: Node2D = get_resource_node_at(world_position)
	if node == null:
		return 0
	var resource_type: String = str(node.get("resource_type"))
	var yield_amount: int = 1
	if _click_command != null:
		yield_amount = int(_click_command.call("get_gather_yield", resource_type))
	var gathered: int = int(node.call("harvest", yield_amount))
	if gathered <= 0:
		return 0
	if _resource_economy != null:
		_resource_economy.call("add_resource", resource_type, gathered)
	resource_gathered.emit(resource_type, gathered, node.global_position)
	return gathered


## Keeps the resource hover reticle in sync with the cursor.
func _update_resource_hover() -> void:
	var target: Node2D = null
	var viewport_position: Vector2 = get_viewport().get_mouse_position()
	if Rect2(Vector2.ZERO, get_viewport_rect().size).has_point(viewport_position):
		target = get_resource_node_at(get_global_mouse_position())
	if target == _hovered_resource_node:
		if target != null:
			_reemit_resource_hover(target)
		return
	_hovered_resource_node = target
	if target == null:
		resource_hover_changed.emit(false, Vector2.ZERO, 0.0, "", "", Color.WHITE)
		return
	_reemit_resource_hover(target)


func _reemit_resource_hover(node: Node2D) -> void:
	var resource_type: String = str(node.get("resource_type"))
	var radius_px: float = float(node.get("hit_radius"))
	var camera_scale: float = _get_viewport_camera_scale()
	var screen_center: Vector2 = get_viewport().get_canvas_transform() * node.global_position
	var tint: Color = RESOURCE_NODE_TINTS.get(resource_type, Color.WHITE) as Color
	var caption: String = str(node.call("describe_hover"))
	resource_hover_changed.emit(
		true, screen_center, radius_px * camera_scale, resource_type, caption, tint
	)


func _get_viewport_camera_scale() -> float:
	var canvas_transform: Transform2D = get_viewport().get_canvas_transform()
	return maxf(0.001, canvas_transform.get_scale().x)


## The castle's three hearts are drawn as the pack's own outlined heart
## sprites (full heart for a remaining heart, hollow outline for a spent one)
## instead of a text label of heart glyphs.
func _create_castle_hearts_display() -> void:
	_castle_hearts = Node2D.new()
	_castle_hearts.name = "CastleHearts"
	_castle_hearts.position = _ground_layer.map_to_local(CASTLE_CENTER) + HEART_SPRITE_OFFSET
	_castle_hearts.z_index = 12
	add_child(_castle_hearts)
	for heart_index: int in range(3):
		# The shadow is created first so it draws underneath its heart.
		var shadow: Sprite2D = Sprite2D.new()
		shadow.name = "CastleHeartShadow%d" % heart_index
		shadow.texture = _heart_atlas_texture(HEART_FULL_TILE_ID)
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shadow.position = Vector2(
			(float(heart_index) - 1.0) * HEART_SPRITE_SPACING, 0.0
		) + HEART_SHADOW_OFFSET
		shadow.modulate = HEART_SHADOW_COLOR
		shadow.z_index = HEART_SHADOW_Z - 12
		_castle_hearts.add_child(shadow)
		_castle_heart_shadows.append(shadow)
		var heart: Sprite2D = Sprite2D.new()
		heart.name = "CastleHeart%d" % heart_index
		heart.texture = _heart_atlas_texture(HEART_FULL_TILE_ID)
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.position = Vector2(
			(float(heart_index) - 1.0) * HEART_SPRITE_SPACING, 0.0
		)
		_castle_hearts.add_child(heart)
		_castle_heart_sprites.append(heart)


func _heart_atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load(OUTLINED_ATLAS_PATH) as Texture2D
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(
		float(column * 18), float(row * 18), HEART_SPRITE_SIZE, HEART_SPRITE_SIZE
	)
	return texture


func _create_trade_wagon() -> void:
	_trade_wagon = Node2D.new()
	_trade_wagon.name = "FarAwayKingdomTradeWagon"
	_trade_wagon.z_index = 13
	_trade_wagon.visible = false
	_trade_wagon.position = _ground_layer.map_to_local(Vector2i(67, CASTLE_CENTER.y))
	add_child(_trade_wagon)
	var cart: Sprite2D = Sprite2D.new()
	cart.name = "CargoCart"
	cart.texture = _trade_atlas_texture(TRADE_CART_TILE_ID)
	cart.position = Vector2(0, 9)
	cart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trade_wagon.add_child(cart)
	var horse: Sprite2D = Sprite2D.new()
	horse.name = "CaravanHorse"
	horse.texture = _trade_atlas_texture(TRADE_HORSE_TILE_ID)
	horse.position = Vector2(0, -8)
	horse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trade_wagon.add_child(horse)


func _trade_atlas_texture(tile_id: int) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = load(TRADE_WAGON_TEXTURE_PATH) as Texture2D
	var column: int = tile_id % ATLAS_COLUMNS
	var row: int = int(tile_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(column * 17), float(row * 17), TILE_SIZE, TILE_SIZE)
	return texture


func dispatch_trade_wagon() -> void:
	if _trade_wagon == null:
		return
	if _trade_wagon_tween != null and _trade_wagon_tween.is_running():
		_trade_wagon_tween.kill()
	_trade_wagon.position = _ground_layer.map_to_local(Vector2i(67, CASTLE_CENTER.y))
	_trade_wagon.visible = true
	var northern_destination: Vector2 = _ground_layer.map_to_local(Vector2i(67, 37))
	_trade_wagon_tween = create_tween()
	_trade_wagon_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_trade_wagon_tween.tween_property(_trade_wagon, "position", northern_destination, 3.0)


func return_trade_wagon() -> void:
	if _trade_wagon == null or not _trade_wagon.visible:
		trade_wagon_home.emit()
		return
	if _trade_wagon_tween != null and _trade_wagon_tween.is_running():
		_trade_wagon_tween.kill()
	var castle_destination: Vector2 = _ground_layer.map_to_local(Vector2i(67, CASTLE_CENTER.y))
	_trade_wagon_tween = create_tween()
	_trade_wagon_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_trade_wagon_tween.tween_property(_trade_wagon, "position", castle_destination, 3.0)
	_trade_wagon_tween.finished.connect(_on_trade_wagon_returned)


func _on_trade_wagon_returned() -> void:
	if _trade_wagon != null:
		_trade_wagon.visible = false
	trade_wagon_home.emit()


func set_castle_hearts(hearts: int) -> void:
	if _castle_hearts == null:
		return
	for heart_index: int in range(_castle_heart_sprites.size()):
		var heart: Sprite2D = _castle_heart_sprites[heart_index]
		var is_alive: bool = heart_index < hearts
		var texture: AtlasTexture = _heart_atlas_texture(
			HEART_FULL_TILE_ID if is_alive else HEART_EMPTY_TILE_ID
		)
		heart.texture = texture
		heart.modulate = Color.WHITE if is_alive else HEART_LOST_TINT
		# Keep the shadow the same shape as the heart that casts it.
		if heart_index < _castle_heart_shadows.size():
			_castle_heart_shadows[heart_index].texture = texture


## True when fog of war has been cleared from a cell (by the castle, a
## castle bridge, or a placed building).
func is_cell_revealed(cell: Vector2i) -> bool:
	return _revealed_cell_lookup.has(cell)


func get_map_size() -> Vector2:
	return MAP_PIXEL_SIZE


func get_map_center() -> Vector2:
	return MAP_PIXEL_SIZE * 0.5


func get_enemy_route() -> Array[Vector2]:
	var route: Array[Vector2] = []
	var spawn_cell: Vector2i = Vector2i(TOWER_DEFENSE_BOUNDS.position.x - 3, CASTLE_CENTER.y)
	route.append(_ground_layer.map_to_local(spawn_cell))
	var waypoints: Array[Vector2i] = _get_defense_route_waypoints()
	for waypoint_index: int in range(1, waypoints.size()):
		route.append(_ground_layer.map_to_local(waypoints[waypoint_index]))
	return route


## Registers a player-placed Watchtower as a live defense tower and tells
## the wave director where it stands. Only build-zone cells count, so castle
## courtyard turrets and the distant gate watchtowers (scenery fixtures)
## never become shooting towers.
func register_defense_tower(cell: Vector2i) -> void:
	if _defense_tower_cells.has(cell) or not _is_build_zone_cell(cell):
		return
	_defense_tower_cells.append(cell)
	defense_tower_placed.emit(_ground_layer.map_to_local(cell))


func get_defense_tower_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for tower_cell: Vector2i in _defense_tower_cells:
		positions.append(_ground_layer.map_to_local(tower_cell))
	return positions


## Removes a demolished Watchtower from the live defense towers.
func unregister_defense_tower(cell: Vector2i) -> void:
	if not _defense_tower_cells.has(cell):
		return
	_defense_tower_cells.erase(cell)
	defense_tower_removed.emit(_ground_layer.map_to_local(cell))


## Remembers a building the PLAYER placed (never map fixtures), so it can
## be demolished later. Called by the placement input path only.
func _track_player_building(building_name: String, cell: Vector2i) -> void:
	_placed_buildings[cell] = building_name


func _is_demolishable_cell(cell: Vector2i) -> bool:
	return _placed_buildings.has(cell) or _pipe_cells.has(cell)


## Demolishes whatever the player placed on a cell: a tracked building
## (full build-cost refund; a Watchtower also leaves the firing line) or a
## pipe segment. Map fixtures (castle, gates) are never demolishable.
## Returns true when something was actually destroyed.
func destroy_at(cell: Vector2i) -> bool:
	if _placed_buildings.has(cell):
		var building_name: String = str(_placed_buildings[cell])
		_placed_buildings.erase(cell)
		_building_layer.erase_cell(cell)
		if building_name == "Watchtower":
			unregister_defense_tower(cell)
		if _resource_economy != null:
			for resource_variant: Variant in _building_costs(building_name).keys():
				var resource_type: String = str(resource_variant)
				_resource_economy.call(
					"add_resource", resource_type,
					int(_building_costs(building_name)[resource_type])
				)
		building_destroyed.emit(building_name, cell)
		_refresh_pipe_network()
		_update_build_cursor()
		return true
	if _pipe_cells.has(cell):
		_pipe_cells.erase(cell)
		pipe_destroyed.emit(cell)
		building_destroyed.emit("Pipe", cell)
		_refresh_pipe_network()
		_update_build_cursor()
		return true
	return false


func _destroy_drag_to(cell: Vector2i) -> void:
	if _last_destroy_drag_cell.x < 0:
		destroy_at(cell)
		_last_destroy_drag_cell = cell
		return
	var cursor_cell: Vector2i = _last_destroy_drag_cell
	while cursor_cell != cell:
		var horizontal_distance: int = abs(cell.x - cursor_cell.x)
		var vertical_distance: int = abs(cell.y - cursor_cell.y)
		if horizontal_distance >= vertical_distance and horizontal_distance > 0:
			cursor_cell.x += signi(cell.x - cursor_cell.x)
		else:
			cursor_cell.y += signi(cell.y - cursor_cell.y)
		destroy_at(cursor_cell)
	_last_destroy_drag_cell = cell


func _get_defense_route_waypoints() -> Array[Vector2i]:
	var defense_left: int = TOWER_DEFENSE_BOUNDS.position.x
	var defense_right: int = defense_left + TOWER_DEFENSE_BOUNDS.size.x - 1
	return [
		Vector2i(0, CASTLE_CENTER.y),
		Vector2i(defense_left + 2, CASTLE_CENTER.y),
		Vector2i(defense_left + 2, 40),
		Vector2i(defense_left + 6, 40),
		Vector2i(defense_left + 6, 55),
		Vector2i(defense_left + 10, 55),
		Vector2i(defense_left + 10, 42),
		Vector2i(defense_left + 14, 42),
		Vector2i(defense_left + 14, 54),
		Vector2i(defense_left + 18, 54),
		Vector2i(defense_left + 18, 41),
		Vector2i(defense_right - 1, 41),
		Vector2i(defense_right - 1, CASTLE_CENTER.y),
		Vector2i(defense_right, CASTLE_CENTER.y),
	]


func _process(_delta: float) -> void:
	_update_build_cursor()
	_update_resource_hover()


## Build placement must yield when the click is meant for a click verb.
func _is_click_verb_target() -> bool:
	var world_position: Vector2 = get_global_mouse_position()
	if get_resource_node_at(world_position) != null:
		return true
	if _enemy_targeting != null:
		return not (_enemy_targeting.call("find_enemy_at", world_position) as Dictionary).is_empty()
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			# Right-click demolishes a placed building or pipe segment with
			# any tool (or none) selected. A miss is a silent no-op.
			if mouse_event.pressed and destroy_at(_get_mouse_map_cell()):
				get_viewport().set_input_as_handled()
			return
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if not mouse_event.pressed:
			_last_pipe_drag_cell = Vector2i(-1, -1)
			_last_destroy_drag_cell = Vector2i(-1, -1)
			return
	elif (
		event is InputEventMouseMotion
		and (_selected_building_name == "Pipe" or _selected_building_name == "Demolish")
	):
		var motion_event: InputEventMouseMotion = event as InputEventMouseMotion
		if (motion_event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			return
	else:
		return

	if _selected_building_name.is_empty():
		return
	var cell: Vector2i = _get_mouse_map_cell()
	if _selected_building_name == "Demolish":
		# The Demolish tool means demolish: it wins over the click verbs, so
		# a raider standing on a tower cell cannot block tearing the tower down.
		if event is InputEventMouseMotion:
			_destroy_drag_to(cell)
		elif destroy_at(cell):
			_last_destroy_drag_cell = cell
			get_viewport().set_input_as_handled()
		else:
			building_rejected.emit("Nothing to demolish here")
		return
	if event is InputEventMouseButton and _is_click_verb_target():
		# A click on a raider or a terrain resource is a strike/gather click;
		# the build tool stays armed but does not consume the click.
		return
	if _selected_building_name == "Pipe":
		if event is InputEventMouseMotion:
			_place_pipe_drag_to(cell)
		else:
			_place_pipe_at(cell)
			_last_pipe_drag_cell = cell
		return
	if event is InputEventMouseMotion:
		return
	if not _is_valid_build_cell(cell):
		building_rejected.emit("Cannot build here")
		return
	var building_costs: Dictionary = _building_costs(_selected_building_name)
	if _resource_economy != null and not _resource_economy.call("spend", building_costs):
		var shortage: Dictionary = _resource_economy.call("get_shortage", building_costs)
		building_rejected.emit(
			"Not enough %s · need %d, have %d" % [
				str(shortage.get("resource", "resources")),
				int(shortage.get("required", 0)),
				int(shortage.get("available", 0)),
			]
		)
		return

	# Player buildings only ever land in a build zone (the tower-defense
	# arena on the left or the eastern side), and placing one clears fog
	# around it so the kingdom can expand building by building.
	_place_building(cell, _selected_building_atlas_cell, BUILDING_REVEAL_RADIUS)
	_track_player_building(_selected_building_name, cell)
	if _selected_building_name == "Watchtower":
		register_defense_tower(cell)
	building_placed.emit(_selected_building_name, cell)
	_update_build_cursor()
	get_viewport().set_input_as_handled()


func _building_costs(building_name: String) -> Dictionary:
	match building_name:
		"Watchtower":
			return {"wood": 100}
		"Hut":
			return {"wood": 15}
		"Lumber Camp":
			return {"wood": 20}
		"Quarry":
			return {"wood": 25}
		"Farm":
			return {"wood": 30}
		"Well":
			return {"stone": 20}
		_:
			return {}


func _place_pipe_drag_to(cell: Vector2i) -> void:
	if _last_pipe_drag_cell.x < 0:
		_place_pipe_at(cell, true)
	else:
		var cursor_cell: Vector2i = _last_pipe_drag_cell
		while cursor_cell != cell:
			var horizontal_distance: int = abs(cell.x - cursor_cell.x)
			var vertical_distance: int = abs(cell.y - cursor_cell.y)
			if horizontal_distance >= vertical_distance and horizontal_distance > 0:
				cursor_cell.x += signi(cell.x - cursor_cell.x)
			else:
				cursor_cell.y += signi(cell.y - cursor_cell.y)
			_place_pipe_at(cursor_cell, true)
	_last_pipe_drag_cell = cell


func _place_pipe_at(cell: Vector2i, is_drag: bool = false) -> void:
	if _pipe_cells.has(cell) or _is_castle_bridge_dock(cell):
		# Pipes never occupy the red intake tile; they plug into it from the
		# neighbouring cell, so clicking it is a silent no-op rather than an error.
		return
	if not _is_valid_pipe_cell(cell):
		if not is_drag:
			building_rejected.emit("Cannot place a pipe here")
		return
	_pipe_cells[cell] = true
	_refresh_pipe_network()
	building_placed.emit("Pipe", cell)
	pipe_placed.emit(cell)
	_update_build_cursor()
	if not is_drag:
		get_viewport().set_input_as_handled()


func set_selected_building(building_name: String, atlas_tile_id: int) -> void:
	_selected_building_name = building_name
	_selected_building_atlas_cell = Vector2i(atlas_tile_id % ATLAS_COLUMNS, int(atlas_tile_id / ATLAS_COLUMNS))
	_last_pipe_drag_cell = Vector2i(-1, -1)
	_update_build_cursor()


func _get_mouse_map_cell() -> Vector2i:
	var world_position: Vector2 = get_global_mouse_position()
	return _ground_layer.local_to_map(_ground_layer.to_local(world_position))


func _update_build_cursor() -> void:
	var viewport_position: Vector2 = get_viewport().get_mouse_position()
	var viewport_bounds: Rect2 = Rect2(Vector2.ZERO, get_viewport_rect().size)
	if not viewport_bounds.has_point(viewport_position):
		_clear_build_cursor()
		return

	var cell: Vector2i = _get_mouse_map_cell()
	if not _revealed_cell_lookup.has(cell):
		_clear_build_cursor()
		return
	if _selected_building_name.is_empty() and _is_click_verb_target():
		# The click reticle owns the cursor while it is over a raider or a
		# terrain resource; the tile outline would only double-draw it.
		_clear_build_cursor()
		return

	var is_pipe_selected: bool = _selected_building_name == "Pipe"
	var is_demolish_selected: bool = _selected_building_name == "Demolish"
	# The red intake tile is where pipes plug in, so it reads as a valid pipe
	# target under the cursor even though no segment is ever laid on it. The
	# Demolish cursor is valid (gold) exactly on cells holding a placed
	# building or pipe segment, red anywhere else.
	var is_valid: bool = (
		(_is_valid_pipe_cell(cell) or _is_castle_bridge_dock(cell))
		if is_pipe_selected
		else _is_demolishable_cell(cell)
		if is_demolish_selected
		else _is_valid_build_cell(cell)
	)
	var preview_cell: Vector2i = (
		Vector2i(-1, -1)
		if _selected_building_name.is_empty() or is_pipe_selected or is_demolish_selected
		else _selected_building_atlas_cell
	)
	if (
		_has_hovered_cell
		and _hovered_cell == cell
		and _hovered_cell_valid == is_valid
		and _hovered_preview_cell == preview_cell
	):
		return

	_clear_build_cursor()
	var cell_position: Vector2 = _ground_layer.map_to_local(cell)
	var cursor_screen_position: Vector2 = (
		get_viewport().get_canvas_transform() * _ground_layer.to_global(cell_position)
	)
	# The camera zooms the map, so a 16px world tile covers `TILE_SIZE * scale`
	# viewport pixels; the cursor rects must match that or they sit smaller
	# than the tile they claim to mark.
	var tile_span: float = float(TILE_SIZE) * _get_viewport_camera_scale()
	var outline_rect: Rect2 = Rect2(
		cursor_screen_position - Vector2(tile_span, tile_span) * 0.5,
		Vector2(tile_span, tile_span)
	)
	var preview_rect: Rect2 = Rect2(
		outline_rect.position - Vector2.ONE,
		outline_rect.size + Vector2(2, 2)
	)
	var has_preview: bool = (
		not _selected_building_name.is_empty()
		and not is_pipe_selected
		and not is_demolish_selected
	)
	var atlas_tile_id: int = (
		_selected_building_atlas_cell.y * ATLAS_COLUMNS + _selected_building_atlas_cell.x
	)
	build_cursor_changed.emit(outline_rect, preview_rect, is_valid, atlas_tile_id, has_preview)

	_hovered_cell = cell
	_hovered_cell_valid = is_valid
	_hovered_preview_cell = preview_cell
	_has_hovered_cell = true


func _clear_build_cursor() -> void:
	if not _has_hovered_cell:
		return
	build_cursor_changed.emit(Rect2(), Rect2(), false, -1, false)
	_has_hovered_cell = false


func _is_valid_build_cell(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= MAP_COLUMNS or cell.y < 0 or cell.y >= MAP_ROWS:
		return false
	if not _is_build_zone_cell(cell):
		return false
	if not _revealed_cell_lookup.has(cell) or _ground_layer.get_cell_source_id(cell) < 0:
		return false
	return (
		_layer_cell_is_empty(_water_layer, cell)
		and _layer_cell_is_empty(_path_layer, cell)
		and _layer_cell_is_empty(_bridge_layer, cell)
		and _layer_cell_is_empty(_wall_layer, cell)
		and _layer_cell_is_empty(_building_layer, cell)
		and _layer_cell_is_empty(_detail_layer, cell)
		and _layer_cell_is_empty(_flora_layer, cell)
		and not _pipe_cells.has(cell)
		and not _is_resource_deposit_cell(cell)
	)


func _is_valid_pipe_cell(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= MAP_COLUMNS or cell.y < 0 or cell.y >= MAP_ROWS:
		return false
	var is_bridge_dock: bool = _is_castle_bridge_dock(cell)
	if not is_bridge_dock and not _is_build_zone_cell(cell):
		return false
	if not _revealed_cell_lookup.has(cell) or _ground_layer.get_cell_source_id(cell) < 0:
		return false
	if _is_castle_bridge_dock(cell) or _pipe_cells.has(cell) or _is_resource_deposit_cell(cell):
		return false
	return (
		_layer_cell_is_empty(_wall_layer, cell)
		and _layer_cell_is_empty(_building_layer, cell)
		and _layer_cell_is_empty(_detail_layer, cell)
		and _layer_cell_is_empty(_flora_layer, cell)
		and (is_bridge_dock or _layer_cell_is_empty(_water_layer, cell))
	)


func _is_build_zone_cell(cell: Vector2i) -> bool:
	# Keep the western kingdom reserved for the tower-defense route. Building
	# placement is limited to that arena or the eastern resource-side of the map.
	var inside_tower_defense_area: bool = TOWER_DEFENSE_BOUNDS.has_point(cell)
	var on_eastern_side: bool = cell.x >= RESOURCE_VALLEY_BOUNDS.position.x
	return inside_tower_defense_area or on_eastern_side


func get_resource_type_for_building(building_name: String, cell: Vector2i) -> String:
	match building_name:
		"Lumber Camp":
			return "wood" if _has_nearby_trees(cell) else ""
		"Quarry":
			if _is_near_resource_cells(cell, GOLD_RESOURCE_CELLS):
				return "gold"
			if _is_near_resource_cells(cell, IRON_RESOURCE_CELLS):
				return "iron"
			return "stone" if _has_nearby_rocks(cell) else ""
		"Farm":
			return "food" if RESOURCE_VALLEY_BOUNDS.has_point(cell) else ""
		"Well":
			return "water" if _has_nearby_water(cell) else ""
	return ""


func get_resource_requirement(building_name: String) -> String:
	match building_name:
		"Lumber Camp":
			return "trees"
		"Quarry":
			return "rock or an iron/gold deposit"
		"Farm":
			return "fertile eastern valley ground"
		"Well":
			return "water"
	return "a natural resource"


func _has_nearby_trees(cell: Vector2i) -> bool:
	for offset_y: int in range(-2, 3):
		for offset_x: int in range(-2, 3):
			var nearby_cell: Vector2i = cell + Vector2i(offset_x, offset_y)
			if _flora_layer.get_cell_source_id(nearby_cell) != OUTLINED_SPRITE_SOURCE_ID:
				continue
			if FOREST_TREE_TILES.has(_flora_layer.get_cell_atlas_coords(nearby_cell)):
				return true
	return false


func _has_nearby_rocks(cell: Vector2i) -> bool:
	for offset_y: int in range(-2, 3):
		for offset_x: int in range(-2, 3):
			var nearby_cell: Vector2i = cell + Vector2i(offset_x, offset_y)
			if _wall_layer.get_cell_source_id(nearby_cell) != OUTLINED_SPRITE_SOURCE_ID:
				continue
			var atlas_cell: Vector2i = _wall_layer.get_cell_atlas_coords(nearby_cell)
			if MOUNTAIN_TILES.has(atlas_cell) or atlas_cell == BOULDER_CLUSTER:
				return true
	return false


func _has_nearby_water(cell: Vector2i) -> bool:
	for offset_y: int in range(-2, 3):
		for offset_x: int in range(-2, 3):
			if _water_layer.get_cell_source_id(cell + Vector2i(offset_x, offset_y)) >= 0:
				return true
	return false


func _is_near_resource_cells(cell: Vector2i, resource_cells: Array[Vector2i]) -> bool:
	for resource_cell: Vector2i in resource_cells:
		if absi(cell.x - resource_cell.x) <= 2 and absi(cell.y - resource_cell.y) <= 2:
			return true
	return false


func _is_resource_deposit_cell(cell: Vector2i) -> bool:
	return IRON_RESOURCE_CELLS.has(cell) or GOLD_RESOURCE_CELLS.has(cell)


func get_pipe_route_for_building(building_cell: Vector2i) -> Array[Vector2i]:
	for direction: Vector2i in PIPE_DIRECTIONS:
		var adjacent_pipe: Vector2i = building_cell + direction
		if not _pipe_cells.has(adjacent_pipe):
			continue
		var route: Array[Vector2i] = _find_pipe_route_to_bridge(adjacent_pipe)
		if not route.is_empty():
			route.push_front(building_cell)
			return route
	return []


func _find_pipe_route_to_bridge(start: Vector2i) -> Array[Vector2i]:
	if not _pipe_cells.has(start):
		return []
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {start: start}
	var queue_index: int = 0
	while queue_index < queue.size():
		var current: Vector2i = queue[queue_index]
		queue_index += 1
		var bridge_dock: Vector2i = _adjacent_bridge_dock(current)
		if bridge_dock.x >= 0:
			var route: Array[Vector2i] = []
			var route_cell: Vector2i = current
			while route_cell != start:
				route.push_front(route_cell)
				route_cell = previous[route_cell] as Vector2i
			route.push_front(start)
			if bridge_dock != current:
				route.append(bridge_dock)
			return route
		for direction: Vector2i in PIPE_DIRECTIONS:
			var neighbor: Vector2i = current + direction
			if not _pipe_cells.has(neighbor) or previous.has(neighbor):
				continue
			previous[neighbor] = current
			queue.append(neighbor)
	return []


func _is_castle_bridge_dock(cell: Vector2i) -> bool:
	return PIPE_BRIDGE_DOCKS.has(cell)


func _adjacent_bridge_dock(cell: Vector2i) -> Vector2i:
	if _is_castle_bridge_dock(cell):
		return cell
	for direction: Vector2i in PIPE_DIRECTIONS:
		var neighbor: Vector2i = cell + direction
		if PIPE_BRIDGE_DOCKS.has(neighbor):
			return neighbor
	return Vector2i(-1, -1)


func has_pipe_network_to_castle_bridge() -> bool:
	for cell_variant: Variant in _pipe_cells.keys():
		if not _find_pipe_route_to_bridge(cell_variant as Vector2i).is_empty():
			return true
	return false


func set_pipe_packets(packets: Array[Dictionary]) -> void:
	_pipe_packets = packets.duplicate()
	_refresh_pipe_network()


## Everything the resource pipe plugs into: the buildings on the map and the
## red intake at the castle bridge. Pipes adjacent to any of these connect to
## them automatically, with no extra clicking required.
func get_pipe_port_cells() -> Dictionary:
	var ports: Dictionary = {}
	ports[PIPE_INTAKE_CELL] = true
	if _building_layer != null:
		for cell: Vector2i in _building_layer.get_used_cells():
			ports[cell] = true
	return ports


func _refresh_pipe_network() -> void:
	if _pipe_overlay == null:
		return
	_pipe_overlay.call("set_connection_ports", get_pipe_port_cells())
	_pipe_overlay.call("set_network", _pipe_cells, _pipe_packets)


func _layer_cell_is_empty(layer: TileMapLayer, cell: Vector2i) -> bool:
	return layer.get_cell_source_id(cell) < 0


func _build_tile_set() -> TileSet:
	var result: TileSet = TileSet.new()
	result.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	result.add_source(_build_atlas_source(COLORED_ATLAS_PATH), 0)
	result.add_source(_build_atlas_source(TRANSPARENT_ATLAS_PATH), BORDERLESS_SPRITE_SOURCE_ID)
	result.add_source(_build_outlined_atlas_source(), OUTLINED_SPRITE_SOURCE_ID)
	result.add_source(_build_fog_atlas_source(), FOG_SOURCE_ID)
	result.add_source(_build_pipe_tiles_atlas_source(), PIPE_TILES_SOURCE_ID)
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


func _build_outlined_atlas_source() -> TileSetAtlasSource:
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = load(OUTLINED_ATLAS_PATH) as Texture2D
	atlas.texture_region_size = Vector2i(TILE_SIZE + 2, TILE_SIZE + 2)
	atlas.margins = Vector2i.ZERO
	atlas.separation = Vector2i.ZERO
	for row: int in range(ATLAS_ROWS):
		for column: int in range(ATLAS_COLUMNS):
			var atlas_coordinates: Vector2i = Vector2i(column, row)
			atlas.create_tile(atlas_coordinates)
			var tile_data: TileData = atlas.get_tile_data(atlas_coordinates, 0)
			# Let the 18px sprite overhang the 16px cell evenly on all sides.
			tile_data.texture_origin = Vector2i(-1, -1)
	return atlas


func _build_pipe_tiles_atlas_source() -> TileSetAtlasSource:
	# The pipe strip is our own 16x16 art (cap, straight, elbow, cross, tee),
	# packed left to right in a single row.
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = load(PIPE_TILES_PATH) as Texture2D
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	atlas.margins = Vector2i.ZERO
	atlas.separation = Vector2i.ZERO
	for tile_index: int in range(PIPE_TILE_COUNT):
		atlas.create_tile(Vector2i(tile_index, 0))
	return atlas


func _build_fog_atlas_source() -> TileSetAtlasSource:
	var fog_image: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	fog_image.fill(FOG_COLOR)
	var fog_texture: ImageTexture = ImageTexture.create_from_image(fog_image)
	var fog_atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	fog_atlas.texture = fog_texture
	fog_atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	fog_atlas.create_tile(Vector2i.ZERO)
	return fog_atlas


func _make_layer(layer_name: String, layer_z: int) -> TileMapLayer:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = _tile_set
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.z_index = layer_z
	add_child(layer)
	return layer


## Places a building sprite. It clears fog only when the caller passes a
## positive reveal radius — the default (0) keeps scenery-adjacent fixtures
## such as the distant kingdom gates from lighting up the map.
func _place_building(
	cell: Vector2i, atlas_cell: Vector2i, reveal_radius: int = 0
) -> void:
	_building_layer.set_cell(cell, OUTLINED_SPRITE_SOURCE_ID, atlas_cell)
	if reveal_radius > 0:
		_reveal_around(cell, reveal_radius)
	# Any pipe already running beside this spot plugs into the new building.
	_refresh_pipe_network()


func _reveal_around(center: Vector2i, radius: int) -> void:
	for offset_y: int in range(-radius, radius + 1):
		for offset_x: int in range(-radius, radius + 1):
			if offset_x * offset_x + offset_y * offset_y > radius * radius:
				continue
			var cell: Vector2i = center + Vector2i(offset_x, offset_y)
			if cell.x < 0 or cell.x >= MAP_COLUMNS or cell.y < 0 or cell.y >= MAP_ROWS:
				continue
			if _revealed_cell_lookup.has(cell):
				continue
			_revealed_cell_lookup[cell] = true
			_revealed_cells.append(cell)
			# Erase the fog tile straight away so buildings placed after
			# startup visibly clear the fog, not just the build lookup.
			# (During _ready the fog layer is still empty here; _apply_fog_of_war
			# fills it afterwards and re-erases every revealed cell.)
			if _fog_layer != null:
				_fog_layer.erase_cell(cell)


func _apply_fog_of_war() -> void:
	for cell_y: int in range(MAP_ROWS):
		for cell_x: int in range(MAP_COLUMNS):
			_fog_layer.set_cell(Vector2i(cell_x, cell_y), FOG_SOURCE_ID, Vector2i.ZERO)
	for revealed_cell: Vector2i in _revealed_cells:
		_fog_layer.erase_cell(revealed_cell)


func _fill_ground() -> void:
	# Sprite ID 0 in the colored atlas is a fully filled 16×16 ground swatch.
	for cell_y: int in range(MAP_ROWS):
		for cell_x: int in range(MAP_COLUMNS):
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			var pattern: int = abs(
				(cell_x * 73856093) ^ (cell_y * 19349663) ^ (cell_x * cell_y * 83492791) ^ 20261220
			)
			if pattern % 100 < 65:
				_ground_layer.set_cell(cell, 0, Vector2i.ZERO)
				continue

			var variation: int = pattern % 53
			var ground_cell: Vector2i = Vector2i(1, 0)
			if variation < 10:
				ground_cell = Vector2i(2, 0)
			elif variation < 14:
				ground_cell = Vector2i(3, 0)
			elif variation == 14:
				ground_cell = Vector2i(4, 0)
			_ground_layer.set_cell(cell, 0, ground_cell)


func _place_zone_floors() -> void:
	# Mix textured paving with plain ground swatches, like the open resource valley.
	_fill_ground_patch(TOWER_DEFENSE_BOUNDS, Vector2i(3, 0))
	_place_plain_defense_ground_tiles()
	_fill_valley_floor()
	_fill_ground_patch(Rect2i(62, 46, 5, 5), Vector2i(4, 0))


func _place_plain_defense_ground_tiles() -> void:
	var bounds: Rect2i = TOWER_DEFENSE_BOUNDS
	var top: int = bounds.position.y + 1
	var bottom: int = bounds.position.y + bounds.size.y - 1
	var left: int = bounds.position.x + 1
	var right: int = bounds.position.x + bounds.size.x - 1

	for cell_y: int in range(top, bottom):
		for cell_x: int in range(left, right):
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if _is_defense_lane_cell(cell) or TOWER_DEFENSE_SITES.has(cell):
				continue
			# Tile (0, 0) is the same plain, full-color ground used by the resource valley.
			# Preserve the main lanes and tower pads while breaking up the textured paving.
			if _cell_hash(cell, 8419) % 100 < 14:
				_ground_layer.set_cell(cell, 0, Vector2i.ZERO)


func _is_defense_lane_cell(cell: Vector2i) -> bool:
	# Keep the long switchbacks on clean, continuous ground between the tower pads.
	if cell.y == 48 and cell.x <= TOWER_DEFENSE_BOUNDS.position.x + 2:
		return true
	if cell.x == 40 and cell.y >= 40 and cell.y <= 48:
		return true
	if cell.y == 40 and cell.x >= 40 and cell.x <= 44:
		return true
	if cell.x == 44 and cell.y >= 40 and cell.y <= 55:
		return true
	if cell.y == 55 and cell.x >= 44 and cell.x <= 48:
		return true
	if cell.x == 48 and cell.y >= 42 and cell.y <= 55:
		return true
	if cell.y == 42 and cell.x >= 48 and cell.x <= 52:
		return true
	if cell.x == 52 and cell.y >= 42 and cell.y <= 54:
		return true
	if cell.y == 54 and cell.x >= 52 and cell.x <= 56:
		return true
	if cell.x == 56 and cell.y >= 41 and cell.y <= 54:
		return true
	if cell.y == 41 and cell.x >= 56 and cell.x <= 58:
		return true
	if cell.x == 58 and cell.y >= 41 and cell.y <= 48:
		return true
	return cell.y == 48 and cell.x >= 58 and cell.x <= 59


func _fill_ground_patch(bounds: Rect2i, source_tile: Vector2i) -> void:
	for cell_y: int in range(bounds.position.y, bounds.position.y + bounds.size.y):
		for cell_x: int in range(bounds.position.x, bounds.position.x + bounds.size.x):
			_ground_layer.set_cell(Vector2i(cell_x, cell_y), 0, source_tile)


func _fill_valley_floor() -> void:
	for cell_y: int in range(37, 60):
		var distance_from_middle: int = abs(cell_y - 48)
		var inset: int = maxi(0, int((distance_from_middle - 5) / 2))
		var left_edge: int = RESOURCE_VALLEY_BOUNDS.position.x + inset
		var right_edge: int = (
			RESOURCE_VALLEY_BOUNDS.position.x + RESOURCE_VALLEY_BOUNDS.size.x - 1 - inset
		)
		for cell_x: int in range(left_edge, right_edge + 1):
			_ground_layer.set_cell(Vector2i(cell_x, cell_y), 0, Vector2i.ZERO)


func _place_waterways() -> void:
	# Twin rivers flank the road, but stop at the castle footprint so its courtyard stays dry.
	for cell_y: int in range(MAP_ROWS):
		if cell_y >= 46 and cell_y <= 50:
			continue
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

	# Make the river mouths flush with the moat. Full-water join tiles avoid a
	# visible bank seam where each flanking channel meets the castle's water ring.
	for river_join_cell: Vector2i in [
		Vector2i(63, 45), Vector2i(65, 45), Vector2i(63, 51), Vector2i(65, 51)
	]:
		_water_layer.set_cell(river_join_cell, 1, WATER_FULL)


func _place_paths() -> void:
	var road_cells: Array[Vector2i] = []
	var road_cell_lookup: Dictionary = {}
	var defense_right: int = (
		TOWER_DEFENSE_BOUNDS.position.x + TOWER_DEFENSE_BOUNDS.size.x - 1
	)
	var valley_left: int = RESOURCE_VALLEY_BOUNDS.position.x
	var right_path_stub_end: int = valley_left + 5
	_add_road_route([Vector2i(64, 0), Vector2i(64, 95)], road_cells, road_cell_lookup)
	# Keep only a short eastern approach past the bridge; the resource valley stays unpaved.
	_add_road_route(
		[Vector2i(defense_right, 48), Vector2i(right_path_stub_end, 48)],
		road_cells,
		road_cell_lookup
	)

	# Troops enter through the western forest gate and switch back to the castle bridge.
	_add_road_route(_get_defense_route_waypoints(), road_cells, road_cell_lookup)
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
		# Roads never clear fog — including the north-south trade route.
		# Every road is drawn, but each stretch stays shrouded until a
		# castle, bridge or building reveal reaches it.


func _place_bridges() -> void:
	# Bridge decks cover the north/south moat crossings. Every castle-bridge
	# deck tile is a fog reveal source in its own right.
	for cell_y: int in [43, 44, 45, 51, 52, 53]:
		var north_south_deck: Vector2i = Vector2i(64, cell_y)
		_bridge_layer.set_cell(
			north_south_deck, OUTLINED_SPRITE_SOURCE_ID, BRIDGE_DECK, ROTATE_90_CW
		)
		_reveal_around(north_south_deck, BRIDGE_REVEAL_RADIUS)

	# The horizontal castle exits bridge the west and east moat arms. Cells
	# 63 and 65 sit inside the castle courtyard, so they stay bare road: no
	# bridge deck belongs between the walls.
	for cell_x: int in [59, 60, 61, 67, 68, 69]:
		var east_west_deck: Vector2i = Vector2i(cell_x, 48)
		_bridge_layer.set_cell(
			east_west_deck, OUTLINED_SPRITE_SOURCE_ID, BRIDGE_DECK
		)
		_reveal_around(east_west_deck, BRIDGE_REVEAL_RADIUS)


func _place_castle() -> void:
	# Atlas platform border tiles form an exact five-by-five castle wall.
	for cell_x: int in range(63, 66):
		if cell_x != CASTLE_CENTER.x:
			_wall_layer.set_cell(Vector2i(cell_x, 46), OUTLINED_SPRITE_SOURCE_ID, Vector2i(19, 0))
			_wall_layer.set_cell(Vector2i(cell_x, 50), OUTLINED_SPRITE_SOURCE_ID, Vector2i(19, 2))
	for cell_y: int in range(47, 50):
		if cell_y != CASTLE_CENTER.y:
			_wall_layer.set_cell(Vector2i(62, cell_y), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 1))
			_wall_layer.set_cell(Vector2i(66, cell_y), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 1))

	_wall_layer.set_cell(Vector2i(62, 46), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 0))
	_wall_layer.set_cell(Vector2i(66, 46), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 0))
	_wall_layer.set_cell(Vector2i(62, 50), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 2))
	_wall_layer.set_cell(Vector2i(66, 50), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 2))

	# The courtyard path remains continuous through all four gates.
	for court_cell: Vector2i in [
		Vector2i(63, 47), Vector2i(65, 47), Vector2i(63, 49), Vector2i(65, 49)
	]:
		_place_building(court_cell, WATCHTOWER, CASTLE_REVEAL_RADIUS)
	_place_building(Vector2i(65, 49), CASTLE_KEEP, CASTLE_REVEAL_RADIUS)

	# Every cell in the castle footprint acts as a stronger discovery beacon.
	for castle_y: int in range(46, 51):
		for castle_x: int in range(62, 67):
			_reveal_around(Vector2i(castle_x, castle_y), CASTLE_REVEAL_RADIUS)

	_place_castle_dressing()
	_place_pipe_intake()



## Extra castle sprites, deliberately NOT grid aligned: each entry is an atlas
## tile id plus a free offset (in world pixels) from the castle centre, a scale
## and a z-order. The base 5x5 wall, keep and watchtowers stay tilemap cells;
## this is the ornament layer that sits on the walls and courtyard.
func _place_castle_dressing() -> void:
	var origin: Vector2 = _ground_layer.map_to_local(CASTLE_CENTER)
	var entries: Array[Dictionary] = [
		# Two crenellated turrets crowning the northern wall corners.
		{"id": CASTLE_ROOF_TILE_ID, "offset": Vector2(-30.0, -37.0), "scale": 1.1, "z": CASTLE_DRESSING_Z},
		{"id": CASTLE_ROOF_TILE_ID, "offset": Vector2(30.0, -37.0), "scale": 1.1, "z": CASTLE_DRESSING_Z},
		# A banner flying above the northern gate.
		{"id": CASTLE_BANNER_TILE_ID, "offset": Vector2(0.0, -40.0), "scale": 1.1, "z": CASTLE_DRESSING_Z},
		# Pennants on the outer wall shoulders.
		{"id": CASTLE_PENNANT_TILE_ID, "offset": Vector2(-38.0, -8.0), "scale": 1.0, "z": CASTLE_DRESSING_Z},
		{"id": CASTLE_PENNANT_TILE_ID, "offset": Vector2(38.0, -8.0), "scale": 1.0, "z": CASTLE_DRESSING_Z},
		# Braziers flanking the southern gate.
		{"id": CASTLE_BRAZIER_TILE_ID, "offset": Vector2(-15.0, 22.0), "scale": 0.85, "z": CASTLE_DRESSING_Z},
		{"id": CASTLE_BRAZIER_TILE_ID, "offset": Vector2(15.0, 22.0), "scale": 0.85, "z": CASTLE_DRESSING_Z},
		# Torches on the courtyard wall inner corners.
		{"id": CASTLE_TORCH_TILE_ID, "offset": Vector2(-31.0, 14.0), "scale": 0.8, "z": CASTLE_DRESSING_Z},
		{"id": CASTLE_TORCH_TILE_ID, "offset": Vector2(31.0, 14.0), "scale": 0.8, "z": CASTLE_DRESSING_Z},
	]
	var dressing: Node2D = Node2D.new()
	dressing.name = "CastleDressing"
	dressing.position = origin
	add_child(dressing)
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	for entry_index: int in range(entries.size()):
		var entry: Dictionary = entries[entry_index]
		var tile_id: int = int(entry["id"])
		var column: int = tile_id % ATLAS_COLUMNS
		var row: int = int(tile_id / ATLAS_COLUMNS)
		var texture: AtlasTexture = AtlasTexture.new()
		texture.atlas = atlas
		texture.region = Rect2(float(column * 18), float(row * 18), 18.0, 18.0)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "CastleDressing_%02d" % entry_index
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = entry["offset"] as Vector2
		var sprite_scale: float = float(entry["scale"])
		sprite.scale = Vector2(sprite_scale, sprite_scale)
		sprite.modulate = CASTLE_DRESSING_TINT
		sprite.z_index = int(entry["z"])
		dressing.add_child(sprite)


## The resource pipe's intake: a red industrial pipe sprite set into the
## ground at the eastern end of the castle bridge. Pipes must reach this tile;
## it is the only dock the delivery gate accepts.
func _place_pipe_intake() -> void:
	var origin: Vector2 = _ground_layer.map_to_local(PIPE_INTAKE_CELL)
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	var column: int = PIPE_INTAKE_ATLAS_ID % ATLAS_COLUMNS
	var row: int = int(PIPE_INTAKE_ATLAS_ID / ATLAS_COLUMNS)
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = atlas
	texture.region = Rect2(float(column * 18), float(row * 18), 18.0, 18.0)
	var pipe: Sprite2D = Sprite2D.new()
	pipe.name = "PipeIntake"
	pipe.texture = texture
	pipe.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Centred on the dock tile so the sprite itself marks the tile the pipe
	# network must reach; the stub base sits on the deck's east end.
	pipe.position = origin + Vector2(0.0, 1.0)
	pipe.scale = Vector2(1.15, 1.15)
	pipe.z_index = 7
	add_child(pipe)
	# The intake sits on the eastern castle-bridge deck, so it reveals fog
	# with the bridge tiles (the deck cell itself is covered in _place_bridges).
	_reveal_around(PIPE_INTAKE_CELL, BRIDGE_REVEAL_RADIUS)


func _place_distant_kingdom_gates() -> void:
	# Paired watchtowers mark both long north/south routes without blocking
	# the road. They are not player-placed buildings, so they pass no reveal
	# radius — and the trade route beside them reveals nothing either, so
	# the gates themselves sit in fog until something else lights them.
	for tower_cell: Vector2i in [
		Vector2i(62, 5), Vector2i(66, 5), Vector2i(62, 90), Vector2i(66, 90)
	]:
		_place_building(tower_cell, WATCHTOWER)


func _place_tower_defense_area() -> void:
	_draw_platform_frame(TOWER_DEFENSE_BOUNDS, "both")

	# No watchtowers are pre-placed: the suggested pads (TOWER_DEFENSE_SITES)
	# start empty and the player must buy and build towers themselves. Until
	# then the arena is dark beyond the castle's fringe, the western enemy
	# gate stays in fog, and raiders walk out of the dark.
	_detail_layer.set_cell(Vector2i(40, 49), OUTLINED_SPRITE_SOURCE_ID, RED_PENNANT)


func _place_resource_valley() -> void:
	# Keep the boulder rim, but leave the basin interior open for a sparse grove.
	var x_shift: int = RESOURCE_VALLEY_BOUNDS.position.x - 99
	for rock_cell: Vector2i in [
		Vector2i(102 + x_shift, 38),
		Vector2i(107 + x_shift, 37),
		Vector2i(114 + x_shift, 37),
		Vector2i(119 + x_shift, 39),
		Vector2i(100 + x_shift, 43),
		Vector2i(99 + x_shift, 46),
		Vector2i(99 + x_shift, 52),
		Vector2i(102 + x_shift, 57),
		Vector2i(108 + x_shift, 59),
		Vector2i(115 + x_shift, 58),
		Vector2i(120 + x_shift, 54),
		Vector2i(119 + x_shift, 45)
	]:
		_wall_layer.set_cell(rock_cell, OUTLINED_SPRITE_SOURCE_ID, BOULDER_CLUSTER)

	# The valley stays under fog: no scenery, grove or deposit here reveals
	# anything. The kingdom lights the valley up by placing buildings in it.
	_place_valley_trees()


func _place_valley_trees() -> void:
	var left: int = RESOURCE_VALLEY_BOUNDS.position.x
	var top: int = RESOURCE_VALLEY_BOUNDS.position.y
	var width: int = RESOURCE_VALLEY_BOUNDS.size.x
	var height: int = RESOURCE_VALLEY_BOUNDS.size.y
	for cell_y: int in range(top + 3, top + height - 3):
		for cell_x: int in range(left + 3, left + width - 3):
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			if _is_resource_valley_lane_cell(cell):
				continue
			if _cell_hash(cell, 9413) % 100 >= 4:
				continue
			var tree_variant: int = int(_cell_hash(cell, 1283) / 100) % FOREST_TREE_TILES.size()
			_flora_layer.set_cell(cell, OUTLINED_SPRITE_SOURCE_ID, FOREST_TREE_TILES[tree_variant])


func _is_resource_valley_lane_cell(cell: Vector2i) -> bool:
	# Leave a few clear tiles at the valley mouth for the short bridge-side road stub.
	return (
		cell.y == CASTLE_CENTER.y
		and cell.x >= RESOURCE_VALLEY_BOUNDS.position.x
		and cell.x <= RESOURCE_VALLEY_BOUNDS.position.x + 5
	)


func _place_resource_mountains() -> void:
	var left: int = RESOURCE_VALLEY_BOUNDS.position.x
	var top: int = RESOURCE_VALLEY_BOUNDS.position.y
	var right: int = left + RESOURCE_VALLEY_BOUNDS.size.x - 1
	var bottom: int = top + RESOURCE_VALLEY_BOUNDS.size.y - 1
	for cell_y: int in range(top - 2, bottom + 4):
		for cell_x: int in range(left + 2, right + 5):
			var north_ridge: bool = (
				cell_y >= top - 2
				and cell_y < top + 3
				and cell_x >= left + 2
				and cell_x <= right + 3
			)
			var east_ridge: bool = (
				cell_x >= right - 1
				and cell_x <= right + 4
				and cell_y >= top + 2
				and cell_y <= bottom - 1
			)
			var south_ridge: bool = (
				cell_y >= bottom - 2
				and cell_y <= bottom + 3
				and cell_x >= left + 3
				and cell_x <= right + 3
			)
			if not north_ridge and not east_ridge and not south_ridge:
				continue
			# Leave the castle-facing western mouth and its eastbound trade road open.
			if cell_y == CASTLE_CENTER.y:
				continue
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			var placement_hash: int = _cell_hash(cell, 4729)
			if placement_hash % 100 < 12:
				continue
			var mountain_variant: int = int(placement_hash / 100) % MOUNTAIN_TILES.size()
			_wall_layer.set_cell(cell, OUTLINED_SPRITE_SOURCE_ID, MOUNTAIN_TILES[mountain_variant])
			# Ridge rock is scenery only: it does not clear fog.


func _place_resource_deposits() -> void:
	# New iron and gold outcrops live in the eastern valley, clear of the lane.
	_add_resource_cluster(
		"Iron",
		[Vector2i(75, 41), Vector2i(82, 45), Vector2i(76, 53)],
		103,
		Color("#aeb9c2")
	)
	_add_resource_cluster(
		"Gold",
		[Vector2i(82, 41), Vector2i(83, 52), Vector2i(73, 55)],
		237,
		Color("#ffe17a")
	)


func _add_resource_cluster(resource_label: String, centers: Array[Vector2i], atlas_id: int, tint: Color) -> void:
	var atlas: Texture2D = load(OUTLINED_ATLAS_PATH) as Texture2D
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = atlas
	var atlas_column: int = atlas_id % ATLAS_COLUMNS
	var atlas_row: int = int(atlas_id / ATLAS_COLUMNS)
	texture.region = Rect2(float(atlas_column * 18), float(atlas_row * 18), 18.0, 18.0)
	var sprite_index: int = 0
	for center: Vector2i in centers:
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0)]:
			var cell: Vector2i = center + offset
			for clear_y: int in range(-1, 2):
				for clear_x: int in range(-1, 2):
					_flora_layer.erase_cell(cell + Vector2i(clear_x, clear_y))
			var deposit: Sprite2D = Sprite2D.new()
			deposit.name = "%sDeposit_%02d" % [resource_label, sprite_index]
			deposit.texture = texture
			deposit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			deposit.modulate = tint
			deposit.position = _ground_layer.map_to_local(cell)
			deposit.scale = Vector2(1.05, 1.05)
			deposit.z_index = 7
			add_child(deposit)
			# Iron/gold outcrops do not clear fog either; they emerge from it
			# when a nearby building is placed.
			sprite_index += 1


func _draw_platform_frame(bounds: Rect2i, open_side: String) -> void:
	var left: int = bounds.position.x
	var top: int = bounds.position.y
	var right: int = left + bounds.size.x - 1
	var bottom: int = top + bounds.size.y - 1
	for cell_x: int in range(left + 1, right):
		_wall_layer.set_cell(Vector2i(cell_x, top), OUTLINED_SPRITE_SOURCE_ID, Vector2i(19, 0))
		_wall_layer.set_cell(Vector2i(cell_x, bottom), OUTLINED_SPRITE_SOURCE_ID, Vector2i(19, 2))
	for cell_y: int in range(top + 1, bottom):
		var open_west: bool = open_side == "west" or open_side == "both"
		var open_east: bool = open_side == "east" or open_side == "both"
		if not (open_west and cell_y == CASTLE_CENTER.y):
			_wall_layer.set_cell(Vector2i(left, cell_y), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 1))
		if not (open_east and cell_y == CASTLE_CENTER.y):
			_wall_layer.set_cell(
				Vector2i(right, cell_y), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 1)
			)
	_wall_layer.set_cell(Vector2i(left, top), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 0))
	_wall_layer.set_cell(Vector2i(right, top), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 0))
	_wall_layer.set_cell(Vector2i(left, bottom), OUTLINED_SPRITE_SOURCE_ID, Vector2i(18, 2))
	_wall_layer.set_cell(Vector2i(right, bottom), OUTLINED_SPRITE_SOURCE_ID, Vector2i(20, 2))


func _place_flora() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261220

	for grass_index: int in range(1100):
		var grass_cell: Vector2i = Vector2i(
			rng.randi_range(1, MAP_COLUMNS - 2), rng.randi_range(1, MAP_ROWS - 2)
		)
		if _is_reserved_cell(grass_cell) or rng.randi_range(0, 3) == 0:
			continue
		if grass_cell.x >= CASTLE_CENTER.x:
			continue
		var grass_tile: Vector2i = Vector2i(rng.randi_range(5, 7), 0)
		_flora_layer.set_cell(grass_cell, OUTLINED_SPRITE_SOURCE_ID, grass_tile)

	for tree_index: int in range(700):
		var tree_cell: Vector2i = Vector2i(
			rng.randi_range(2, MAP_COLUMNS - 3), rng.randi_range(2, MAP_ROWS - 3)
		)
		if _is_reserved_cell(tree_cell) or rng.randi_range(0, 3) != 0:
			continue
		if tree_cell.x >= CASTLE_CENTER.x:
			continue
		var tree_tile: Vector2i = Vector2i(rng.randi_range(0, 5), 1)
		_flora_layer.set_cell(tree_cell, OUTLINED_SPRITE_SOURCE_ID, tree_tile)


func _place_tower_forest() -> void:
	var left: int = TOWER_DEFENSE_BOUNDS.position.x
	var top: int = TOWER_DEFENSE_BOUNDS.position.y
	var right: int = left + TOWER_DEFENSE_BOUNDS.size.x - 1
	var bottom: int = top + TOWER_DEFENSE_BOUNDS.size.y - 1
	for cell_y: int in range(top - 4, bottom + 5):
		for cell_x: int in range(left - 4, right + 3):
			var north_forest: bool = (
				cell_y >= top - 4 and cell_y < top and cell_x >= left - 2 and cell_x <= right + 2
			)
			var south_forest: bool = (
				cell_y > bottom
				and cell_y <= bottom + 4
				and cell_x >= left - 2
				and cell_x <= right + 2
			)
			var west_forest: bool = (
				cell_x >= left - 4 and cell_x < left and cell_y >= top - 3 and cell_y <= bottom + 3
			)
			var east_forest: bool = (
				cell_x > right and cell_x <= right + 2 and cell_y >= top and cell_y <= bottom
			)
			if not north_forest and not south_forest and not west_forest and not east_forest:
				continue
			if cell_y == CASTLE_CENTER.y and cell_x >= left - 4 and cell_x <= left:
				continue
			if cell_x >= 62 and cell_x <= 66:
				continue
			if cell_x >= 60 and cell_y >= 45 and cell_y <= 51:
				continue
			var cell: Vector2i = Vector2i(cell_x, cell_y)
			var placement_hash: int = _cell_hash(cell, 1931)
			if placement_hash % 100 < 24:
				continue
			var tree_variant: int = int(placement_hash / 100) % FOREST_TREE_TILES.size()
			_flora_layer.set_cell(cell, OUTLINED_SPRITE_SOURCE_ID, FOREST_TREE_TILES[tree_variant])
			# Forest trees never punch individual holes in the fog.


func _cell_hash(cell: Vector2i, salt: int) -> int:
	return abs((cell.x * 73856093) ^ (cell.y * 19349663) ^ (cell.x * cell.y * 83492791) ^ salt)


func _is_reserved_cell(cell: Vector2i) -> bool:
	var outside_map: bool = cell.x < 0 or cell.x >= MAP_COLUMNS or cell.y < 0 or cell.y >= MAP_ROWS
	var river_or_main_road: bool = cell.x >= 62 and cell.x <= 66
	var near_castle_moat: bool = (
		abs(cell.x - CASTLE_CENTER.x) <= 6 and abs(cell.y - CASTLE_CENTER.y) <= 6
	)
	var in_tower_defense_area: bool = (
		cell.x >= TOWER_DEFENSE_BOUNDS.position.x - 5
		and cell.x <= TOWER_DEFENSE_BOUNDS.position.x + TOWER_DEFENSE_BOUNDS.size.x + 4
		and cell.y >= TOWER_DEFENSE_BOUNDS.position.y - 5
		and cell.y <= TOWER_DEFENSE_BOUNDS.position.y + TOWER_DEFENSE_BOUNDS.size.y + 4
	)
	var in_resource_valley: bool = (
		cell.x >= RESOURCE_VALLEY_BOUNDS.position.x - 5
		and cell.x <= RESOURCE_VALLEY_BOUNDS.position.x + RESOURCE_VALLEY_BOUNDS.size.x + 4
		and cell.y >= RESOURCE_VALLEY_BOUNDS.position.y - 5
		and cell.y <= RESOURCE_VALLEY_BOUNDS.position.y + RESOURCE_VALLEY_BOUNDS.size.y + 4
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
