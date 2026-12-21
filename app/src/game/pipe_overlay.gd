extends Node2D

# Pipe network tiles come from our own 16x16 pipe strip (assets/pipes/pipe_tiles.png),
# registered as a dedicated TileSet atlas source by the overworld map.
const PIPE_SPRITE_SOURCE_ID: int = 4
# Tile coordinates in that strip, left to right: cap, straight, elbow, cross, tee.
const PIPE_END_CAP: Vector2i = Vector2i(0, 0)
const PIPE_STRAIGHT: Vector2i = Vector2i(1, 0)
const PIPE_ELBOW: Vector2i = Vector2i(2, 0)
const PIPE_CROSS: Vector2i = Vector2i(3, 0)
const PIPE_TEE: Vector2i = Vector2i(4, 0)
# Every pipe segment also casts a shadow: the same tile drawn again on a layer
# underneath, nudged down and painted black at partial alpha (like the hearts).
const PIPE_SHADOW_OFFSET: Vector2 = Vector2(0.0, 7.5)
const PIPE_SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.42)
const RESOURCE_ATLAS_PATH: String = "res://assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"
const RESOURCE_ATLAS_COLUMNS: int = 49
const RESOURCE_ATLAS_STEP: int = 18
const DIR_NORTH: int = 1
const DIR_EAST: int = 2
const DIR_SOUTH: int = 4
const DIR_WEST: int = 8
const ROTATE_90_CW: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_H
const ROTATE_180: int = TileSetAtlasSource.TRANSFORM_FLIP_H | TileSetAtlasSource.TRANSFORM_FLIP_V
const ROTATE_270_CW: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_V
const PACKET_ICON_BY_RESOURCE: Dictionary = {
	"wood": 49,
	"stone": 103,
	"food": 915,
	"iron": 103,
	"gold": 218,
	"water": 896,
}

var _ground_layer: TileMapLayer
var _tile_set: TileSet
var _pipe_layer: TileMapLayer
var _pipe_shadow_layer: TileMapLayer
var _pipe_cells: Dictionary = {}
# Cells that pipes plug into (buildings and the red intake at the bridge).
# A pipe segment next to one of these shows a connection stub toward it.
var _port_cells: Dictionary = {}
var _packets: Array[Dictionary] = []
var _packet_sprites: Array[Sprite2D] = []
var _packet_textures: Dictionary = {}
var _resource_atlas: Texture2D


func configure(ground_layer: TileMapLayer, tile_set: TileSet) -> void:
	_ground_layer = ground_layer
	_tile_set = tile_set
	_resource_atlas = load(RESOURCE_ATLAS_PATH) as Texture2D
	# The shadow layer is added first so it draws underneath the pipes.
	_pipe_shadow_layer = TileMapLayer.new()
	_pipe_shadow_layer.name = "Sprite Pipe Shadows"
	_pipe_shadow_layer.tile_set = _tile_set
	_pipe_shadow_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pipe_shadow_layer.z_index = 0
	_pipe_shadow_layer.position = PIPE_SHADOW_OFFSET
	_pipe_shadow_layer.modulate = PIPE_SHADOW_COLOR
	add_child(_pipe_shadow_layer)
	_pipe_layer = TileMapLayer.new()
	_pipe_layer.name = "Sprite Pipes"
	_pipe_layer.tile_set = _tile_set
	_pipe_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pipe_layer.z_index = 0
	add_child(_pipe_layer)
	_refresh_pipe_sprites()


func set_network(pipe_cells: Dictionary, packets: Array[Dictionary]) -> void:
	var network_changed: bool = pipe_cells != _pipe_cells
	_pipe_cells = pipe_cells.duplicate()
	_packets = packets.duplicate()
	if network_changed:
		_refresh_pipe_sprites()
	_sync_packet_sprites()


## Buildings and the red intake at the bridge are connection targets: a pipe
## placed beside one of them turns its arm toward it automatically.
func set_connection_ports(port_cells: Dictionary) -> void:
	if port_cells == _port_cells:
		return
	_port_cells = port_cells.duplicate()
	_refresh_pipe_sprites()


func _refresh_pipe_sprites() -> void:
	if _pipe_layer == null:
		return
	_pipe_layer.clear()
	if _pipe_shadow_layer != null:
		_pipe_shadow_layer.clear()
	for cell_variant: Variant in _pipe_cells.keys():
		var cell: Vector2i = cell_variant as Vector2i
		var connection_mask: int = _connection_mask(cell)
		var sprite: Vector2i = _sprite_for_mask(connection_mask)
		var transform: int = _transform_for_mask(connection_mask)
		_pipe_layer.set_cell(cell, PIPE_SPRITE_SOURCE_ID, sprite, transform)
		if _pipe_shadow_layer != null:
			_pipe_shadow_layer.set_cell(cell, PIPE_SPRITE_SOURCE_ID, sprite, transform)


