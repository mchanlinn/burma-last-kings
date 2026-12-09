extends Node

signal player_gold_changed(player_index: int, new_amount: int, delta: int)

const DEFAULT_STARTING_GOLD := 10000

var player_gold: Dictionary = {}

func start_match(players: Array, starting_gold: int = DEFAULT_STARTING_GOLD) -> void:
    player_gold.clear()
    var initial_amount := maxi(0, starting_gold)
    for i in range(players.size()):
        var player: Dictionary = players[i]
        if str(player.get("type", "Open")) != "Open":
            player_gold[i] = initial_amount
            player_gold_changed.emit(i, initial_amount, initial_amount)

func get_gold(player_index: int) -> int:
    return int(player_gold.get(player_index, 0))

func can_afford(player_index: int, amount: int) -> bool:
    return amount >= 0 and get_gold(player_index) >= amount

func spend_gold(player_index: int, amount: int) -> bool:
    if amount < 0 or not can_afford(player_index, amount):
        return false
    player_gold[player_index] = get_gold(player_index) - amount
    player_gold_changed.emit(player_index, get_gold(player_index), -amount)
    return true

func add_gold(player_index: int, amount: int) -> int:
    if amount <= 0 or not player_gold.has(player_index):
        return get_gold(player_index)
    player_gold[player_index] = get_gold(player_index) + amount
    player_gold_changed.emit(player_index, get_gold(player_index), amount)
    return get_gold(player_index)

func reset() -> void:
    player_gold.clear()
