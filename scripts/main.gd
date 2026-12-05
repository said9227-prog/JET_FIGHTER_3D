extends Node3D

const DroneController = preload("res://scripts/aircraft/drone_controller.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const WorldBuilder = preload("res://scripts/environment/world_builder.gd")

var player: CharacterBody3D
var hud: CanvasLayer

func _ready() -> void:
    var world := WorldBuilder.new()
    world.name = "AssetBackedWorld"
    add_child(world)
    _build_targets()
    _build_player()
    hud = HudScript.new()
    add_child(hud)
    hud.bind_aircraft(player)
    hud.bomb_requested.connect(_on_drop_bomb)
    hud.pause_requested.connect(_on_pause)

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

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "PlayerMilitaryDrone"
    player.set_script(DroneController)
    player.position = Vector3(0, 55, 45)
    add_child(player)

func _on_drop_bomb() -> void:
    if is_instance_valid(player):
        player.call("drop_bomb")

func _on_pause() -> void:
    get_tree().paused = not get_tree().paused
    hud.set_pause_state(get_tree().paused)
