extends Node3D

const DroneController = preload("res://scripts/aircraft/drone_controller.gd")
const FighterController = preload("res://scripts/aircraft/flight_controller.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const WorldBuilder = preload("res://scripts/environment/world_builder.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var using_drone := true

func _ready() -> void:
    var world := WorldBuilder.new()
    world.name = "AssetBackedWorld"
    add_child(world)
    _build_targets()
    _spawn_vehicle(true, Vector3(0, 55, 45))
    hud = HudScript.new()
    add_child(hud)
    hud.bind_aircraft(player)
    hud.bomb_requested.connect(_on_payload_requested)
    hud.pause_requested.connect(_on_pause)
    hud.vehicle_switch_requested.connect(_switch_vehicle)

func _build_targets() -> void:
    for i in range(5):
        var target := StaticBody3D.new()
        target.name = "TrainingTarget_%d" % i
        target.add_to_group("ground_targets")
        target.position = Vector3(-32 + i * 16, 1.2, -55 - (i % 2) * 12)
        var mesh := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(5, 2.4, 5)
        mesh.mesh = box
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.52, 0.22, 0.14)
        mesh.material_override = mat
        target.add_child(mesh)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = box.size
        collision.shape = shape
        target.add_child(collision)
        add_child(target)

func _spawn_vehicle(drone: bool, at_position: Vector3) -> void:
    using_drone = drone
    player = CharacterBody3D.new()
    player.name = "PlayerMilitaryDrone" if drone else "PlayerFighterJet"
    player.set_script(DroneController if drone else FighterController)
    player.position = at_position
    add_child(player)

func _switch_vehicle() -> void:
    var old_position := player.global_position
    var old_rotation := player.global_rotation
    player.queue_free()
    var spawn := Vector3(0, 55, 45) if using_drone else Vector3(0, 2, 95)
    _spawn_vehicle(not using_drone, spawn)
    player.global_rotation = old_rotation if not using_drone else Vector3.ZERO
    hud.bind_aircraft(player)

func _on_payload_requested() -> void:
    if not is_instance_valid(player):
        return
    if player.has_method("drop_bomb"):
        player.call("drop_bomb")
    elif player.has_method("launch_missile"):
        player.call("launch_missile", null)

func _on_pause() -> void:
    get_tree().paused = not get_tree().paused
    hud.set_pause_state(get_tree().paused)
