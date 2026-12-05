extends CharacterBody3D

signal state_changed(data: Dictionary)
signal camera_mode_changed(mode_name: String)
@export var move_speed := 48.0
@export var vertical_speed := 18.0
@export var acceleration := 5.0
var throttle := 0.55
var engine_on := true
var health := 100.0
var bombs := 8
var joystick := Vector2.ZERO
var yaw_input := 0.0
var vertical_input := 0.0
var camera: Camera3D
var camera_pivot: Node3D
var camera_mode := 0
var bomb_cooldown := 0.0
var altitude := 55.0
var speed_kmh := 0.0
const CAMERA_NAMES := ["FOLLOW", "FPV", "FRONT", "REAR", "TOP"]
const CAMERA_POSITIONS := [Vector3(0, 12, 48), Vector3(0, 1.2, -8), Vector3(0, 4, -38), Vector3(0, 7, 42), Vector3(0, 55, 6)]
const CAMERA_FOVS := [72.0, 92.0, 78.0, 78.0, 68.0]

func _ready() -> void:
    _load_real_drone()
    _build_camera()
    global_position = Vector3(0, 55, 45)

func _load_real_drone() -> void:
    var packed := load("res://assets/aircraft/military-surveillance-drone.glb") as PackedScene
    if packed:
        var model := packed.instantiate() as Node3D
        model.name = "AuthenticMilitarySurveillanceDrone"
        model.scale = Vector3.ONE * 18.0
        add_child(model)
    else:
        push_error("Required CC0 military surveillance drone GLB is missing.")

func _build_camera() -> void:
    camera_pivot = Node3D.new()
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = CAMERA_FOVS[camera_mode]
    camera_pivot.add_child(camera)
    _apply_camera_mode()

func _apply_camera_mode() -> void:
    if not is_instance_valid(camera):
        return
    camera.position = CAMERA_POSITIONS[camera_mode]
    camera.rotation = Vector3.ZERO
    if camera_mode == 4:
        camera.look_at(global_position, Vector3.FORWARD)
    elif camera_mode == 2:
        camera.look_at(global_position, Vector3.UP)
    else:
        camera.rotation = Vector3.ZERO
    camera.fov = CAMERA_FOVS[camera_mode]
    camera_mode_changed.emit(CAMERA_NAMES[camera_mode])

func cycle_camera_mode() -> void:
    camera_mode = (camera_mode + 1) % CAMERA_NAMES.size()
    _apply_camera_mode()

func set_touch_inputs(pitch: float, roll: float, yaw: float) -> void:
    joystick = Vector2(roll, pitch).limit_length(1.0)
    yaw_input = clampf(yaw, -1.0, 1.0)

func set_vertical_input(value: float) -> void:
    vertical_input = clampf(value, -1.0, 1.0)

func set_throttle(value: float) -> void:
    throttle = clampf(value, 0.0, 1.0)

func _physics_process(delta: float) -> void:
    bomb_cooldown = maxf(0.0, bomb_cooldown - delta)
    if engine_on:
        var forward := -global_transform.basis.z
        var right := global_transform.basis.x
        var desired := (forward * (0.35 + joystick.y * 0.65) + right * joystick.x) * move_speed * throttle
        desired.y = vertical_input * vertical_speed
        velocity = velocity.lerp(desired, clampf(acceleration * delta, 0.0, 1.0))
        rotate_y(yaw_input * delta * 0.65)
        rotation.z = lerpf(rotation.z, -joystick.x * 0.30, delta * 3.0)
        rotation.x = lerpf(rotation.x, joystick.y * 0.18, delta * 3.0)
        move_and_slide()
    else:
        velocity = velocity.move_toward(Vector3.ZERO, acceleration * delta)
        move_and_slide()
    speed_kmh = velocity.length() * 3.6
    altitude = global_position.y
    if is_instance_valid(camera_pivot):
        if camera_mode == 0:
            var target := global_position + Vector3(0, 0, 0)
            camera_pivot.global_position = camera_pivot.global_position.lerp(target, delta * 5.0)
            camera.look_at(global_position, Vector3.UP)
        elif camera_mode == 4:
            camera_pivot.global_position = global_position
            camera.look_at(global_position, Vector3.FORWARD)
        else:
            camera_pivot.global_transform = global_transform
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
    bomb.global_position = global_position - global_transform.basis.z * 5.0 - Vector3.UP * 1.8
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
