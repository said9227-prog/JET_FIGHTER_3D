extends Node3D

const FlightController = preload("res://scripts/aircraft/flight_controller.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const EnemyScript = preload("res://scripts/ai/enemy_aircraft.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var enemy: Node3D
var runway: StaticBody3D
var mission_complete := false

func _ready() -> void:
    _build_world()
    _build_player()
    _build_enemy()
    hud = HudScript.new()
    add_child(hud)
    hud.bind_aircraft(player)
    hud.fire_requested.connect(_on_fire)
    hud.missile_requested.connect(_on_missile)
    hud.pause_requested.connect(_on_pause)

func _physics_process(_delta: float) -> void:
    if is_instance_valid(player) and is_instance_valid(enemy):
        hud.set_target_data(player.global_position.distance_to(enemy.global_position), enemy.get("health"))
    if player and player.get("landed") and not mission_complete:
        hud.show_message("LANDING COMPLETE — MISSION SUCCESS")
        mission_complete = true

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.68, 0.76, 0.88)
    env.ambient_light_energy = 0.7
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.1
    sun.shadow_enabled = true
    add_child(sun)

    _make_ground()
    _make_runway()
    _make_airbase_buildings()
    _make_clouds()

func _make_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(2400, 2400)
    mesh.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.36, 0.43, 0.27)
    mat.roughness = 1.0
    mesh.material_override = mat
    ground.add_child(mesh)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2400, 2, 2400)
    shape.shape = box
    shape.position.y = -1
    ground.add_child(shape)
    add_child(ground)

func _make_runway() -> void:
    runway = StaticBody3D.new()
    runway.name = "Runway"
    runway.position = Vector3(0, 0.03, -70)
    var mesh := MeshInstance3D.new()
    var plane := BoxMesh.new()
    plane.size = Vector3(34, 0.15, 520)
    mesh.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.13, 0.14)
    mesh.material_override = mat
    runway.add_child(mesh)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(34, 0.3, 520)
    shape.shape = box
    runway.add_child(shape)
    add_child(runway)
    for i in range(18):
        var stripe := MeshInstance3D.new()
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(0.7, 0.04, 9)
        stripe.mesh = stripe_mesh
        var white := StandardMaterial3D.new()
        white.albedo_color = Color(0.92, 0.92, 0.82)
        stripe.material_override = white
        stripe.position = Vector3(0, 0.13, -315 + i * 28)
        add_child(stripe)

func _make_airbase_buildings() -> void:
    for data in [
        [Vector3(48, 5, -115), Vector3(34, 10, 28), Color(0.43,0.46,0.48)],
        [Vector3(-55, 8, -180), Vector3(42, 16, 38), Color(0.34,0.39,0.42)],
        [Vector3(65, 4, 35), Vector3(24, 8, 22), Color(0.52,0.49,0.39)]
    ]:
        var body := StaticBody3D.new()
        body.position = data[0]
        var mi := MeshInstance3D.new()
        var boxm := BoxMesh.new()
        boxm.size = data[1]
        mi.mesh = boxm
        var material := StandardMaterial3D.new()
        material.albedo_color = data[2]
        mi.material_override = material
        body.add_child(mi)
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = data[1]
        cs.shape = bs
        body.add_child(cs)
        add_child(body)

func _make_clouds() -> void:
    for i in range(18):
        var cloud := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = randf_range(7.0, 15.0)
        sphere.height = sphere.radius * 1.2
        cloud.mesh = sphere
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(0.91, 0.94, 0.97, 0.72)
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        cloud.material_override = m
        cloud.position = Vector3(randf_range(-450,450), randf_range(110,190), randf_range(-550,450))
        cloud.scale = Vector3(1.8, 0.35, 1.0)
        add_child(cloud)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "PlayerJet"
    player.set_script(FlightController)
    player.position = Vector3(0, 1.2, 155)
    add_child(player)

func _build_enemy() -> void:
    enemy = Node3D.new()
    enemy.name = "EnemyJet"
    enemy.set_script(EnemyScript)
    enemy.position = Vector3(0, 95, -420)
    add_child(enemy)

func _on_fire() -> void:
    if player and enemy:
        player.call("fire_gun", enemy)

func _on_missile() -> void:
    if player and enemy:
        player.call("launch_missile", enemy)

func _on_pause() -> void:
    get_tree().paused = not get_tree().paused
    hud.set_pause_state(get_tree().paused)
