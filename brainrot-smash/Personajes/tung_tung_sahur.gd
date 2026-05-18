extends Player

func _ready() -> void:
	# Le decimos al cerebro del padre: "Oye, usa MIS nodos modificados"
	sprite = $Sprite2D2
	anim_player = $AnimationPlayer2
	
	Debug.log("TungTungSahur configurado con sus propias animaciones.")
