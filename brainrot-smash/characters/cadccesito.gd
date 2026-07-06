extends Player

# 1. Trae tus áreas de la escena arrastrándolas con CTRL presionado hacia aquí:
@onready var golpe_basico_area: Area2D = $AttackPivot/area_punho_panda
@onready var especial_cargado_area: Area2D = $AttackPivot/area_screamer_panda
@onready var golpe_cabeza_area: Area2D = $AttackPivot/area_cabeza_panda
@onready var golpe_cola_area: Area2D = $AttackPivot/area_cola_panda

# Creamos una variable con tu prefijo para usarla fácilmente
var prefijo: String = "CadCCesito/"

# =============================================================================
# --- COMBO DE 3 GOLPES (puño / cabezazo / cola) ---
# =============================================================================
const COMBO_ANIMS: Array[String] = ["CadCCesito/Puno", "CadCCesito/Cabezazo", "CadCCesito/Cola"]
const COMBO_DURATIONS: Array[float] = [0.22, 0.22, 0.29]
const COMBO_DAMAGE: Array[int] = [4, 5, 8]
const COMBO_BUFFER_WINDOW: float = 0.3

func _ready() -> void:
	# Concatenamos el prefijo a tus ataques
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


# setup() se llama DESPUÉS de _ready(), una vez que main.gd ya asignó la
# autoridad de red real (set_multiplayer_authority). Igual que en TTS: si
# conectáramos esto en _ready(), is_multiplayer_authority() todavía estaría
# evaluando contra el dueño por defecto (el host), y en la máquina de
# cualquier cliente que se une la conexión nunca se activaría.
func setup(data: Statics.PlayerData) -> void:
	super.setup(data)

	# El propio dueño del personaje detecta sus golpes en su pantalla (sin
	# esperar a la red) y los reporta mediante report_hit() del padre.
	if is_multiplayer_authority():
		if golpe_basico_area:
			golpe_basico_area.body_entered.connect(_on_golpe_basico_body_entered)
		if especial_cargado_area:
			especial_cargado_area.body_entered.connect(_on_especial_cargado_body_entered)
		if golpe_cabeza_area:
			golpe_cabeza_area.body_entered.connect(_on_golpe_cabeza_body_entered)
		if golpe_cola_area:
			golpe_cola_area.body_entered.connect(_on_golpe_cola_body_entered)


# Sobrescribe el ataque normal del padre (un solo golpe) por el combo de 3
# (puño/cabezazo/cola), reusando el motor compartido de player.gd.
func ejecutar_ataque_normal() -> void:
	run_combo(COMBO_ANIMS, COMBO_DAMAGE, COMBO_DURATIONS, COMBO_BUFFER_WINDOW)

# =============================================================================
# --- 5. DETECTORES DE IMPACTO ---
# =============================================================================

func _on_golpe_basico_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)

func _on_especial_cargado_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_golpe_cabeza_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_golpe_cola_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
