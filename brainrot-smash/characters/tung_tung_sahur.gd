extends Player

# =============================================================================
# --- REFERENCIAS DE HITBOXES ---
# =============================================================================
@onready var bate_area: Area2D = $AttackPivot/BateArea
@onready var estocada_area: Area2D = $AttackPivot/EstocadaArea
@onready var punho_area: Area2D = $AttackPivot/PunhoArea
@onready var bate_area_2: Area2D = $AttackPivot/BateArea2

# =============================================================================
# --- COMBO DE 3 GOLPES (ataque normal / bate) ---
# =============================================================================
const COMBO_ANIMS: Array[String] = ["Golpe1", "Golpe2", "Golpe3"]
const COMBO_DURATIONS: Array[float] = [0.18, 0.18, 0.24]
const COMBO_DAMAGE: Array[int] = [5, 6, 12]
const COMBO_BUFFER_WINDOW: float = 0.3  # gracia extra SOLO si aún no hay click encadenado


func _ready() -> void:
	super._ready() # ¡NUNCA BORRAR! Configura barras de vida y red del Padre.


# setup() se llama DESPUÉS de _ready(), una vez que main.gd ya asignó la
# autoridad de red real (set_multiplayer_authority). Si conectáramos esto en
# _ready(), is_multiplayer_authority() todavía estaría evaluando contra el
# dueño por defecto de Godot (el peer 1 = host), y en la máquina de cualquier
# cliente que se une la conexión nunca se activaría.
func setup(data: Statics.PlayerData) -> void:
	super.setup(data)

	if is_multiplayer_authority():
		if bate_area:
			bate_area.body_entered.connect(_on_bate_body_entered)
		if estocada_area:
			estocada_area.body_entered.connect(_on_estocada_body_entered)
		if punho_area:
			punho_area.body_entered.connect(_on_punho_body_entered)
		if bate_area_2:
			bate_area_2.body_entered.connect(_on_bate_area_2_body_entered)


# Sobrescribe el ataque normal del padre (un solo golpe) por un combo de 3,
# reusando el motor de combo genérico del padre (ver player.gd: run_combo()).
func ejecutar_ataque_normal() -> void:
	run_combo(COMBO_ANIMS, COMBO_DAMAGE, COMBO_DURATIONS, COMBO_BUFFER_WINDOW)


# =============================================================================
# --- SEÑALES DE IMPACTO (Se ejecutan en la máquina del dueño del personaje) ---
# =============================================================================
func _on_bate_body_entered(body: Node2D) -> void:
	if body == self: return # Evita golpearse a uno mismo
	report_hit(body, damage_for_current_attack)

func _on_estocada_body_entered(body: Node2D) -> void:
	if body == self: return
	report_hit(body, damage_for_current_attack)
	
# --- NUEVAS FUNCIONES DE IMPACTO ---
func _on_punho_body_entered(body: Node2D) -> void:
	if body == self: return # Evita golpearse a uno mismo
	report_hit(body, damage_for_current_attack)

func _on_bate_area_2_body_entered(body: Node2D) -> void:
	if body == self: return # Evita golpearse a uno mismo
	report_hit(body, damage_for_current_attack)
