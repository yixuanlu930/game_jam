extends AcceptDialog

# Los ejemplos comparten la numeración de cartas con el evaluador y el tapete.
const HANDS := [
	["Escalera real", [35, 36, 37, 38, 26], "Diez, jota, dama, rey y as del mismo palo. Es la escalera de color más alta."],
	["Escalera de color", [4, 5, 6, 7, 8], "Cinco valores consecutivos del mismo palo. Entre dos escaleras de color gana la que termina más alto."],
	["Póker", [11, 24, 37, 50, 6], "Cuatro cartas del mismo valor. Primero se compara el póker y después la quinta carta."],
	["Full", [7, 20, 33, 12, 51], "Un trío y una pareja. Un full de ochos y reyes gana a uno de sietes y ases porque se compara primero el trío."],
	["Color", [13, 23, 20, 17, 14], "Cinco cartas del mismo palo. Si hay dos colores, se comparan sus cinco cartas de mayor a menor."],
	["Escalera", [8, 20, 32, 44, 4], "Cinco valores seguidos. El as puede ir tras el rey o antes del 2. A-2-3-4-5 vale como escalera al cinco y pierde ante 2-3-4-5-6."],
	["Trío", [5, 18, 31, 12, 8], "Tres cartas del mismo valor. Si dos jugadores comparten el trío, deciden las dos cartas restantes, de mayor a menor."],
	["Doble pareja", [10, 36, 3, 16, 12], "Dos parejas distintas. Se compara la pareja más alta, luego la segunda y finalmente la quinta carta."],
	["Pareja", [9, 48, 0, 37, 6], "Dos cartas del mismo valor. Entre parejas iguales se comparan las otras tres cartas en orden. Una pareja de dieces con as gana a la misma pareja con rey."],
	["Carta alta", [0, 24, 47, 31, 15], "Si tus cinco cartas no forman otra combinación, cuenta la más alta. Si coincide con la de tu rival, se comparan las siguientes hasta la quinta."],
]


func _ready() -> void:
	for hand: Array in HANDS:
		%Hands.add_item(hand[0])
	%Hands.item_selected.connect(_show_hand)
	%Hands.select(0)
	_show_hand(0)


func _show_hand(index: int) -> void:
	var hand: Array = HANDS[index]
	var cards: Array[int] = []
	cards.assign(hand[1])
	%HandName.text = hand[0]
	%Fan.present(cards, hand[0])
	%Explanation.text = hand[2]
	%DescriptionScroll.scroll_vertical = 0


func open_guide() -> void:
	popup_centered_clamped(Vector2i(690, 510))
	if %Pages.current_tab == 0:
		%Hands.grab_focus()
	else:
		%Pages.get_tab_bar().grab_focus()
