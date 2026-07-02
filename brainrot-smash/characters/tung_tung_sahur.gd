extends Player

# =============================================================================
# --- 1. REFERENCIAS DE HITBOXES (Editor de Godot) ---
# =============================================================================
# NOTA PARA EL EQUIPO: Registren aquí todas las Area2D de ataque que hayan 
# creado dentro del nodo "AttackPivot" en la escena de este personaje.
@onready var bate_area: Area2D = $AttackPivot/BateArea
@onready var estocada_area: Area2D = $AttackPivot/EstocadaArea

# =============================================================================
# --- 2. CONFIGURACIÓN INICIAL DEL PERSONAJE ---
# =============================================================================
## [EJECUCIÓN: Todos / Local] Se ejecuta al nacer el personaje.
## Aquí se definen los nombres exactos de las animaciones y el balanceo de daños.
func _ready() -> void:
	# -------------------------------------------------------------------------
	# PASO A: Vincular nombres de animaciones del AnimationPlayer
	# -------------------------------------------------------------------------
	anim_ataque_normal = "AtaqueBaseLateral"  # Animación del golpe básico
	anim_carga_especial = "Carga"             # Bucle visual mientras mantiene apretado el Especial
	anim_disparo_especial = "Estocada"         # Animación del golpe/disparo especial al soltar
	
	# -------------------------------------------------------------------------
	# PASO B: Balanceo de Daño (Game Design)
	# -------------------------------------------------------------------------
	dano_base_normal = 15          # Daño fijo del ataque básico
	dano_min_especial = 10         # Daño si se suelta el especial instantáneamente (0 segundos de carga)
	dano_max_bono_especial = 30    # Daño extra que se suma progresivamente si se carga al máximo (4 segundos)
								   # Fórmula interna del padre: Min + Bono Máximo = 40 de daño total.
	
	# -------------------------------------------------------------------------
	# PASO C: Inicialización Obligatoria
	# -------------------------------------------------------------------------
	super._ready() # ¡NUNCA BORRAR! Llama a la configuración de barras de vida y red del Padre.
	Debug.log(name + " enlazado de forma óptima a las mecánicas globales.")
	
	# -------------------------------------------------------------------------
	# PASO D: Conexión de Señales de Daño (Seguridad de Red)
	# -------------------------------------------------------------------------
	# El Servidor es el único que calcula colisiones para evitar que los clientes hagan trampas.
	if multiplayer.is_server():
		if bate_area:
			bate_area.body_entered.connect(_on_bate_body_entered)
		if estocada_area:
			estocada_area.body_entered.connect(_on_estocada_body_entered)


# =============================================================================
# --- 3. SEÑALES DE IMPACTO (Sólo se ejecutan en el Servidor) ---
# =============================================================================
# NOTA PARA EL EQUIPO: Copien y peguen estas funciones para cada Area2D que agreguen.
# El "damage_for_current_attack" lo calcula automáticamente el Padre por red (sabe si fue básico o cargado).

## Callback cuando el ataque básico (Bate) toca un cuerpo.
func _on_bate_body_entered(body: Node2D) -> void:
	if body == self: return # Evita golpearse a uno mismo
	if body.has_method("receive_damage"):
		# Le pasa al rival el daño correspondiente y nuestra posición global (para el empuje/recoil)
		body.receive_damage(damage_for_current_attack, global_position)


## Callback cuando el ataque especial (Estocada) toca un cuerpo.
func _on_estocada_body_entered(body: Node2D) -> void:
	if body == self: return # Evita golpearse a uno mismo
	if body.has_method("receive_damage"):
		Debug.log("¡Impacto especial validado! Daño aplicado: " + str(damage_for_current_attack))
		body.receive_damage(damage_for_current_attack, global_position)
