extends Player

func _ready() -> void:
	# 1. Le decimos al código del padre que use tus nodos con el "2"
	sprite = $Sprite2D2
	anim_player = $AnimationPlayer2
	
	# 2. Desactivamos la colisión vacía que viene del padre para usar la tuya
	$CollisionShape2D.disabled = true
	
	Debug.log("TungTungSahur listo y enlazado correctamente.")
