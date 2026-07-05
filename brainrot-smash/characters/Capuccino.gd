extends Player

@onready var area_golpe: Area2D = $AttackPivot/AreaGolpe

var prefijo: String = "Capuccino/"

func _ready() -> void:
	anim_ataque_normal = prefijo + "Attack"
	anim_carga_especial = prefijo + "Special Attack (Charge)"
	anim_disparo_especial = prefijo + "Special Attack (Jump blade)"

	anim_idle = prefijo + "Idle"
	anim_run = prefijo + "Run"
	anim_jump = prefijo + "Jump"
	anim_fall = prefijo + "Fall"

	SPEED = 320
	JUMP_VELOCITY = -620.0
	dano_base_normal = 10
	dano_min_especial = 7
	dano_max_bono_especial = 30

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


func _on_area_golpe_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
