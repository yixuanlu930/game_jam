extends RefCounted

## Orden de las cartas compartido con blackjack: 13 cartas por palo, con el as primero.
enum Category { HIGH_CARD, PAIR, TWO_PAIR, THREE_KIND, STRAIGHT, FLUSH, FULL_HOUSE, FOUR_KIND, STRAIGHT_FLUSH }

const CATEGORY_NAMES := [
	"Carta alta", "Pareja", "Doble pareja", "Trío", "Escalera",
	"Color", "Full", "Póker", "Escalera de color",
]
const RANK_SYMBOLS := ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const ROYAL_FLUSH := (Category.STRAIGHT_FLUSH << 20) | (14 << 16)


static func rank_of(card: int) -> int:
	var rank := card % 13 + 1
	return 14 if rank == 1 else rank


## La categoría precede a cinco rangos de desempate, con cuatro bits por rango.
## Comparar dos puntuaciones equivale a comparar las mejores cinco cartas.
@warning_ignore("integer_division")
static func score(cards: Array[int]) -> int:
	if cards.size() < 5 or cards.size() > 7:
		return -1
	var ranks := 0
	var pairs := 0
	var trips := 0
	var quads := 0
	var suit_counts: Array[int] = [0, 0, 0, 0]
	var flush_suit := -1
	for card in cards:
		var bit := 1 << rank_of(card)
		quads |= trips & bit
		trips |= pairs & bit
		pairs |= ranks & bit
		ranks |= bit
		var suit := card / 13
		suit_counts[suit] += 1
		if suit_counts[suit] == 5:
			flush_suit = suit

	var flush_ranks := 0
	if flush_suit >= 0:
		for card in cards:
			if card / 13 == flush_suit:
				flush_ranks |= 1 << rank_of(card)
		var suited_high := _straight_high(flush_ranks)
		if suited_high > 0:
			return (Category.STRAIGHT_FLUSH << 20) | (suited_high << 16)
	if quads:
		return (Category.FOUR_KIND << 20) | (_top_ranks(quads, 1) << 16) | (_top_ranks(ranks & ~quads, 1) << 12)
	var triple := _top_ranks(trips, 1)
	var other_pairs := pairs & ~(1 << triple)
	if triple and other_pairs:
		return (Category.FULL_HOUSE << 20) | (triple << 16) | (_top_ranks(other_pairs, 1) << 12)
	if flush_ranks:
		return (Category.FLUSH << 20) | _top_ranks(flush_ranks, 5)
	var straight := _straight_high(ranks)
	if straight > 0:
		return (Category.STRAIGHT << 20) | (straight << 16)
	if triple:
		return (Category.THREE_KIND << 20) | (triple << 16) | (_top_ranks(ranks & ~trips, 2) << 8)
	if pairs:
		var pair := _top_ranks(pairs, 1)
		var second := _top_ranks(pairs & ~(1 << pair), 1)
		if second:
			var kickers := ranks & ~(1 << pair) & ~(1 << second)
			return (Category.TWO_PAIR << 20) | (pair << 16) | (second << 12) | (_top_ranks(kickers, 1) << 8)
		return (Category.PAIR << 20) | (pair << 16) | (_top_ranks(ranks & ~pairs, 3) << 4)
	return _top_ranks(ranks, 5)


static func describe(value: int) -> String:
	if value < 0:
		return "—"
	if value == ROYAL_FLUSH:
		return "Escalera real"
	return CATEGORY_NAMES[value >> 20]


## Reconstruye las cinco cartas puntuables en el orden usado para desempatar.
static func describe_five(value: int) -> String:
	if value < 0:
		return "—"
	var first := (value >> 16) & 15
	var second := (value >> 12) & 15
	var third := (value >> 8) & 15
	var fourth := (value >> 4) & 15
	var ranks: Array[int]
	match value >> 20:
		Category.PAIR:
			ranks = [first, first, second, third, fourth]
		Category.TWO_PAIR:
			ranks = [first, first, second, second, third]
		Category.THREE_KIND:
			ranks = [first, first, first, second, third]
		Category.STRAIGHT, Category.STRAIGHT_FLUSH:
			ranks = [first, first - 1, first - 2, first - 3, first - 4]
		Category.FULL_HOUSE:
			ranks = [first, first, first, second, second]
		Category.FOUR_KIND:
			ranks = [first, first, first, first, second]
		_:
			ranks = [first, second, third, fourth, value & 15]
	var symbols := PackedStringArray()
	for rank in ranks:
		symbols.append(RANK_SYMBOLS[rank])
	return " ".join(symbols)


static func _top_ranks(ranks: int, count: int) -> int:
	if ranks == 0:
		return 0
	var packed := 0
	for rank in range(14, 1, -1):
		if ranks & (1 << rank):
			packed = (packed << 4) | rank
			count -= 1
			if count == 0:
				break
	return packed


static func _straight_high(ranks: int) -> int:
	# El as puede ocupar el bit 1 para A-2-3-4-5, además de su bit habitual.
	ranks |= (ranks >> 13) & 2
	var runs := ranks & (ranks << 1) & (ranks << 2) & (ranks << 3) & (ranks << 4)
	return _top_ranks(runs, 1)
