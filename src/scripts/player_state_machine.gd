extends Node

class_name PlayerStateMachine

signal state_changed(new_state, prev_state)

var current_state = null

func set_state(new_state) -> void:
    var prev_state = current_state
    if prev_state == new_state:
        return
    current_state = new_state
    state_changed.emit(new_state, prev_state)

func get_state() -> Variant:
    return current_state
