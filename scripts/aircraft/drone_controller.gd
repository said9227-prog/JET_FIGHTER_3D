extends CharacterBody3D

signal state_changed(data: Dictionary)
@export var move_speed := 24.0
@export var vertical_speed := 13.0
@export var acceleration := 5.0
var throttle := 0.55
var engine_on := true
var health := 100.0
var bombs := 8
var joystick := Vector2.ZERO
var vertical_input := 0.0
var camera: Camera3D
var bomb_cooldown := 0.0
var altitude := 35.0
var speed_kmh := 0.0

func _ready() -> void:
    _load_real_drone()
    _build_camera()
    global_position = Vector3(0, 35, 10)

func _load_real_drone() -> void:
    var packed := load("res://assets/quad-rotor-recon-drone.glb") as PackedScene
    if packed:
        var model := packed.instantiate() as Node3D
        model.name = "RealGLBDrone"
        model.scale = Vector3.ONE * 1.35
        add_child(model)
    else:
        push_error("Required CC0 drone GLB is missing: assets/quad-rotor-recon-drone.glb")

func _build_camera() -> void:
    var pivot := Node3D.new()
    pivot.position = Vector3(0, 4.0, 9.0)
    add_child(pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 2.5, 8.5)
    camera.current = true
    camera.fov = 76.0
    pivot.add_child(camera)

func set_touch_inputs(pitch: float, roll: float, _yaw: float) -> void:
    joystick = Vector2(roll, pitch).limit_length(1.0)

func set_vertical_input(value: float) -> void:
    vertical_input = clampf(value, -1.0, 1.0)

func set_throttle(value: float) -> void:
    throttle = clampf(value, 0.0, 1.0)

func _physics_process(delta: float) -> void:
    bomb_cooldown = maxf(0.0, bomb_cooldown - delta)
    if engine_on:
        var forward := -global_transform.basis.z
        var right := global_transform.basis.x
        var desired := (forward * -joystick.y + right * joystick.x) * move_speed * throttle
        desired.y = vertical_input * vertical_speed
        velocity = velocity.lerp(desired, clampf(acceleration * delta, 0.0, 1.0))
        move_and_slide()
        rotation.z = lerpf(rotation.z, -joystick.x * 0.28, delta * 3.0)
        rotation.x = lerpf(rotation.x, joystick.y * 0.16, delta * 3.0)
    else:
        velocity = velocity.move_toward(Vector3.ZERO, acceleration * delta)
        move_and_slide()
    speed_kmh = velocity.length() * 3.6
    altitude = global_position.y
    if is_instance_valid(camera):
        var pivot := camera.get_parent() as Node3D
        pivot.global_position = pivot.global_position.lerp(global_position + Vector3(0, 4, 9), delta * 3.0)
        pivot.look_at(global_position, Vector3.UP)
    state_changed.emit({"speed": speed_kmh, "altitude": altitude, "throttle": throttle, "health": health, "bombs": bombs})

func drop_bomb() -> void:
    if not engine_on or bombs <= 0 or bomb_cooldown > 0.0:
        return
    bomb_cooldown = 0.65
    bombs -= 1
    var bomb := RigidBody3D.new()
    bomb.name = "TrainingBomb"
    bomb.mass = 2.0
    bomb.contact_monitor = true
    bomb.max_contacts_reported = 4
    var visual := MeshInstance3D.new()
    var shape_mesh := SphereMesh.new()
    shape_mesh.radius = 0.28
    shape_mesh.height = 0.56
    visual.mesh = shape_mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.18, 0.2, 0.16)
    visual.material_override = material
    bomb.add_child(visual)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.28
    collision.shape = sphere
    bomb.add_child(collision)
    get_tree().current_scene.add_child(bomb)
    bomb.global_position = global_position - global_transform.basis.z * 1.4 - Vector3.UP * 0.8
    bomb.linear_velocity = velocity + Vector3.DOWN * 1.5
    bomb.body_entered.connect(_on_bomb_impact.bind(bomb))
    get_tree().create_timer(8.0).timeout.connect(func():
        if is_instance_valid(bomb):
            bomb.queue_free()
    )

func _on_bomb_impact(_body: Node, bomb: RigidBody3D) -> void:
    if not is_instance_valid(bomb):
        return
    var impact := bomb.global_position
    _spawn_game_explosion(impact)
    for target in get_tree().get_nodes_in_group("ground_targets"):
        if target is Node3D and (target as Node3D).global_position.distance_to(impact) < 9.0:
            target.queue_free()
    bomb.queue_free()

func _spawn_game_explosion(pos: Vector3) -> void:
    var fx := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.6
    sphere.height = 1.2
    fx.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.38, 0.08, 0.75)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.22, 0.03)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    fx.material_override = mat
    get_tree().current_scene.add_child(fx)
    fx.global_position = pos
    var tween := create_tween()
    tween.tween_property(fx, "scale", Vector3.ONE * 8.0, 0.4)
    tween.parallel().tween_property(fx, "transparency", 1.0, 0.4)
    tween.tween_callback(fx.queue_free)
