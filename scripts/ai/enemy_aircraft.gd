extends Node3D

var health := 100.0
var speed := 42.0
var orbit_radius := 95.0
var angle := 0.0
var destroyed := false

func _ready() -> void:
    _build_visual()

func _process(delta: float) -> void:
    if destroyed:
        rotate_z(delta * 2.0)
        position.y -= delta * 12.0
        return
    angle += delta * 0.16
    var center := Vector3(0, 90, -410)
    var desired := center + Vector3(cos(angle) * orbit_radius, sin(angle * 0.6) * 20.0, sin(angle) * orbit_radius)
    global_position = global_position.lerp(desired, delta * 0.65)
    look_at(center, Vector3.UP)

func take_damage(amount: float) -> void:
    if destroyed:
        return
    health = maxf(0.0, health - amount)
    if health <= 0.0:
        destroyed = true

func _build_visual() -> void:
    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.85
    mesh.height = 8.0
    body.mesh = mesh
    body.rotation_degrees.x = 90
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.55, 0.22, 0.18)
    body.material_override = mat
    add_child(body)
    var wing := MeshInstance3D.new()
    var wm := BoxMesh.new()
    wm.size = Vector3(11, 0.2, 2.5)
    wing.mesh = wm
    add_child(wing)
