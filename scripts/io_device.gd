@abstract
class_name IODevice
extends Node

@export_range(0, 256) var port_start : int
@export_range(0, 256) var port_count : int
@export var device_name : String


@abstract func read(port : int) -> int
@abstract func write(port : int, value : int) -> void
