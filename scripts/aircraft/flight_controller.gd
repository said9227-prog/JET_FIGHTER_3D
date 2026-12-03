extends CharacterBody3D

signal aircraft_state_changed(state: Dictionary)

@export var max_thrust := 125.0
@export var mass_kg := 9200.0
@export var lift_coefficient := 0.00042
@export var drag_coefficient := 0.000018
@export var max_speed := 420.0
@export var rotation_speed := 1.05
@export var ground_friction := 2.4

var throttle := 0.0
var engine_on := false
var gear_down := true
var flaps := false
var air_brake := false
var landed := true
var health := 100.0
var fuel := 100.0
var gun_ammo := 600
var missiles := 4
var pitch_input := 0.0
var roll_input := 0.0
var yaw_input := 0.0
var fire_cooldown := 0.0
var missile_cooldown := 0.0
var speed_kmh := 0.0
var altitude := 0.0
var vertical_speed := 0.0
var camera_pivot: Node3D
var chase_camera: Camera3D
var cockpit_camera: Camera3D
var cockpit_mode := false
var _gun_target: Node3D
var _missile_target: Node3D

func _ready() -> void:
    _build_aircraft_visual()
    _build_cameras()
    floor_snap_length = 0.5
    motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_W: pitch_input = -1.0
            KEY_S: pitch_input = 1.0
            KEY_A: roll_input = 1.0
            KEY_D: roll_input = -1.0
            KEY_Q: yaw_input = 1.0
            KEY_E: yaw_input = -1.0
            KEY_SPACE: fire_gun(null)
            KEY_M: launch_missile(null)
            KEY_C: toggle_camera()
            KEY_G: gear_down = not gear_down
            KEY_F: flaps = not flaps
            KEY_B: air_brake = not air_brake
            KEY_SHIFT: throttle = minf(throttle + 0.08, 1.0)
            KEY_CTRL: throttle = maxf(throttle - 0.08, 0.0)
            KEY_I: engine_on = not engine_on
    elif event is InputEventKey and not event.pressed:
        match event.keycode:
            KEY_W, KEY_S: pitch_input = 0.0
            KEY_A, KEY_D: roll_input = 0.0
            KEY_Q, KEY_E: yaw_input = 0.0

func set_touch_inputs(pitch: float, roll: float, yaw: float) -> void:
    pitch_input = clampf(pitch, -1.0, 1.0)
    roll_input = clampf(roll, -1.0, 1.0)
    yaw_input = clampf(yaw, -1.0, 1.0)

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    missile_cooldown = maxf(0.0, missile_cooldown - delta)
    if engine_on:
        fuel = maxf(0.0, fuel - delta * (0.018 + throttle * 0.045))
        if fuel <= 0.0:
            engine_on = false

    var forward := -global_transform.basis.z
    var speed := velocity.length()
    speed_kmh = speed * 3.6
    altitude = global_position.y
    vertical_speed = velocity.y

    if engine_on:
        velocity += forward * (max_thrust * throttle / maxf(mass_kg / 1000.0, 1.0)) * delta
    else:
        throttle = maxf(0.0, throttle - delta * 0.08)

    var dynamic_lift := maxf(0.0, speed * speed * lift_coefficient)
    if speed > 22.0:
        var lift_factor := 1.0 + (0.35 if flaps else 0.0)
        velocity.y += dynamic_lift * lift_factor * delta - 9.8 * delta
    else:
        velocity.y -= 9.8 * delta

    var drag := drag_coefficient * speed * speed
    if air_brake:
        drag *= 4.0
    velocity -= velocity.normalized() * drag * delta if speed > 0.1 else Vector3.ZERO

    var control_authority := clampf(speed / 75.0, 0.12, 1.0)
    var pitch_rate := pitch_input * rotation_speed * control_authority
    var roll_rate := roll_input * rotation_speed * 1.35 * control_authority
    var yaw_rate := yaw_input * rotation_speed * 0.55 * control_authority
    rotate_object_local(Vector3.RIGHT, pitch_rate * delta)
    rotate_object_local(Vector3.FORWARD, roll_rate * delta)
    rotate_y(yaw_rate * delta)

    if landed:
        velocity.y = minf(velocity.y, 0.0)
        velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
        velocity.z = move_toward(velocity.z, 0.0, ground_friction * delta)
        if speed_kmh > 65.0 and pitch_input < -0.15 and gear_down:
            landed = false
    else:
        if global_position.y <= 1.2 and gear_down and speed_kmh < 310.0 and absf(roll_input) < 0.35:
            global_position.y = 1.2
            velocity.y = 0.0
            landed = true
            air_brake = true
        elif global_position.y < 0.2:
            health = 0.0
            _crash()

    velocity = velocity.limit_length(max_speed)
    move_and_slide()

    if landed and not engine_on:
        velocity = Vector3.ZERO

    _update_camera(delta)
    aircraft_state_changed.emit({
        "speed": speed_kmh,
        "altitude": altitude,
        "vertical_speed": vertical_speed,
        "throttle": throttle,
        "fuel": fuel,
        "health": health,
        "landed": landed
    })

