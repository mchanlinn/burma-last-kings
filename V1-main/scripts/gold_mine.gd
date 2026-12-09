extends Node2D

signal mine_depleted
signal worker_count_changed(current_workers: int)
signal mine_gold_changed(remaining_gold: int)

@export var owner_player_index: int = 0
@export_range(1, 1000000, 1) var max_gold: int = 10000
@export_range(1, 3, 1) var worker_capacity: int = 3
# Balance value: set this in the Inspector after the production rate is finalized.
@export_range(0.0, 1000.0, 0.1) var gold_per_worker_per_second: float = 1.0

var remaining_gold: int = 0
var assigned_workers: int = 0
var _production_fraction: float = 0.0
var _depleted := false

func _ready() -> void:
    remaining_gold = max_gold
    set_process(true)

func assign_workers(amount: int) -> int:
    assigned_workers = clampi(amount, 0, worker_capacity)
    worker_count_changed.emit(assigned_workers)
    return assigned_workers

func add_workers(amount: int) -> int:
    return assign_workers(assigned_workers + amount)

func remove_workers(amount: int) -> int:
    return assign_workers(assigned_workers - amount)

func _process(delta: float) -> void:
    if _depleted or assigned_workers <= 0 or gold_per_worker_per_second <= 0.0:
        return
    if remaining_gold <= 0:
        _deplete()
        return

    _production_fraction += gold_per_worker_per_second * float(assigned_workers) * delta
    var whole_gold := int(floor(_production_fraction))
    if whole_gold <= 0:
        return

    var produced := mini(whole_gold, remaining_gold)
    _production_fraction -= float(whole_gold)
    remaining_gold -= produced
    mine_gold_changed.emit(remaining_gold)

    var economy := get_node_or_null("/root/EconomyManager")
    if economy != null:
        economy.add_gold(owner_player_index, produced)

    if remaining_gold <= 0:
        _deplete()

func _deplete() -> void:
    if _depleted:
        return
    _depleted = true
    assigned_workers = 0
    set_process(false)
    mine_depleted.emit()
