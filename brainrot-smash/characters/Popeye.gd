extends Player

@onready var area_golpe: Area2D = $AttackPivot/AreaGolpe
@onready var area_golpe_2: Area2D = $AttackPivot/AreaGolpe2
@onready var area_gancho: Area2D = $AttackPivot/AreaGancho
@onready var area_especial: Area2D = $AttackPivot/AreaEspecial

var prefijo: String = "Popeye/"

# =============================================================================
# --- COMBO DE 3 GOLPES ---
# =============================================================================
const COMBO_ANIMS: Array[String] = ["Popeye/Golpe1", "Popeye/Golpe2", "Popeye/Golpe3"]
const COMBO_DURATIONS: Array[float] = [0.18, 0.18, 0.24]
const COMBO_DAMAGE: Array[int] = [8, 9, 12]
const COMBO_BUFFER_WINDOW: float = 0.3

func _ready() -> void:
	anim_carga_especial = prefijo + "Special Attack (Charge)"
	anim_disparo_especial = prefijo + "Special Attack (Punch)"

	anim_idle = prefijo + "Idle"
	anim_run = prefijo + "Run"
	anim_jump = prefijo + "Jump"
	anim_fall = prefijo + "Fall"

	SPEED = 270
	dano_base_normal = 16
	dano_min_especial = 12
	dano_max_bono_especial = 45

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
		if area_golpe_2:
			area_golpe_2.body_entered.connect(_on_area_golpe_2_body_entered)
		if area_gancho:
			area_gancho.body_entered.connect(_on_area_gancho_body_entered)
		if area_especial:
			area_especial.body_entered.connect(_on_area_especial_body_entered)


# Sobrescribe el ataque normal del padre (un solo golpe) por el combo de 3,
# reusando el motor compartido de player.gd.
func ejecutar_ataque_normal() -> void:
	run_combo(COMBO_ANIMS, COMBO_DAMAGE, COMBO_DURATIONS, COMBO_BUFFER_WINDOW)


func _on_area_golpe_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_golpe_2_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)

func _on_area_gancho_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
func _on_area_especial_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
