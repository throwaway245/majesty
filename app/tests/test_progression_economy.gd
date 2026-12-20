extends SceneTree

const ECONOMY_SCRIPT: GDScript = preload("res://src/game/resource_economy.gd")
const MAP_SCRIPT: GDScript = preload("res://src/world/overworld_map.gd")
const WAVE_SCRIPT: GDScript = preload("res://src/game/wave_director.gd")
const TRANSITION_SCRIPT: GDScript = preload("res://src/ui/kingdom_transition.gd")
const TRADE_PANEL_SCRIPT: GDScript = preload("res://src/ui/trade_panel.gd")

var _failures: int = 0
var _captured_payout: Dictionary = {}
var _captured_terms: Dictionary = {}
var _wagon_return_count: int = 0
var _wave_end_count: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_economy_spending()
	_test_trade_rates()
	await _test_trade_contracts()
	await _test_wave_loss_and_boss_unlock()
	_test_prestige_penalty()
	if _failures == 0:
		print("PASS: 15-wave progression, trade rates and delivery, repeat-on-escape hearts, and resource costs")
		quit(0)
	else:
		quit(1)


func _test_economy_spending() -> void:
	var economy: Node = ECONOMY_SCRIPT.new() as Node
	root.add_child(economy)
	_expect(int(economy.call("get_balance", "wood")) == 486, "Wood should start at the HUD's tracked balance.")
	_expect(int(economy.call("get_balance", "gold")) == 12800, "Gold should start at the HUD's tracked balance.")
	_expect(bool(economy.call("can_afford", {"wood": 30})), "Starting wood should afford a farm.")
	_expect(bool(economy.call("spend", {"wood": 30})), "An affordable building cost should be charged.")
	_expect(int(economy.call("get_balance", "wood")) == 456, "Spending should reduce the live wood balance.")
	_expect(not bool(economy.call("spend", {"stone": 999})), "Unaffordable costs should never spend resources.")
	_expect(int(economy.call("get_balance", "stone")) == 302, "A rejected cost must leave resources unchanged.")
	var map: Node = MAP_SCRIPT.new() as Node
	_expect(map.call("_building_costs", "Hut") == {"wood": 15}, "Huts should use their displayed wood cost.")
	_expect(map.call("_building_costs", "Well") == {"stone": 20}, "Wells should use their displayed stone cost.")
	_expect(map.call("_building_costs", "Pipe").is_empty(), "Pipes must remain costless.")
	map.free()
	economy.free()


func _test_trade_rates() -> void:
	_expect(int(WAVE_SCRIPT.TOTAL_WAVES) == 15, "The test kingdom should have exactly fifteen waves.")
	for resource_type: String in ["wood", "stone", "food", "iron", "water"]:
		var sell_rate: int = int(TRADE_PANEL_SCRIPT.SELL_RATES[resource_type])
		var buy_rate: int = int(TRADE_PANEL_SCRIPT.BUY_RATES[resource_type])
		_expect(sell_rate > 0, "Every tradable resource should have a sale rate.")
		_expect(buy_rate == sell_rate * 2, "Buying should cost exactly twice the sale rate.")


func _test_trade_contracts() -> void:
	var economy: Node = ECONOMY_SCRIPT.new() as Node
	root.add_child(economy)
	var trade_panel: Control = TRADE_PANEL_SCRIPT.new() as Control
	trade_panel.call("configure", economy)
	root.add_child(trade_panel)
	trade_panel.connect("depart_requested", Callable(self, "_capture_trade"))
	await process_frame
	trade_panel.call("open_for_wave", 1, 15, false)
	(trade_panel.get("_amount") as SpinBox).value = 20
	trade_panel.call("_commit_trade")
	_expect(int(economy.call("get_balance", "wood")) == 466, "Selling should charge the offered resource at departure.")
	_expect(int(economy.call("get_balance", "gold")) == 12800, "Sale proceeds must wait until the caravan returns.")
	_expect(int(_captured_payout.get("gold", 0)) == 100, "Selling 20 wood should return 100 gold at the quoted rate.")
	economy.call("add_resource", "gold", int(_captured_payout.get("gold", 0)))
	_expect(int(economy.call("get_balance", "gold")) == 12900, "Sale proceeds should be credited after the trip.")

	trade_panel.call("open_for_wave", 2, 15, false)
	trade_panel.call("_set_selling", false)
	trade_panel.call("_select_resource", "stone")
	(trade_panel.get("_amount") as SpinBox).value = 10
	trade_panel.call("_commit_trade")
	_expect(int(economy.call("get_balance", "gold")) == 12760, "Buying 10 stone should charge 140 gold immediately.")
	_expect(int(economy.call("get_balance", "stone")) == 302, "Purchased goods must wait until the caravan returns.")
	_expect(int(_captured_payout.get("stone", 0)) == 10, "The return cargo should contain the requested stone.")
	economy.call("add_resource", "stone", int(_captured_payout.get("stone", 0)))
	_expect(int(economy.call("get_balance", "stone")) == 312, "Purchased resources should be credited on return.")
	trade_panel.queue_free()
	economy.queue_free()
	await process_frame