func fire_gun(target: Node3D = null) -> void:
    if fire_cooldown > 0.0 or gun_ammo <= 0 or not engine_on:
        return
    fire_cooldown = 0.095
    gun_ammo -= 1
    var bullet := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.16
    mesh.height = 0.32
    bullet.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.72, 0.18)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.45, 0.08)
    bullet.material_override = mat
    get_tree().current_scene.add_child(bullet)
    bullet.global_position = global_position + (-global_transform.basis.z * 5.0) + Vector3.UP * 0.3
    var direction := -global_transform.basis.z
    if target and is_instance_valid(target):
        direction = (target.global_position - bullet.global_position).normalized()
    var tween := create_tween()
    tween.tween_property(bullet, "global_position", bullet.global_position + direction * 260.0, 0.65)
    tween.tween_callback(func():
        if target and is_instance_valid(target) and bullet.global_position.distance_to(target.global_position) < 18.0:
            target.call("take_damage", 12.0)
        bullet.queue_free()
    )

func launch_missile(target: Node3D = null) -> void:
    if missile_cooldown > 0.0 or missiles <= 0 or not engine_on:
        return
    missile_cooldown = 1.1
    missiles -= 1
    var missile := Area3D.new()
    missile.name = "PlayerMissile"
    var visual := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.22
    mesh.height = 2.2
    visual.mesh = mesh
    visual.rotation_degrees.x = 90
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.82, 0.84, 0.86)
    visual.material_override = mat
    missile.add_child(visual)
    get_tree().current_scene.add_child(missile)
    missile.global_transform = global_transform
    var start := missile.global_position
    var end := start + (-global_transform.basis.z * 500.0)
    if target and is_instance_valid(target):
        end = target.global_position
    var tw := create_tween()
    tw.tween_method(func(t: float):
        if not is_instance_valid(missile):
            return
        var desired := end
        if target and is_instance_valid(target):
            desired = target.global_position
        missile.global_position = start.lerp(desired, t)
        missile.look_at(desired, Vector3.UP)
    , 0.0, 1.0, 2.5)
    tw.tween_callback(func():
        if target and is_instance_valid(target):
            target.call("take_damage", 65.0)
        _spawn_explosion(missile.global_position)
        missile.queue_free()
    )

func _spawn_explosion(pos: Vector3) -> void:
    var explosion := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    explosion.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.35, 0.06, 0.85)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.2, 0.02)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    explosion.material_override = mat
    get_tree().current_scene.add_child(explosion)
    explosion.global_position = pos
    var tw := create_tween()
    tw.tween_property(explosion, "scale", Vector3.ONE * 12.0, 0.45)
    tw.parallel().tween_property(explosion, "transparency", 1.0, 0.45)
    tw.tween_callback(explosion.queue_free)

func toggle_camera() -> void:
    cockpit_mode = not cockpit_mode
    chase_camera.current = not cockpit_mode
    cockpit_camera.current = cockpit_mode

func _crash() -> void:
    engine_on = false
    throttle = 0.0
    set_physics_process(false)

func _build_aircraft_visual() -> void:
    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 1.05
    mesh.height = 10.0
    body.mesh = mesh
    body.rotation_degrees.x = 90
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.28, 0.32, 0.36)
    body.material_override = body_mat
    add_child(body)

    _add_wing(Vector3(0, 0, -0.2), Vector3(13.0, 0.24, 3.2))
    _add_wing(Vector3(0, 0.1, 3.2), Vector3(5.0, 0.22, 2.0))
    _add_wing(Vector3(0, 1.0, 3.6), Vector3(0.3, 2.0, 0.4))
    for side in [-1.0, 1.0]:
        var engine := MeshInstance3D.new()
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.48
        cylinder.bottom_radius = 0.48
        cylinder.height = 1.7
        engine.mesh = cylinder
        engine.position = Vector3(side * 0.58, -0.25, 4.7)
        engine.rotation_degrees.x = 90
        var em := StandardMaterial3D.new()
        em.albedo_color = Color(0.08, 0.09, 0.1)
        engine.material_override = em
        add_child(engine)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 1.2
    shape.height = 10.0
    collision.shape = shape
    collision.rotation_degrees.x = 90
    add_child(collision)

func _add_wing(pos: Vector3, size: Vector3) -> void:
    var wing := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    wing.mesh = mesh
    wing.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.25, 0.29, 0.33)
    wing.material_override = mat
    add_child(wing)

func _build_cameras() -> void:
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 4.0, 15.0)
    add_child(camera_pivot)
    chase_camera = Camera3D.new()
    chase_camera.position = Vector3(0, 2.0, 18.0)
    chase_camera.current = true
    chase_camera.fov = 75
    camera_pivot.add_child(chase_camera)
    cockpit_camera = Camera3D.new()
    cockpit_camera.position = Vector3(0, 0.85, -1.0)
    cockpit_camera.rotation_degrees.y = 180
    cockpit_camera.fov = 88
    add_child(cockpit_camera)

func _update_camera(delta: float) -> void:
    if camera_pivot:
        camera_pivot.global_position = camera_pivot.global_position.lerp(global_position + global_transform.basis * Vector3(0, 3.0, 14.0), delta * 4.0)
        camera_pivot.global_basis = camera_pivot.global_basis.slerp(global_basis, delta * 3.0)
