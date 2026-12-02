extends RefCounted

const Hand = preload("res://game/poker_hand.gd")
const SAMPLES := 180


## Sólo recibe cartas del asiento, comunitarias y datos públicos de las apuestas.
## amount es la apuesta total deseada en esta calle, incluidas las fichas ya puestas.
static func choose(hole: Array[int], board: Array[int], situation: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var legal: Array = situation.legal
	var passive: StringName = &"check" if &"check" in legal else &"call"
	if board.size() == 5 and _board_guarantees_split(hole, board):
		return {"action": passive, "amount": 0}

	var opponents: int = situation.opponents
	var equity := estimate_equity(hole, board, opponents, rng)
	var price: int = situation.to_call
	var pot_after_call: int = situation.pot + price
	var pot_odds := float(price) / maxi(1, pot_after_call)
	var still_to_act := float(situation.players_behind) / maxi(1, opponents)
	var blind: int = situation.big_blind
	var stack: int = situation.stack
	if &"raise" in legal:
		var value_threshold := 1.0 / (opponents + 1) + 0.115 + still_to_act * 0.04
		if price > blind:
			value_threshold += 0.05
		var value_bet := equity > maxf(value_threshold, pot_odds + 0.12)
		# Una subida fuerte y un farol usan el mismo rango de tamaños.
		var raise_by := roundi(pot_after_call * rng.randf_range(0.55, 0.85))
		var raise_to := clampi(int(situation.current_bet) + raise_by, situation.min_raise_to, situation.max_raise_to)
		if value_bet:
			return {"action": &"raise", "amount": raise_to}
		var risk := raise_to - int(situation.street_bet)
		if risk * 5 <= stack * 2:
			var bluff_chance := _bluff_chance(hole, board, situation, equity, pot_odds)
			if bluff_chance > 0.0 and rng.randf() < bluff_chance:
				return {"action": &"raise", "amount": raise_to}

	var required_equity := pot_odds * 1.04 + still_to_act * 0.015
	var cheap_flop: bool = board.is_empty() and price > 0 and situation.current_bet <= 3 * blind and stack >= 9 * price
	if cheap_flop and equity < required_equity:
		# A veces paga por ver el flop contando con las fichas que podría ganar después.
		var speculate_chance := 0.68 if situation.current_bet <= blind else 0.45
		if _has_preflop_potential(hole):
			speculate_chance += 0.28
		if rng.randf() < speculate_chance:
			var implied := 3 * blind + price * mini(2, situation.players_behind)
			required_equity = float(price) / (pot_after_call + implied) + still_to_act * 0.015
	if price > 0 and equity < required_equity and &"fold" in legal:
		return {"action": &"fold", "amount": 0}
	return {"action": passive, "amount": 0}


static func _bluff_chance(hole: Array[int], board: Array[int], situation: Dictionary, equity: float, pot_odds: float) -> float:
	var opponents: int = situation.opponents
	if opponents > 2 or situation.get("foldable_opponents", opponents) != opponents:
		return 0.0
	if board.is_empty():
		# Si sólo están las ciegas en el centro, intenta robarlas antes del flop.
		if situation.current_bet > situation.big_blind or int(situation.pot) * 2 > 3 * int(situation.big_blind):
			return 0.0
		return 0.34 if opponents == 1 else 0.26

	var draw := board.size() < 5 and _has_draw(hole, board)
	if not draw and equity >= 0.35:
		return 0.0 # La mano tiene valor suficiente para buscar un showdown barato.
	var chance := 0.14
	if situation.to_call > 0:
		# Contra una apuesta pequeña puede representar una mano hecha con una subida.
		# Si ya apostó en esta calle y le resuben, abandona este intento de farol.
		if pot_odds > 0.23 or situation.street_bet > 0:
			return 0.0
		chance = 0.18
	elif situation.get("has_initiative", false):
		chance = 0.41 # Apuesta de continuación del último agresor.
	elif situation.players_behind == 0:
		chance = 0.31
	if draw:
		chance += 0.13
	return chance * (0.60 if opponents == 2 else 1.0)


@warning_ignore("integer_division")
static func _has_preflop_potential(hole: Array[int]) -> bool:
	var first := Hand.rank_of(hole[0])
	var second := Hand.rank_of(hole[1])
	var suited: bool = hole[0] / 13 == hole[1] / 13
	return first == second or mini(first, second) >= 10 or (suited and (maxi(first, second) == 14 or absi(first - second) <= 4))


## Si nadie puede mejorar las cinco comunitarias, siempre se recupera al menos
## el coste de igualar. Ejemplos: escalera real en mesa o cuatro ases y un rey.
static func _board_guarantees_split(hole: Array[int], board: Array[int]) -> bool:
	var board_score := Hand.score(board)
	if board_score == Hand.ROYAL_FLUSH:
		return true
	var cards := board.duplicate()
	cards.append_array(hole)
	if Hand.score(cards) != board_score:
		return false
	var unseen := _unseen_cards(hole, board)
	for i in unseen.size() - 1:
		cards[5] = unseen[i]
		for j in range(i + 1, unseen.size()):
			cards[6] = unseen[j]
			if Hand.score(cards) > board_score:
				return false
	return true


static func _unseen_cards(hole: Array[int], board: Array[int]) -> Array[int]:
	var unseen: Array[int] = []
	for card in 52:
		if card not in hole and card not in board:
			unseen.append(card)
	return unseen


## Simula repartos sin reemplazo. Cada empate cuenta como la fracción de bote que cobra el asiento.
static func estimate_equity(hole: Array[int], board: Array[int], opponents: int, rng: RandomNumberGenerator) -> float:
	if opponents == 0:
		return 1.0
	var unseen := _unseen_cards(hole, board)
	var missing := 5 - board.size()
	var draw_count := missing + opponents * 2
	var hero := board.duplicate()
	hero.resize(7)
	hero[5] = hole[0]
	hero[6] = hole[1]
	var rival := hero.duplicate()
	var fixed_score := Hand.score(hero) if missing == 0 else -1
	var share := 0.0
	for trial in SAMPLES:
		# Barajado parcial de Fisher-Yates: basta con extraer las cartas que se van a ver.
		for i in draw_count:
			var j := rng.randi_range(i, unseen.size() - 1)
			var saved := unseen[i]
			unseen[i] = unseen[j]
			unseen[j] = saved
		for i in missing:
			hero[board.size() + i] = unseen[i]
			rival[board.size() + i] = unseen[i]
		var hero_score := fixed_score if missing == 0 else Hand.score(hero)
		var winners := 1
		for opponent in opponents:
			var index := missing + 2 * opponent
			rival[5] = unseen[index]
			rival[6] = unseen[index + 1]
			var opponent_score := Hand.score(rival)
			if opponent_score > hero_score:
				winners = 0
				break
			if opponent_score == hero_score:
				winners += 1
		if winners:
			share += 1.0 / winners
	return share / SAMPLES


@warning_ignore("integer_division")
static func _has_draw(hole: Array[int], board: Array[int]) -> bool:
	var suit_counts: Array[int] = [0, 0, 0, 0]
	var board_ranks := 0
	for card in board:
		suit_counts[card / 13] += 1
		board_ranks |= 1 << Hand.rank_of(card)
	var own_ranks := 0
	for card in hole:
		suit_counts[card / 13] += 1
		own_ranks |= 1 << Hand.rank_of(card)
	for card in hole:
		if suit_counts[card / 13] == 4:
			return true
	board_ranks |= (board_ranks >> 13) & 2
	own_ranks |= (own_ranks >> 13) & 2
	for low in range(1, 11):
		var run := 31 << low
		if (own_ranks & ~board_ranks & run) == 0:
			continue
		var missing := run & ~(own_ranks | board_ranks)
		if missing and (missing & (missing - 1)) == 0:
			return true
	return false
