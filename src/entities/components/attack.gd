class_name Attack
extends Resource
## Data a HitboxComponent delivers to a HurtboxComponent. Copied per hit by HitboxComponent.build_attack().

@export var damage: int = 1  # placeholder
@export var knockback: float = 0.0  # placeholder: strength only, direction computed by whoever applies it
@export var tags: Array[StringName] = []
var source: Node2D  # runtime only: the attacker; may be null or freed