## Pipe tiles are picked by connection mask, best first:
## cap -> straight (N/S) -> elbow -> tee -> straight (E/W) -> tee (inverse) ->
## cross. The new sheet's straight and tee art mix horizontal and vertical
## runs, so a mask that can be served by several pieces uses whichever comes
## first in that order.
func _sprite_for_mask(mask: int) -> Vector2i:
	var degree: int = _bit_count(mask)
	if degree <= 1:
		return PIPE_END_CAP
	if degree == 2:
		if mask == (DIR_NORTH | DIR_SOUTH) or mask == (DIR_EAST | DIR_WEST):
			return PIPE_STRAIGHT
		return PIPE_ELBOW
	if degree == 3:
		return PIPE_TEE
	if degree == 4:
		return PIPE_CROSS
	# Degree 0: an isolated segment. The cap art reads as a stub, so keep it.
	return PIPE_END_CAP


func _transform_for_mask(mask: int) -> int:
	var degree: int = _bit_count(mask)
	if degree <= 1:
		# The pipe cap art is drawn opening to the south (rim on top, stem
		# running off the bottom edge), so point the stem at its neighbour.
		if mask == DIR_NORTH:
			return ROTATE_180
		if mask == DIR_EAST:
			return ROTATE_270_CW
		if mask == DIR_WEST:
			return ROTATE_90_CW
		return 0
	if degree == 2:
		if mask == (DIR_NORTH | DIR_SOUTH):
			return 0
		if mask == (DIR_EAST | DIR_WEST):
			return ROTATE_90_CW
		# The pipe elbow art exits east and south by default.
		if mask == (DIR_EAST | DIR_SOUTH):
			return 0
		if mask == (DIR_SOUTH | DIR_WEST):
			return ROTATE_90_CW
		if mask == (DIR_NORTH | DIR_WEST):
			return ROTATE_180
		return ROTATE_270_CW
	if degree == 3:
		# The pipe tee branches north, east and south by default.
		if mask == (DIR_NORTH | DIR_EAST | DIR_SOUTH):
			return 0
		if mask == (DIR_EAST | DIR_SOUTH | DIR_WEST):
			return ROTATE_90_CW
		if mask == (DIR_NORTH | DIR_SOUTH | DIR_WEST):
			return TileSetAtlasSource.TRANSFORM_FLIP_H
		return ROTATE_270_CW
	return 0


func _connection_mask(cell: Vector2i) -> int:
	var mask: int = 0
	if _connects(cell + Vector2i.UP):
		mask |= DIR_NORTH
	if _connects(cell + Vector2i.RIGHT):
		mask |= DIR_EAST
	if _connects(cell + Vector2i.DOWN):
		mask |= DIR_SOUTH
	if _connects(cell + Vector2i.LEFT):
		mask |= DIR_WEST
	return mask


## A pipe plugs into another pipe segment, a building, or the red intake.
func _connects(cell: Vector2i) -> bool:
	return _pipe_cells.has(cell) or _port_cells.has(cell)


func _bit_count(mask: int) -> int:
	var count: int = 0
	for bit: int in [DIR_NORTH, DIR_EAST, DIR_SOUTH, DIR_WEST]:
		if mask & bit != 0:
			count += 1
	return count


func _sync_packet_sprites() -> void:
	while _packet_sprites.size() < _packets.size():
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "PipeCargo"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(0.62, 0.62)
		sprite.z_index = 4
		add_child(sprite)
		_packet_sprites.append(sprite)
	while _packet_sprites.size() > _packets.size():
		var removed: Sprite2D = _packet_sprites.pop_back()
		removed.queue_free()
	for packet_index: int in range(_packets.size()):
		var packet: Dictionary = _packets[packet_index]
		var route: Array = packet.get("route", [])
		if route.is_empty():
			_packet_sprites[packet_index].visible = false
			continue
		var progress: float = float(packet.get("progress", 0.0))
		var segment_index: int = clampi(int(floor(progress)), 0, route.size() - 1)
		var packet_position: Vector2 = _ground_layer.map_to_local(route[segment_index] as Vector2i)
		if segment_index < route.size() - 1:
			var next_position: Vector2 = _ground_layer.map_to_local(route[segment_index + 1] as Vector2i)
			packet_position = packet_position.lerp(next_position, progress - float(segment_index))
		var sprite: Sprite2D = _packet_sprites[packet_index]
		sprite.position = packet_position
		sprite.visible = true
		var resource_type: String = str(packet.get("resource", ""))
		if str(sprite.get_meta("resource_type", "")) != resource_type:
			sprite.texture = _get_packet_texture(resource_type)
			sprite.set_meta("resource_type", resource_type)


func _get_packet_texture(resource_type: String) -> AtlasTexture:
	if _packet_textures.has(resource_type):
		return _packet_textures[resource_type] as AtlasTexture
	var atlas_id: int = int(PACKET_ICON_BY_RESOURCE.get(resource_type, 218))
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = _resource_atlas
	var atlas_column: int = atlas_id % RESOURCE_ATLAS_COLUMNS
	var atlas_row: int = int(atlas_id / RESOURCE_ATLAS_COLUMNS)
	texture.region = Rect2(
		float(atlas_column * RESOURCE_ATLAS_STEP),
		float(atlas_row * RESOURCE_ATLAS_STEP),
		float(RESOURCE_ATLAS_STEP),
		float(RESOURCE_ATLAS_STEP)
	)
	_packet_textures[resource_type] = texture
	return texture
