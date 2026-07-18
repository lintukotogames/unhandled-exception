class_name IOBus
extends Node

@onready var devices: Node = $Devices

var _devices : Array[IODevice] = []

# Log of I/O operations for verification purposes
var _operation_history : Array[Dictionary] = []


func _ready() -> void:
    for child in devices.get_children():
        if child is IODevice:
            _devices.append(child)


func read(port : int) -> int:
    for device in _devices:
        if port >= device.port_start and port < device.port_start + device.port_count:
            var value = device.read(port - device.port_start)
            _operation_history.append({"port": port, "value": value, "is_write": false})
            return value
    return 0


func write(port : int, value : int) -> void:
    for device in _devices:
        if port >= device.port_start and port < device.port_start + device.port_count:
            device.write(port - device.port_start, value)
            _operation_history.append({"port": port, "value": value, "is_write": true})
            return


func get_operation_history() -> Array[Dictionary]:
    return _operation_history


func clear_operation_history() -> void:
    _operation_history.clear()


func get_device_by_name(device_name : String) -> IODevice:
    for device in _devices:
        if device.device_name == device_name:
            return device
    return null
