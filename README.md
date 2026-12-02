# Shift Club

Una noche en el Café Medianoche con Vera, fotógrafa, y Nico, DJ. Cada pregunta ofrece cuatro respuestas. La afinidad cambia con tus decisiones y cualquiera de los dos puede poner fin a la cita.

Abre `game-jam/project.godot` con Godot 4.7, pulsa **F5** y elige **Nueva partida**. En la calle, haz clic en el camino de la izquierda para entrar en la **Cafetería** o en el de la derecha para ir al **Casino**. También puedes elegir el camino con las flechas y pulsar **Intro**. Durante una cita, **Esc** abre el menú. **Continuar** retoma la conversación y **Cambiar de lugar** te devuelve al cruce.

En el casino, pasa el ratón por los puestos para ver su contorno y haz clic para entrar. En la **Ruleta** la rueda gira al entrar. Durante los primeros **20 segundos** puedes poner fichas, deshacer la última apuesta o retirarlas todas. Los rivales colocan sus fichas poco a poco durante ese mismo plazo. Al cerrarse las apuestas, la bola pierde velocidad y se detiene en el segundo **30**. Los resultados permanecen visibles **10 segundos** antes de que empiece otra tirada automáticamente.

Pulsa **Volver** o **Esc** para regresar a la sala. Si las apuestas siguen abiertas, recuperas tus fichas al salir. Si tienes monedas apostadas cuando se cierra el tapete, podrás salir al conocer el resultado. Como espectador puedes salir en cualquier momento.

La ruleta usa un solo cero. Un pleno devuelve 36 veces lo apostado, una docena o columna devuelve 3 veces y las apuestas de color, paridad o mitad devuelven 2 veces. Estos importes incluyen la ficha inicial. Si sale el cero, solo cobra el pleno al cero.

Al entrar en la ruleta recibes un asiento al azar entre **J1** y **J6**, distinto del de tu visita anterior. Lo reconoces por tu retrato y la etiqueta **Tú**, y lo conservas durante la visita. Cada tirada empieza contigo en la mesa. Pueden incorporarse hasta cinco rivales, de uno en uno, antes de colocar sus fichas. Tus fichas doradas llevan tu número y las fichas rojas llevan el del rival que las colocó. Al terminar la tirada, el panel muestra cuánto apostó cada participante y qué premio cobró, incluida la ficha ganadora. Tras los diez segundos de resultados, los rivales se marchan y se sortea el grupo de la siguiente tirada.

Haz clic en una respuesta o usa las teclas **1–4**. El botón o la tecla **SHIFT** rechazan la cita. **Enter** avanza tras una presentación o una despedida.

Empiezas cada partida con 100 monedas. La cafetería y el casino comparten el saldo. Para ajustar la cantidad inicial en el editor, selecciona **PlayerWallet** en `res://game_session.tscn` y cambia **Starting Coins** en el Inspector.

En algunas preguntas aparece el camarero junto a la barra. Haz clic en él o pulsa **C** para llamarlo. Al elegir una bebida, pagas el precio de la carta e invitas al NPC. Su reacción muestra cuánto cambia la afinidad. Puedes invitar una vez por pregunta. **Ahora no** o **Esc** cierran la carta y te devuelven a la misma conversación. [Ver la carta en el juego](carta-del-cafe.png)

![Una cita con Vera en el Café Medianoche](vista-previa.png)

## Blackjack

En el casino, entra en **Blackjack**, elige una apuesta par de al menos dos monedas y pulsa **Repartir**. Tu asiento está en la parte inferior de la mesa circular. Desde el centro, el crupier reparte una carta por asiento en dos vueltas. Juegas contra él junto a un máximo de tres rivales. Su segunda carta queda tapada mientras se juegan las manos.

El indicador dorado señala a quién se dirige el crupier. La pregunta aparece junto a su retrato y la respuesta, en el asiento de quien juega. Cuando te pregunte, puedes tomarte el tiempo que necesites para elegir un botón. Si separas cartas, el crupier te pregunta por cada mano. Al terminar puedes seleccionar **M1**, **M2** y las demás manos para revisar sus cartas y resultados.

Puedes **pedir**, **plantarte**, **doblar** con las dos primeras cartas o **separar** dos cartas de igual valor hasta tener cuatro manos. Doblar compromete otra apuesta igual y te da una última carta. Tras separar ases, cada as recibe una sola carta. Puedes **rendirte** con tu mano inicial y recuperar la mitad. Si el crupier muestra un as, puedes comprar un **seguro** por la mitad de tu apuesta antes de que compruebe si tiene blackjack.

La mesa usa seis barajas. El as vale 1 u 11 y el crupier se planta al llegar a 17, incluido el 17 suave. Una victoria paga 1 a 1 y un blackjack inicial paga 3 a 2. En un empate recuperas la apuesta. El resumen muestra lo apostado y el total cobrado por cada participante. Al terminar puedes iniciar otra ronda o volver a la sala.

