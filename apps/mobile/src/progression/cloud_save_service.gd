class_name CloudSaveService
extends Node

var api: VoltaApiClient

func _init(api_client: VoltaApiClient) -> void:
	api = api_client

func sync_up(state: Dictionary) -> void:
	api.post("/save", {"version": 1, "state": state})
	
func sync_down() -> void:
	api.get_data("/save")
