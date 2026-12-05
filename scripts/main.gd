extends Node3D

const DroneController = preload("res://scripts/aircraft/drone_controller.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
var player: CharacterBody3D
var hud: CanvasLayer

func _ready() -> void:
    _build_world()
    _build_targets()
    _build_player()
    hud = HudScript.new()
    add_child(hud)
    hud.bind_aircraft(player)
    hud.bomb_requested.connect(_on_drop_bomb)
    hud.pause_requested.connect(_on_pause)

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.68, 0.76, 0.88)
    env.ambient_light_energy = 0.8
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.15
    add_child(sun)
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    var ground_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(900, 900)
    ground_mesh.mesh = plane
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.25, 0.34, 0.22)
    ground_mat.roughness = 1.0
    ground_mesh.material_override = ground_mat
    ground.add_child(ground_mesh)
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(900, 1, 900)
    ground_collision.shape = ground_shape
    ground_collision.position.y = -0.5
    ground.add_child(ground_collision)
    add_child(ground)
    for i in range(8):
        var tree := MeshInstance3D.new()
        var trunk := CylinderMesh.new()
        trunk.top_radius = 0.45
        trunk.bottom_radius = 0.7
        trunk.height = 5.0
        tree.mesh = trunk
        tree.position = Vector3(-75 + i * 22, 2.5, -45 - (i % 3) * 18)
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.28, 0.19, 0.12)
        tree.material_override = bark
        add_child(tree)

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
    player.name = "PlayerDrone"
    player.set_script(DroneController)
    player.position = Vector3(0, 35, 15)
    add_child(player)

func _on_drop_bomb() -> void:
    if is_instance_valid(player):
        player.call("drop_bomb")

func _on_pause() -> void:
    get_tree().paused = not get_tree().paused
    hud.set_pause_state(get_tree().paused)