Los rivales usan estrategia básica. En su turno consultan el total, si tienen un as que vale 11, si hay una pareja, la carta visible del crupier y las acciones permitidas con su saldo. Por ejemplo, con dos ochos frente a un diez separan si pueden. Con un seis y un diez se plantan frente a un seis del crupier y se rinden frente a un diez si aún pueden hacerlo. Rechazan el seguro. La cantidad que apuestan antes del reparto se elige al azar entre las que pueden pagar.

## Póker

En el casino, entra en **Póker** y pulsa **Repartir** para jugar al Texas Hold’em sin límite contra **Alma, Bruno, Inés y Leo**. Cada participante recibe dos cartas privadas. El primer botón de reparto se sortea y después cambia de asiento en cada mano. Los dos jugadores siguientes ponen las ciegas de **1 y 2 monedas**. Las cinco cartas comunitarias aparecen en tres etapas, con apuestas antes y después del reparto. El **flop** descubre tres, el **turn** añade la cuarta y el **river** completa la mesa.

En tu turno puedes **pasar** si ya has cubierto la apuesta, **igualar**, **subir** o **retirarte**. La cifra junto a **Subir a** es el total que quieres poner en esa ronda de apuestas. **Todo** compromete las fichas que te quedan. Si otro jugador apuesta más de lo que puedes cubrir, su exceso se disputa en un bote lateral entre quienes lo igualen. El desglose del resultado indica quién cobra cada bote y qué importe se devuelve cuando nadie iguala una apuesta.

Ganas si todos los demás se retiran o si al final tienes la **mejor combinación de cinco cartas** entre las dos tuyas y las cinco comunitarias. También puedes jugar con las cinco de la mesa. Abre **Reglas** para comparar ejemplos de las diez manos. De mayor a menor son **escalera real, escalera de color, póker, full, color, escalera, trío, doble pareja, pareja y carta alta**.

El orden de las cartas es **A, K, Q, J, 10, 9, 8, 7, 6, 5, 4, 3 y 2**. El as también puede abrir la escalera A-2-3-4-5, que pierde ante 2-3-4-5-6. Los cuatro palos tienen el mismo valor. Para desempatar se comparan los valores de la combinación y después las cartas restantes de esa mano de cinco. Por ejemplo, una pareja de damas con as supera a una pareja de damas con rey como carta más alta de acompañamiento. Si las cinco empatan, se comparte el bote.

Después de cada decisión, el jugador anuncia su jugada junto a su retrato. La mesa deja **2,4 segundos** para leerla antes de dar paso al siguiente turno o reparto. Cuando alguien aporta fichas, el bote muestra cuánto ha añadido. Al acabar la mano, las fichas viajan desde el centro hasta el asiento que las cobra. En un empate verás un envío por ganador. Cada bote lateral y cada devolución se muestran por separado, y el saldo de cada asiento sube al llegar sus fichas.

Cada rival estima su parte del bote simulando **180 repartos** con sus dos cartas, las comunitarias visibles y el número de contrincantes que siguen en juego. Compara esa estimación con el coste de igualar y tiene en cuenta quién hizo la última subida. Antes del flop, si tiene fichas de sobra, iguala más a menudo la ciega o una subida de hasta tres ciegas grandes, especialmente con parejas o cartas coordinadas. Con una mano débil puede intentar llevarse las ciegas, seguir apostando después del flop si ya había subido o responder a una apuesta pequeña con una subida de farol. Sus apuestas de farol y sus apuestas con cartas fuertes usan el mismo rango de tamaños. Intenta estos faroles frente a uno o dos rivales que todavía puedan retirarse y arriesga hasta el 40 % de sus fichas disponibles en cada intento. Los cuatro conservan sus fichas entre manos durante la visita. Si uno se queda a cero, vuelve a comprar 100 fichas para la siguiente mano.

## Tragaperras

Entra en **Tragaperras** desde la sala del casino. Elige una apuesta de **1, 2, 5, 10 o 20 monedas** y pulsa **Girar** o acciona la palanca. La ventana muestra **cinco filas y cinco columnas**. Cada columna es un rodillo y los cinco se detienen de izquierda a derecha.

Una apuesta cubre **once líneas**. Hay cinco horizontales, dos diagonales de esquina a esquina, dos en V y dos en zigzag. Para cobrar, reúne **3, 4 o 5 figuras iguales seguidas desde el primer rodillo** en uno de esos recorridos. Cada línea paga por su coincidencia más larga. Si aciertas varias líneas, sus premios se suman. Abre **Líneas** para explorar los recorridos y usa las flechas del resultado para revisar cada premio.

