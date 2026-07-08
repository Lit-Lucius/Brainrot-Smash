extends Player

@onready var area_golpe: Area2D = $AttackPivot/AreaGolpe
@onready var area_punho: Area2D = $AttackPivot/AreaPunho
@onready var area_punho_2: Area2D = $AttackPivot/AreaPunho2
@onready var area_kick: Area2D = $AttackPivot/AreaKick
@onready var area_kick_especial: Area2D = $AttackPivot/AreaKickEspecial


var prefijo: String = "Adán/"

# =============================================================================
# --- COMBO DE 3 GOLPES ---
# =============================================================================
const COMBO_ANIMS: Array[String] = ["Adán/Golpe1", "Adán/Golpe2", "Adán/Golpe3"]
const COMBO_DURATIONS: Array[float] = [0.18, 0.18, 0.32]
const COMBO_DAMAGE: Array[int] = [8, 9, 13]
const COMBO_BUFFER_WINDOW: float = 0.3

func _ready() -> void:
	anim_carga_especial = prefijo + "Special Attack (Charge)"
	anim_disparo_especial = prefijo + "Special Attack (Kick)"

	anim_idle = prefijo + "Idle"
	anim_run = prefijo + "Run"
	anim_jump = prefijo + "Jump"
	anim_fall = prefijo + "Fall"

	SPEED = 250
	JUMP_VELOCITY = -500.0
	dano_base_normal = 18
	dano_min_especial = 14
	dano_max_bono_especial = 50

	super._ready()


# setup() se llama DESPUÉS de _ready(), una vez que main.gd ya asignó la
# autoridad de red real. Igual que en TTS/CadCCesito: conectar esto en
# _ready() no funcionaría para el cliente que se une (is_multiplayer_authority()
# todavía estaría evaluando contra el dueño por defecto).
func setup(data: Statics.PlayerData) -> void:
	super.setup(data)

	if is_multiplayer_authority():
		if area_golpe:
			area_golpe.body_entered.connect(_on_area_golpe_body_entered)
		if area_punho:
			area_punho.body_entered.connect(_on_area_punho_body_entered)
		if area_punho_2:
			area_punho_2.body_entered.connect(_on_area_punho_2_body_entered)
		if area_kick:
			area_kick.body_entered.connect(_on_area_kick_body_entered)
		if area_kick_especial:
			area_kick_especial.body_entered.connect(_on_area_kick_especial_body_entered)


# Sobrescribe el ataque normal del padre (un solo golpe) por el combo de 3,
# reusando el motor compartido de player.gd.
func ejecutar_ataque_normal() -> void:
	run_combo(COMBO_ANIMS, COMBO_DAMAGE, COMBO_DURATIONS, COMBO_BUFFER_WINDOW)


func _on_area_golpe_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_punho_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_punho_2_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_kick_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_kick_especial_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
