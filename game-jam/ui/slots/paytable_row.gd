extends Control

const Round = preload("res://game/slots_round.gd")

@onready var _amounts: Array[Label] = [%Pay3, %Pay4, %Pay5]


func configure(symbol: int) -> void:
	%Symbol.set_symbol(symbol)
	%Pattern.text = Round.SYMBOL_NAMES[symbol]
	var description := PackedStringArray()
	for i in _amounts.size():
		var multiplier: int = Round.PAYOUTS[symbol][i]
		_amounts[i].text = "×%d" % multiplier
		description.append("%d iguales pagan %d veces la apuesta" % [Round.MIN_MATCH + i, multiplier])
	accessibility_name = "%s. %s." % [Round.SYMBOL_NAMES[symbol], ", ".join(description)]


func highlight(length: int) -> void:
	%Award.visible = length > 0
	for i in _amounts.size():
		_amounts[i].modulate = Color.WHITE if length == 0 or length == Round.MIN_MATCH + i else Color("#b7aaa0")