func _capture_trade(payout: Dictionary, terms: Dictionary) -> void:
	_captured_payout = payout.duplicate()
	_captured_terms = terms.duplicate()


func _on_trade_wagon_home() -> void:
	_wagon_return_count += 1


func _on_wave_ended(_wave_number: int, _cleared: bool) -> void:
	_wave_end_count += 1


func _test_wave_loss_and_boss_unlock() -> void:
	var overworld: Node = MAP_SCRIPT.new() as Node
	root.add_child(overworld)
	await process_frame
	overworld.connect("trade_wagon_home", Callable(self, "_on_trade_wagon_home"))
	overworld.call("dispatch_trade_wagon")
	_expect(bool(overworld.get("_trade_wagon").visible), "The horse wagon should leave when a trade contract departs.")
	overworld.call("return_trade_wagon")
	await create_timer(3.2).timeout
	_expect(not bool(overworld.get("_trade_wagon").visible), "The trade wagon should return home at the end of its trip.")
	_expect(_wagon_return_count == 1, "The returning wagon should deliver one return signal.")

	var director: Node2D = WAVE_SCRIPT.new() as Node2D
	root.add_child(director)
	director.connect("wave_ended", Callable(self, "_on_wave_ended"))
	director.call("configure", overworld)
	director.call("start_wave")
	_expect(int(director.get("_wave_number")) == 1, "The test should start on wave one.")
	director.call("_on_enemy_escaped")
	_expect(_wave_end_count == 1, "A failed attempt should end the caravan's one-wave journey.")
	_expect(int(director.get("_hearts")) == 2, "One escape must cost exactly one heart.")
	_expect(bool(director.get("_retry_wave")), "A lost wave must be marked for a same-wave retry.")
	director.call("start_wave")
	_expect(int(director.get("_wave_number")) == 1, "Retrying must not advance the wave number.")
	director.call("_on_enemy_escaped")
	_expect(int(director.get("_hearts")) == 1, "A second escape should consume only the second heart.")
	director.call("start_wave")
	director.call("_on_enemy_escaped")
	_expect(int(director.get("_hearts")) == 0, "A third escape should use the final heart.")
	_expect(not bool(director.get("_retry_wave")), "The kingdom should end when no hearts remain.")
	director.queue_free()
	await process_frame

	var boss_director: Node2D = WAVE_SCRIPT.new() as Node2D
	root.add_child(boss_director)
	boss_director.connect("wave_ended", Callable(self, "_on_wave_ended"))
	boss_director.call("configure", overworld)
	boss_director.set("_wave_number", 14)
	boss_director.call("start_wave")
	var enemies: Array = boss_director.get("_enemies")
	_expect(enemies.size() == 1, "The fifth wave should contain a single boss.")
	if not enemies.is_empty():
		_expect(bool(enemies[0].get("is_boss")), "The final enemy should be flagged as the boss.")
		_expect(int(enemies[0].get("health")) == 48, "The final boss should have its configured boss health.")
		enemies[0].call("take_damage", 999)
		await process_frame
		boss_director.call("_process", 0.01)
		_expect(bool(boss_director.get("_boss_victory")), "Defeating the final boss should unlock prestige.")
		_expect(int(boss_director.get("_wave_number")) == 15, "The boss should be the fixed fifteenth wave.")
		_expect(_wave_end_count == 4, "A cleared boss wave should close its one-wave trade journey.")
	boss_director.queue_free()
	overworld.queue_free()
	await process_frame


func _test_prestige_penalty() -> void:
	var transition: Control = TRANSITION_SCRIPT.new() as Control
	transition.call("set_hearts_lost", 1)
	_expect(int(transition.get("_reputation")) == 17057, "One lost heart should reduce final prestige by 25%.")
	transition.call("set_hearts_lost", 2)
	_expect(int(transition.get("_reputation")) == 11372, "Two lost hearts should reduce final prestige by 50%.")
	transition.free()


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error("FAIL: " + message)
