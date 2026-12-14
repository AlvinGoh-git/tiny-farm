extends Control

@onready var label: Label = $Label
@onready var button: Button = $Button


func _ready() -> void:
	print("main ready")
	GameState.coins_changed.connect(_refresh)
	button.pressed.connect(func(): GameState.add_coins(1))
	_refresh(GameState.coins)


func _refresh(value: int) -> void:
	label.text = "Coins: %d" % value
	print("coins = ", value)