| Figura | 3 iguales | 4 iguales | 5 iguales |
| --- | ---: | ---: | ---: |
| Diamante | ×12 | ×50 | ×250 |
| Siete | ×10 | ×40 | ×150 |
| BAR | ×5 | ×16 | ×60 |
| Campana | ×4 | ×9 | ×30 |
| Ciruela | ×3 | ×7 | ×20 |
| Naranja | ×2 | ×6 | ×15 |
| Limón | ×2 | ×5 | ×12 |
| Cerezas | ×2 | ×4 | ×10 |

Los multiplicadores se aplican a la apuesta total. Por ejemplo, si apuestas 5 monedas, cuatro campanas seguidas desde la izquierda en una diagonal pagan 45 monedas. La máquina abona el premio al monedero compartido al detenerse el quinto rodillo. La probabilidad de terminar una tirada con más monedas es del **21,70 %**.

## Dados

Entra en **Dados**, elige **Pase** o **No pase**, selecciona 1, 2, 5, 10 o 20 monedas y pulsa **Lanzar dados**. Cuenta la suma de las dos caras. La primera tirada puede resolver tu apuesta o fijar un **punto**.

| Primera tirada | Pase | No pase |
| --- | --- | --- |
| 7 u 11 | Ganas | Pierdes |
| 2 o 3 | Pierdes | Ganas |
| 12 | Pierdes | Recuperas la apuesta |
| 4, 5, 6, 8, 9 o 10 | Se fija el punto | Se fija el punto |

Con un punto en la mesa, sigue lanzando con la misma apuesta. **Pase** gana si repites el punto antes del 7. **No pase** gana si el 7 sale primero. Los demás totales dejan la apuesta en juego. Por ejemplo, si apuestas **5 monedas a Pase** y sale un **8**, un 5 intermedio te deja seguir y un segundo 8 te permite cobrar **10 monedas**, incluida tu apuesta. Cuando se resuelve la línea, puedes jugar otra ronda o volver a la sala.

**Campo** es una apuesta opcional que puedes añadir antes de cualquier tirada. Con **3, 4, 9, 10 u 11** cobras el doble de lo apostado y con **2 o 12** cobras el triple. Con **5, 6, 7 u 8** pierdes esa apuesta. Campo se liquida con esa tirada y vuelve a cero. El panel **Apuestas y cobros** muestra por separado lo ocurrido en la línea y en Campo.

## Editar una cita

En el panel **Sistema de archivos**, abre `res://content/vera.tres` o `res://content/nico.tres`. El Inspector muestra el nombre, la ocupación, el lugar, el retrato y el fondo. Para cambiar una imagen, importa la nueva textura al proyecto y arrástrala a **Portrait** o **Background**.

El escenario admite retratos PNG con fondo transparente. El avatar del jugador se encuentra en `res://art/player.png`. Puedes sustituirlo por otra imagen cuadrada con el mismo nombre.

**Opening Lines** contiene las frases que el NPC dice antes de preguntar. Déjalo vacío para mostrar directamente la primera pregunta. **Questions** fija el orden de la conversación. Abre cada pregunta para editar **Prompt** y sus cuatro **Answers**. Cada respuesta tiene un **Text** visible y un **Score Delta** que suma o resta afinidad.

Cada respuesta admite también una **Reply** opcional. El NPC dice esa réplica al presentar la siguiente pregunta. Puedes dejarla vacía para pasar directamente a la pregunta. Al terminar la cita, el NPC usa la frase de despedida del perfil.

**Starting Score** fija la afinidad inicial. Si una respuesta deja el total en **Rejection Threshold** o por debajo, el NPC termina la cita con **Rejected Line**. Tras la última pregunta, alcanzar **Success Threshold** activa **Success Line**. El resto de citas que llegan al final usan **Neutral Line**.

## Editar el servicio de bebidas

- En el recurso de una pregunta, activa **Waiter Available** para que el camarero aparezca en la barra durante esa intervención.
- En `res://content/drinks/` puedes editar el nombre, descripción, precio e icono de cada bebida. Para añadir una, crea un recurso **CafeDrink** y arrástralo al array **Drinks** de `res://content/drink_menu.tres`. El orden del array es el de la carta.
- En el perfil del NPC, añade una **DrinkPreference** a **Drink Preferences**, selecciona el mismo recurso de bebida que en la carta e indica su **Affinity Gain** y su **Reply**. Una bebida sin preferencia asignada usa **Default Drink Reply** y aporta cero puntos.

## Añadir un NPC

1. Duplica un perfil `.tres` de `res://content/` con un nombre nuevo. Sus preguntas y respuestas están guardadas en el propio archivo.
2. Edita el perfil duplicado. Para ampliar el diálogo, añade un recurso **DateQuestion** al array **Questions** y asígnale cuatro recursos **DateAnswer** en **Answers**.
3. Abre `res://content/catalog.tres`, añade un elemento a **Encounters** y arrastra el nuevo perfil a ese espacio. El orden del array determina el orden de las citas.
4. Guarda los recursos y pulsa F5 para probar el recorrido completo.
