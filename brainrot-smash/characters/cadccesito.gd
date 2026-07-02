extends Player

# 1. Trae tus áreas de la escena arrastrándolas con CTRL presionado hacia aquí:
@onready var golpe_basico_area: Area2D = $AttackPivot/area_punho_panda
@onready var especial_cargado_area: Area2D = $AttackPivot/area_screamer_panda

# Creamos una variable con tu prefijo para usarla fácilmente
var prefijo: String = "CadCCesito/"

func _ready() -> void:
	# Concatenamos el prefijo a tus ataques
	anim_ataque_normal = prefijo + "Attack"  
	anim_carga_especial = prefijo + "Special Attack (Charge)"             
	anim_disparo_especial = prefijo + "Special Attack (Power)"  
	
	# Cambiamos TAMBIÉN las de movimiento que usa el padre:
	anim_idle = prefijo + "Idle"
	anim_run = prefijo + "Walk"  # El panda usa 'Walk' en vez de 'Run'
	anim_jump = prefijo + "Jump"
	anim_fall = prefijo + "Fall"
	
	dano_base_normal = 10         
	dano_min_especial = 7         
	dano_max_bono_especial = 40   
	
	super._ready() 
	
	if multiplayer.is_server():
		if golpe_basico_area:
			golpe_basico_area.body_entered.connect(_on_golpe_basico_body_entered)
		if especial_cargado_area:
			especial_cargado_area.body_entered.connect(_on_especial_cargado_body_entered)

# =============================================================================
# --- 5. DETECTORES DE IMPACTO ---
# =============================================================================

func _on_golpe_basico_body_entered(body: Node2D) -> void:
	if body == self: return
	if body.has_method("receive_damage"):
		# El padre maneja el daño correcto automáticamente gracias a 'damage_for_current_attack'
		body.receive_damage(damage_for_current_attack, global_position)


func _on_especial_cargado_body_entered(body: Node2D) -> void:
	if body == self: return
	if body.has_method("receive_damage"):
		body.receive_damage(damage_for_current_attack, global_position)
