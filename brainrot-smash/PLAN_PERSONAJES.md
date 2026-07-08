# Plan: arquitectura de personajes heredable + selección de personajes

> Este archivo es el punto de partida para un chat nuevo. Pégalo o pide que se lea
> completo antes de pedir cambios. Reemplaza la necesidad de reexplicar el
> historial de la conversación anterior.

## Contexto (estado real del proyecto a la fecha de este documento)

Los pasos 1-4 del plan original ya están **completos y en `main`** (mergeados
desde `Pruebas`, pusheados, tu compañero ya los tiene si hace `git pull`):

- **Los 6 personajes tienen combate funcional idéntico en arquitectura**: TTS
  (`characters/tung_tung_sahur.gd`), CadCCesito (`characters/cadccesito.gd`),
  Tralalero, Popeye, Capuccino y Adán. Todos heredan de `Player`
  (`scenes/player.gd`), usan `setup()` + `report_hit()` para detección de
  golpes (el propio dueño del personaje detecta su golpe, sin depender solo
  del servidor), y **los 6 tienen un combo de 3 golpes encadenables**
  (`ejecutar_ataque_normal()` sobrescrita llamando a `run_combo()`).
- **`scenes/player.gd`** tiene el motor de combo genérico (`run_combo()` /
  `_play_combo_step()`), los stats de daño exportados (`dano_base_normal`,
  `dano_min_especial`, `dano_max_bono_especial`, además de `SPEED` y
  `JUMP_VELOCITY` que ya eran `@export`), y `send_attack_rpc()` recibe el
  nombre de la animación directo por el RPC (se corrigió un bug real donde el
  rival no veía la animación del combo del atacante, aunque el daño sí le
  llegaba bien).
- **Cada personaje tiene stats diferenciados** (velocidad/salto/daño) y su
  propio hitbox (`AttackPivot/AreaGolpe` o equivalente) con method-tracks de
  `set_hitbox_monitoring` ya conectados en sus animaciones de golpe.
- **Pendiente, pero NO bloquea este paso**: el ajuste manual fino de
  posición/tamaño de hitbox y el timing exacto de cada golpe en el editor
  (paso 4 del plan original) — las posiciones/tiempos actuales son un punto
  de partida razonable, no verificado visualmente cuadro a cuadro. Se puede
  seguir afinando en paralelo sin que afecte el menú de selección.
- **`lobby/character_select_screen.gd`**: el array `CHARACTERS` **solo tiene a
  TTS desbloqueado** (índice 0); los otros 5 slots siguen siendo `"???"`
  bloqueados sin textura ni nombre. La lógica de selección (grilla, preview,
  navegación con teclado, `_on_confirm_pressed()` guardando
  `player.character = selected_index` en `Statics.PlayerData`) ya existe y
  funciona — solo falta llenar el array con los 5 personajes que faltan.
- **`scenes/main.gd`**: **sigue ignorando por completo** la selección de
  personaje. Usa un solo campo `@export var player_escene: PackedScene` fijo
  para instanciar a TODOS los jugadores, sin mirar
  `Statics.PlayerData.character` (int, default 0, ya existe en
  `scripts/statics.gd`). Aunque se llene el menú de selección, si no se
  arregla esto, elegir cualquier personaje seguirá spawneando siempre el
  mismo.

## Objetivo de esta etapa: pasos 5 y 6 del plan original

1. **Llenar `character_select_screen.gd`**: agregar los 5 personajes faltantes
   al array `CHARACTERS`, cada uno con `name`, `texture_path` (su sprite de
   Idle) y `locked: false`.
2. **Arreglar `main.gd`**: reemplazar el `player_escene` único por un arreglo
   de escenas indexado (mismo orden que `CHARACTERS`), leyendo
   `player_data.character` por cada jugador al instanciarlo, con un fallback
   seguro si el índice viene fuera de rango.

## Orden recomendado para el roster (y por qué)

```
0: Tung Tung Sahur   (characters/tts.tscn)               — ya estaba, el más probado
1: CadCCesito        (characters/CadCCesito.tscn)         — segundo más probado
2: Tralalero         (characters/Tralalero.tscn)
3: Popeye            (characters/Popeye.tscn)
4: Capuccino         (characters/Capuccino.tscn)
5: Adán              (characters/Adán.tscn)
```

