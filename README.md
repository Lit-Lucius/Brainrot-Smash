# Brainrot Smash

Juego de peleas 2D en equipo, hecho en Godot, con seis personajes, partidas en red y modo tutorial.

## Tecnologías

Godot 4.7, GDScript y multijugador con ENet.

## Cómo ejecutar

1. Instala [Godot 4.7](https://godotengine.org/).
2. Clona el repositorio: `git clone https://github.com/Lit-Lucius/Brainrot-Smash.git`
3. En Godot, importa `brainrot-smash/project.godot` y presiona **F5**.

Para jugar en red, una persona crea la partida y las demás se unen con su IP, en la misma red local (puerto UDP 8000 abierto; si se deja vacía, se usa `localhost`).

| Tecla | Acción |
|---|---|
| A / D | Moverse |
| W | Saltar |
| S | Agacharse |
| J | Ataque normal |
| K | Ataque especial |
| P | Pausa |

## Mi aporte

- Animaciones de los personajes.
- Incorporación de sonidos y gestor de audio.
- Asignación de las teclas J y K a los ataques, arreglos de fondo y de animaciones, y miniaturas de personajes.

Proyecto grupal.
