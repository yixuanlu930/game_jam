extends RefCounted

## Estrategia básica para seis barajas, crupier plantado en 17 suave y doblaje tras separar.
## El motor expresa el as visible o una pareja de ases como 11 y usa 0 si no hay pareja.
static func choose(total: int, soft: bool, pair_value: int, dealer_value: int, legal: Array[StringName]) -> StringName:
	if &"decline_insurance" in legal:
		return &"decline_insurance"
	if &"split" in legal and _should_split(pair_value, dealer_value):
		return &"split"
	if &"surrender" in legal and not soft:
		if (total == 16 and dealer_value >= 9) or (total == 15 and dealer_value == 10):
			return &"surrender"
	if &"double" in legal and _should_double(total, soft, dealer_value):
		return &"double"
	if &"stand" in legal and _should_stand(total, soft, dealer_value):
		return &"stand"
	if &"hit" in legal:
		return &"hit"
	if &"stand" in legal:
		return &"stand"
	return &"" if legal.is_empty() else legal[0]


static func _should_split(pair_value: int, dealer: int) -> bool:
	match pair_value:
		8, 11: return true
		2, 3, 7: return dealer <= 7
		4: return dealer == 5 or dealer == 6
		6: return dealer <= 6
		9: return dealer <= 6 or dealer == 8 or dealer == 9
	return false


static func _should_double(total: int, soft: bool, dealer: int) -> bool:
	if soft:
		match total:
			13, 14: return dealer >= 5 and dealer <= 6
			15, 16: return dealer >= 4 and dealer <= 6
			17, 18: return dealer >= 3 and dealer <= 6
	else:
		match total:
			9: return dealer >= 3 and dealer <= 6
			10: return dealer <= 9
			11: return dealer <= 10
	return false


static func _should_stand(total: int, soft: bool, dealer: int) -> bool:
	if soft:
		# Con 18 suave frente a 3–6, plantarse sustituye al doblaje si no se permite.
		return total >= 19 or (total == 18 and dealer <= 8)
	if total >= 17:
		return true
	if total >= 13:
		return dealer <= 6
	return total == 12 and dealer >= 4 and dealer <= 6
