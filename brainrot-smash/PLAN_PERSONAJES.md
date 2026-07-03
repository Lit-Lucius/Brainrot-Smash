# Plan: arquitectura de personajes heredable + selección de personajes

> Este archivo es el punto de partida para un chat nuevo. Pégalo o pide que se lea
> completo antes de pedir cambios. Reemplaza la necesidad de reexplicar el
> historial de la conversación anterior.

## Contexto (estado real del proyecto a la fecha de este documento)

- **TTS (`characters/tung_tung_sahur.gd` + `characters/tts.tscn`)** es el único
  personaje con combate 100% funcional: combo de 3 golpes encadenables, hitbox
  detectado por el propio dueño del personaje (no solo el servidor), daño/knockback
  estilo Smash, sin desfase perceptible ni para el host ni para el que se une.
- **CadCCesito (`characters/cadccesito.gd` + `characters/CadCCesito.tscn`)** tiene
  script y hitboxes, pero **usa el patrón viejo** (detección de golpes solo en el
  servidor vía `multiplayer.is_server()`, conectada en `_ready()`). Le falta el
  mismo fix que a TTS: mover la conexión de hitboxes a `setup()` y usar
  `report_hit()` en vez de llamar `receive_damage()` directo.
- **Tralalero, Popeye, Capuccino y Adán** (`characters/Tralalero.tscn`,
  `Popeye.tscn`, `Capuccino.tscn`, `Adán.tscn`) **no tienen script propio ni
  hitboxes**. Solo tienen sprites y animaciones ya cargadas en su AnimationPlayer
  (Idle, Run/Walk, Jump, Fall, Attack, Air, Special Attack...). Su nodo
  `AttackPivot` existe pero está vacío (sin ningún `Area2D` hijo). Son arte listo,
  cero lógica de combate.
- **`scenes/player.gd`** es la clase base (`Player`) de la que heredan todos.
  Ya tiene: stocks, daño %, knockback estilo Smash, hitstun, drop-through de
  plataformas, y el pipeline de red "el atacante reporta su golpe"
  (`report_hit()` / `preview_hit()` / `_request_apply_damage()` /
  `set_hitbox_monitoring()`). También tiene variables de configuración
  (`SPEED`, `JUMP_VELOCITY`, `dano_base_normal`, `dano_min_especial`,
  `dano_max_bono_especial`, `anim_idle`, `anim_run`, etc.) pero **no todas son
  `@export`** — hoy solo se pueden ajustar por código en el `_ready()` de cada
  personaje hijo (mirar `characters/cadccesito.gd` como ejemplo del patrón).
- **`lobby/character_select_screen.gd`**: el array `CHARACTERS` solo tiene a
  TTS desbloqueado (índice 0); los otros 5 slots son `"???"` bloqueados sin
  textura ni nombre.
- **`scenes/main.gd`**: **ignora por completo** la selección de personaje.
  Usa un solo campo `@export var player_escene: PackedScene` fijo para
  instanciar a TODOS los jugadores, sin mirar `Statics.PlayerData.character`
  (que es donde `character_select_screen.gd` guarda el índice elegido). Aunque
  se llene el menú de selección, si no se arregla esto, elegir cualquier
  personaje seguirá spawneando siempre el mismo.

## Objetivo de esta etapa

1. Subir al `player.gd` compartido lo que hoy vive solo en TTS pero es
   genérico (para no reescribirlo por cada personaje nuevo).
2. Dejar los "stats" de cada personaje ajustables sin tocar código (vía
   Inspector de Godot, con `@export`).
3. Darle combate funcional a Tralalero, Popeye, Capuccino y Adán, reusando el
   motor compartido.
4. Actualizar CadCCesito al patrón nuevo (mismo fix que TTS).
5. Llenar el menú de selección de personajes y hacer que `main.gd` de verdad
   respete lo elegido.

## Decisión de arquitectura: qué va en la base vs qué va en cada personaje

**Capa A — En `player.gd` (compartido, no se toca por personaje):**
- Todo lo que ya tiene: daño/knockback/hitstun/stocks/drop-through/red.
- Promover a `@export` (hoy son `var` normales, no aparecen en el Inspector):
  `dano_base_normal`, `dano_min_especial`, `dano_max_bono_especial`.
  (`SPEED` y `JUMP_VELOCITY` ya son `@export`, dejarlos como están).
- Opcional pero recomendado: agregar `@export var weight: float = 1.0` y usarlo
  para dividir/escalar `kb_x`/`kb_y` en `receive_damage()`, para poder tener
  personajes "pesados" que vuelan menos y "livianos" que vuelan más, además de
  la velocidad/daño propio de cada uno.
- **Extraer el motor de combo de TTS** (`_combo_active` / `_combo_buffered` /
  ventana de gracia / encadenado) desde `tung_tung_sahur.gd` hacia una función
  reutilizable en `player.gd`, parametrizada por listas de animaciones, daños
  y duraciones (algo como `run_combo(anims: Array[String], damages: Array[int],
  durations: Array[float])`). Así un personaje futuro con 1 o 2 golpes usa el
  mismo motor sin copiar el timer/estado a mano. **Importante:** al extraerlo,
  `tung_tung_sahur.gd` debe seguir funcionando exactamente igual que ahora
  (mismo timing, mismo feeling) — es una extracción, no un rediseño.

**Capa B — En el script de cada personaje (único por personaje):**
- Qué animaciones tiene y sus nombres exactos.
- Dónde están sus hitboxes (`AttackPivot/NombreDelArea`) y su forma/tamaño.
- Los valores concretos de sus stats (asignados en `_ready()`/`setup()`, o
  directamente en el Inspector del `.tscn` gracias al `@export` de la Capa A).
