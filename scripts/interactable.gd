extends Area3D
class_name Interactable

signal interacted(actor: Node3D)

@export var prompt := "اضغط E للتفاعل"
@export var one_shot := false
var used := false

func interact(actor: Node3D) -> void:
    if used and one_shot:
        return
    used = true
    interacted.emit(actor)
