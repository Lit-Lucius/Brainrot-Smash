extends Player

@onready var area_patada: Area2D = $AttackPivot/AreaPatada
@onready var area_patada_2: Area2D = $AttackPivot/AreaPatada2
@onready var area_aliento: Area2D = $AttackPivot/AreaAliento
@onready var area_wave: Area2D = $AttackPivot/AreaWave


var prefijo: String = "Tralalero/"

# =============================================================================
# --- COMBO DE 3 GOLPES ---
# =============================================================================
const COMBO_ANIMS: Array[String] = ["Tralalero/Golpe1", "Tralalero/Golpe2", "Tralalero/Golpe3"]
const COMBO_DURATIONS: Array[float] = [0.18, 0.18, 0.24]
const COMBO_DAMAGE: Array[int] = [6, 7, 9]
const COMBO_BUFFER_WINDOW: float = 0.3

func _ready() -> void:
	anim_carga_especial = prefijo + "Special Attack (Charge)"
	anim_disparo_especial = prefijo + "Special Attack (Jumping spin)"

	anim_idle = prefijo + "Idle"
	anim_run = prefijo + "Run"
	anim_jump = prefijo + "Jump"
	anim_fall = prefijo + "Fall"

	SPEED = 340
	dano_base_normal = 12
	dano_min_especial = 8
	dano_max_bono_especial = 35

	super._ready()


# setup() se llama DESPUÉS de _ready(), una vez que main.gd ya asignó la
# autoridad de red real. Igual que en TTS/CadCCesito: conectar esto en
# _ready() no funcionaría para el cliente que se une (is_multiplayer_authority()
# todavía estaría evaluando contra el dueño por defecto).
func setup(data: Statics.PlayerData) -> void:
	super.setup(data)

	if is_multiplayer_authority():
		if area_patada:
			area_patada.body_entered.connect(_on_area_patada_body_entered)
		if area_patada_2:
			area_patada_2.body_entered.connect(_on_area_patada_2_body_entered)
		if area_aliento:
			area_aliento.body_entered.connect(_on_area_aliento_body_entered)
		if area_wave:
			area_wave.body_entered.connect(_on_area_wave_body_entered)


# Sobrescribe el ataque normal del padre (un solo golpe) por el combo de 3,
# reusando el motor compartido de player.gd.
func ejecutar_ataque_normal() -> void:
	run_combo(COMBO_ANIMS, COMBO_DAMAGE, COMBO_DURATIONS, COMBO_BUFFER_WINDOW)

	
func _on_area_patada_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)

func _on_area_patada_2_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_aliento_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_wave_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