- La llamada a `ejecutar_ataque_normal()`/`ejecutar_ataque_especial()` usando
  el motor compartido (o lógica propia si un personaje quiere algo distinto
  a "combo de N golpes").

## Sobre las hitboxes: qué puede hacer la IA y qué conviene hacer a mano

La IA (el próximo chat) puede crear la estructura completa por cada personaje:
nodo `Area2D` + `CollisionShape2D` dentro de `AttackPivot`, el script con la
conexión de señales, y el llamado al motor de combo — todo por texto, sin abrir
Godot. Puede incluso poner una forma y posición **de partida razonable**
(copiando proporciones de las hitboxes que ya existen en TTS/CadCCesito,
ajustadas al tamaño del sprite de cada personaje).

Lo que la IA **no puede hacer bien a ciegas** es afinar la posición/tamaño
exacto de esa hitbox para que calce visualmente con el frame de impacto de
CADA animación de ataque particular (el "Attack" de Popeye dura 1.8s con 9
frames, el de Adán no tiene ni siquiera `loop_mode` definido y dura distinto,
etc.) — eso requiere ver el sprite moviéndose en el editor. Es normal y
esperable tener que:
1. Dejar que el chat siguiente arme la hitbox "de partida" para los 4 personajes.
2. Abrir Godot, reproducir la animación "Attack" de cada uno cuadro por
   cuadro, y arrastrar la `CollisionShape2D` (y ajustar los tiempos del
   method-track que enciende/apaga el hitbox) hasta que calce con el golpe.

Esto no es un fracaso del plan, es la parte que le toca al ojo humano.

## Orden recomendado (para hacerlo "de una" con el menor riesgo de romper TTS)

1. **Refactor de la Capa A en `player.gd`** (una sola vez): exportar los stats
   de daño, extraer el motor de combo genérico. Verificar que TTS sigue
   funcionando idéntico después de este paso (es el paso de mayor riesgo de
   romper algo existente).
2. **Actualizar CadCCesito** al patrón nuevo de red (`report_hit` +
   `setup()`), ya que su script existe y es el más parecido a TTS — sirve
   también como prueba de que el motor de combo extraído funciona para un
   segundo personaje real.
3. **Tralalero, Popeye, Capuccino, Adán, en cualquier orden entre ellos**:
   para cada uno, crear su script (heredando el patrón de TTS/CadCCesito),
   agregar Area2D(s) de hitbox bajo su `AttackPivot` con forma/posición de
   partida, conectar señales con `report_hit`, y configurar sus stats
   (`@export`) para que se sientan distintos entre sí (más rápido/menos daño,
   más lento/más daño, salta más alto, etc., según lo que definas).
   Esta parte SÍ se puede pedir "de una" (los 4 en la misma tanda), ya que es
   mecánica y repetitiva una vez que el motor compartido existe.
4. **Ajuste manual de hitboxes** en el editor de Godot, personaje por
   personaje (la parte que te toca a ti, ver sección anterior).
5. **Llenar `character_select_screen.gd`**: agregar nombre + textura de idle
   de cada personaje ya wireado en el array `CHARACTERS`, desbloqueando solo
   los que ya tengan combate funcional (no desbloquear un personaje que aún
   no puede pegarle a nadie).
6. **Arreglar `main.gd`**: reemplazar el `player_escene` único por un mapeo
   índice → escena (mismo orden que `CHARACTERS`), leyendo
   `player_data.character` por cada jugador al instanciarlo.
7. **Prueba final**: host + cliente, probar cada personaje desbloqueado,
   confirmar que el combate se siente bien para ambos lados de la red.

## Nota sobre qué modelo de Claude usar

Sonnet alcanza perfectamente para este trabajo: es mayormente repetitivo
(aplicar un patrón ya definido a 4 personajes) más un refactor acotado y bien
especificado (pasos 1-2 de arriba). Vale la pena cambiar a Opus solo si:
- Aparece otro bug sutil de red/multiplayer difícil de razonar (como el de
  `is_multiplayer_authority()` evaluando antes de tiempo que resolvimos en
  esta sesión), o
- Quieres una segunda opinión arquitectónica antes de comprometerte al
  refactor del paso 1 (por ejemplo, si dudas entre el diseño de "motor de
  combo genérico" propuesto aquí vs. alguna alternativa).

## Prompt listo para pegar en el chat nuevo

```
Lee completo el archivo PLAN_PERSONAJES.md en la raíz del proyecto antes de
hacer nada — es el plan acordado con el chat anterior, tiene el contexto
completo de qué personajes existen, qué le funciona a cada uno, y la
arquitectura que se decidió (Capa A compartida en player.gd / Capa B
específica por personaje).

Quiero que empieces por el paso 1 del plan: el refactor de player.gd
(exportar dano_base_normal/dano_min_especial/dano_max_bono_especial, y
extraer el motor de combo de tung_tung_sahur.gd a una función reutilizable
en player.gd). Es el paso de mayor riesgo porque toca el archivo compartido,
así que:

1. Antes de escribir código, léeme de vuelta tu plan concreto de cómo vas a
   extraer el motor de combo (firma de la función, qué queda en player.gd vs
   qué queda en tung_tung_sahur.gd) para que lo confirme.
2. Después de aplicarlo, dime explícitamente qué deberías verificar para
   confirmar que TTS sigue sintiéndose exactamente igual que antes (mismo
   timing de combo, mismo daño, sin desfase de red), ya que no puedo abrir
   el editor ahora mismo para probarlo en el momento.
3. No avances al paso 2 (CadCCesito) ni a los pasos siguientes hasta que yo
   confirme que el paso 1 quedó bien.

No toques la selección de personajes ni main.gd todavía (eso es el final del
plan, pasos 5-6).
```
