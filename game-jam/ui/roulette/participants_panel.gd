extends VBoxContainer

const PLAYER_PORTRAIT := preload("res://art/player.png")
const NPC_PORTRAITS: Array[Texture2D] = [
	preload("res://art/casino/portraits/j1.png"),
	preload("res://art/casino/portraits/j3.png"), preload("res://art/casino/portraits/j4.png"),
	preload("res://art/casino/portraits/j5.png"), preload("res://art/casino/portraits/j6.png"),
]
const PLAYER_COLOR := Color("#ffda8e")
const NPC_COLOR := Color("#ff9d99")
const MOVE_SECONDS := 0.42
const PORTRAIT_TRAVEL := 14.0
const PORTRAIT_NODE := ^"Content/Head/PortraitSlot/Portrait"

var cards: Array[PanelContainer] = []
var seated: Array[int] = []
var motions: Dictionary[PanelContainer, Tween] = {}
var npc_frame: StyleBoxFlat
var player_frame: StyleBoxFlat


func _ready() -> void:
	var template: PanelContainer = $Seats/Card
	npc_frame = template.get_theme_stylebox(&"panel") as StyleBoxFlat
	player_frame = npc_frame.duplicate() as StyleBoxFlat
	player_frame.border_color = PLAYER_COLOR
	var seat_count := NPC_PORTRAITS.size() + 1
	for seat in range(1, seat_count + 1):
		var card := template if seat == 1 else template.duplicate() as PanelContainer
		if seat != 1:
			$Seats.add_child(card)
		card.name = "Seat%d" % seat
		card.hide()
		cards.append(card)
		card.get_node("Content/Head/Identity/Number").text = "Jugador %d" % seat


func present(rows: Array[Dictionary]) -> void:
	var settled := not rows.is_empty() and int(rows[0].payout) >= 0
	$Heading.text = "Resultados de la tirada" if settled else "Participantes · %d/%d" % [rows.size(), cards.size()]
	var next_seats: Array[int] = []
	for row in rows:
		var seat := int(row.seat)
		next_seats.append(seat)
		var card := cards[seat - 1]
		if not seated.has(seat):
			_seat_participant(card, row, settled)
		elif settled and motions.has(card):
			_stop_motion(card)
			card.modulate.a = 1.0
			card.get_node(PORTRAIT_NODE).position.x = 0.0
		card.get_node("Content/Wager/Amount").text = str(row.stake)
		card.get_node("Content/Prize").visible = settled
		var prize: Label = card.get_node("Content/Prize/Amount")
		prize.text = str(row.payout) if settled else ""
		prize.modulate = Color("#b0b5b2") if row.payout == 0 else Color.WHITE
	var delay := 0.0
	for seat in range(1, cards.size() + 1):
		var card := cards[seat - 1]
		if next_seats.has(seat) or not card.visible:
			continue
		if settled:
			_stop_motion(card)
			card.hide()
		elif seated.has(seat):
			card.get_node("Content/Head/Identity/Role").text = "Saliendo"
			card.get_node("Content/Wager").hide()
			card.get_node("Content/Prize").hide()
			_animate_presence(card, false, delay)
			delay += 0.07
	seated = next_seats


func _seat_participant(card: PanelContainer, row: Dictionary, settled: bool) -> void:
	var role: Label = card.get_node("Content/Head/Identity/Role")
	role.text = "Tú" if row.is_human else "NPC"
	role.modulate = PLAYER_COLOR if row.is_human else NPC_COLOR
	card.add_theme_stylebox_override(&"panel", player_frame if row.is_human else npc_frame)
	var portrait: TextureRect = card.get_node(PORTRAIT_NODE)
	portrait.texture = PLAYER_PORTRAIT if row.is_human else NPC_PORTRAITS[int(row.portrait_index)]
	$Seats.move_child(card, 0 if row.is_human else -1)
	card.get_node("Content/Wager").show()
	card.show()
	if row.is_human or settled:
		_stop_motion(card)
		card.modulate.a = 1.0
		portrait.position.x = 0.0
	else:
		_animate_presence(card, true, 0.0)


func _animate_presence(card: PanelContainer, arriving: bool, delay: float) -> void:
	_stop_motion(card)
	var portrait: TextureRect = card.get_node(PORTRAIT_NODE)
	if arriving:
		card.modulate.a = 0.0
		portrait.position.x = -PORTRAIT_TRAVEL
	var tween := card.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	motions[card] = tween
	tween.tween_property(card, "modulate:a", 1.0 if arriving else 0.0, MOVE_SECONDS).set_delay(delay)
	tween.tween_property(portrait, "position:x", 0.0 if arriving else PORTRAIT_TRAVEL, MOVE_SECONDS).set_delay(delay)
	tween.finished.connect(_finish_motion.bind(card, arriving))


func _stop_motion(card: PanelContainer) -> void:
	if motions.has(card):
		motions[card].kill()
		motions.erase(card)


func _finish_motion(card: PanelContainer, arriving: bool) -> void:
	motions.erase(card)
	if not arriving:
		card.hide()
