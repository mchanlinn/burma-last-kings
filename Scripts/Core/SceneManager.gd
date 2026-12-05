extends Node
## Centralized screen navigation.

signal screen_changed(screen_name: String)
var current_screen := ""
var screen_host: Control

func register_host(host: Control) -> void:
    screen_host = host

func show_screen(screen_name: String, builder: Callable) -> void:
    if screen_host == null:
        push_error("SceneManager has no screen host.")
        return
    for child in screen_host.get_children():
        child.queue_free()
    current_screen = screen_name
    var screen := builder.call() as Control
    if screen == null:
        push_error("Invalid screen: " + screen_name)
        return
    screen_host.add_child(screen)
    screen_changed.emit(screen_name)
