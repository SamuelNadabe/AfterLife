class_name NetworkUI extends Node

@export var ui: Control

@export var host_btn: Button
@export var join_btn: Button

@export var network_manager: NetworkManager

func _ready() -> void:
	host_btn.button_down.connect(host)
	join_btn.button_down.connect(join)

func host() -> void:
	ui.visible = false
	network_manager.Host()
	
func join() -> void:
	ui.visible = false
	network_manager.SearchAndJoin()