Razón: TTS y CadCCesito ya se probaron a fondo en sesiones anteriores
(host+cliente, combo, daño). Los últimos 4 nunca se probaron a mano en el
editor — se recomienda desbloquearlos igual (arquitectónicamente están
completos, no van a tirar error), pero si querés ser conservador podrías
dejarlos bloqueados hasta probarlos uno a uno. Es tu decisión final, esto es
solo la recomendación.

`texture_path` para los 5 personajes nuevos: **usar el placeholder
`res://spritephoto/images.png`** para los 5 (CadCCesito, Tralalero, Popeye,
Capuccino, Adán) — es una imagen genérica que ya existe en el proyecto, a la
espera de que se reemplace más adelante por una foto de perfil real de cada
personaje. TTS puede seguir usando su spritesheet de Idle como está hoy
(`res://assets/TungTungSahur/TTS Idle.png`), no hace falta tocarlo.

Cuando más adelante se agreguen las fotos de perfil reales, solo hay que
reemplazar el `texture_path` de cada entrada en `CHARACTERS` — no hace falta
tocar nada más de la lógica de selección.

## Cómo debería quedar `main.gd`

Reemplazar:
```gdscript
@export var player_escene: PackedScene
```
por algo como:
```gdscript
@export var player_scenes: Array[PackedScene] = []
```
(un array de 6 elementos, en el Inspector de `main.tscn`, en el mismo orden
de arriba), y en `_ready()`, donde hoy dice:
```gdscript
var player_inst = player_escene.instantiate()
```
usar:
```gdscript
var character_index = clampi(player_data.character, 0, player_scenes.size() - 1)
var player_inst = player_scenes[character_index].instantiate()
```
El `clampi` es por seguridad: si algún `PlayerData` no pasó por la pantalla de
selección (por ejemplo los jugadores de prueba que crea `main.gd` cuando
`Game.players` está vacío), `character` queda en su default `0` y no debería
explotar igual.

## Prueba final pendiente (paso 7 del plan original, sigue aplicando)

Host + cliente, elegir cada personaje desbloqueado desde el menú, confirmar
que spawnea el correcto para cada jugador y que el combate se siente bien
para ambos lados de la red.

## Prompt listo para pegar en el chat nuevo

```
Lee completo el archivo PLAN_PERSONAJES.md en la raíz del proyecto antes de
hacer nada — tiene el estado real del proyecto (los 6 personajes ya tienen
combate funcional con combo de 3 golpes, eso ya está en la rama main) y el
plan concreto para esta etapa.

Quiero que hagas los pasos 5 y 6 del plan: llenar lobby/character_select_screen.gd
con los 5 personajes que faltan en el array CHARACTERS (Tung Tung Sahur ya
está desbloqueado en el índice 0), y arreglar scenes/main.gd para que
reemplace el @export var player_escene único por un arreglo de escenas
indexado, leyendo Statics.PlayerData.character para instanciar la escena
correcta por jugador.

Usa el orden de personajes que ya te dejé sugerido en el documento (podés
proponer otro orden si tenés una razón concreta, pero avisame antes de
aplicarlo en vez de cambiarlo en silencio). Para el texture_path de los 5
personajes nuevos (CadCCesito, Tralalero, Popeye, Capuccino, Adán) usá la
imagen placeholder res://spritephoto/images.png para los 5 — es un genérico
temporal, después vamos a reemplazar cada uno por su foto de perfil real
directamente en el array CHARACTERS, así que no le dediques tiempo a hacer
un recorte o versión distinta por personaje ahora. TTS sigue usando su
spritesheet de Idle como ya está, no lo toques.

Antes de escribir código:
1. Confirmame que entendiste dónde está hoy Statics.PlayerData.character y
   cómo character_select_screen.gd ya lo asigna en _on_confirm_pressed()
   (no hace falta tocar esa parte, ya funciona).
2. Decime tu plan concreto para main.gd: cómo vas a declarar el array de
   escenas exportado y cómo pensás asignarle las 6 escenas en el Inspector
   (o si podés dejarlas precargadas por código/ruta de recurso para que no
   tenga que hacerlo yo a mano en el editor).

Después de aplicar los cambios, decime explícitamente qué tengo que probar
yo en el editor (host + cliente, elegir distintos personajes, confirmar que
spawnea el correcto) ya que no vas a poder verificarlo vos mismo corriendo
el juego.

No toques el ajuste fino de hitboxes (posición/tamaño exacto, timing preciso
de cada golpe) — eso sigue pendiente como tarea separada mía en el editor y
no depende de este paso.
```
