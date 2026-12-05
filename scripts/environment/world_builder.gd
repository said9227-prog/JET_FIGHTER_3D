extends Node3D
## Mobile world assembled from downloaded CC0 GLB environment assets.
const ASSETS := {
    "tower": "res://assets/environment/airport-control-tower.glb",
    "terminal": "res://assets/environment/airport-terminal.glb",
    "fighter": "res://assets/aircraft/modern-fighter-jet.glb"
}

func _ready() -> void:
    _build_sky()
    _build_terrain()
    _place_asset("tower", Vector3(-105, 0, -125), 24.0, Vector3.ZERO)
    _place_asset("terminal", Vector3(105, 0, -145), 34.0, Vector3(0, 0, 0))
    _build_runway()
    _build_distant_ridges()

func _build_sky() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    var sky := Sky.new()
    var sky_material := PanoramaSkyMaterial.new()
    var hdri := load("res://assets/sky/clear_sky_2k.hdr") as Texture2D
    if hdri:
        sky_material.panorama = hdri
    else:
        sky_material = PanoramaSkyMaterial.new()
        sky_material.panorama = null
    sky.sky_material = sky_material
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.66, 0.75, 0.88)
    env.ambient_light_energy = 0.8
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.68, 0.75, 0.82)
    env.fog_density = 0.0012
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 180.0
    add_child(sun)

func _build_terrain() -> void:
    # A single indexed heightfield mesh avoids hundreds of primitive terrain pieces.
    var vertices := PackedVector3Array()
    var indices := PackedInt32Array()
    var normals := PackedVector3Array()
    var uvs := PackedVector2Array()
    const CELLS := 64
    const EXTENT := 900.0
    for z in range(CELLS + 1):
        for x in range(CELLS + 1):
            var px := (float(x) / CELLS - 0.5) * EXTENT
            var pz := (float(z) / CELLS - 0.5) * EXTENT
            var hills := sin(px * 0.009) * 10.0 + cos(pz * 0.012) * 8.0
            var ridges := sin((px + pz) * 0.004) * 15.0
            var flat_zone := _smoothstep01(95.0, 175.0, absf(px)) * _smoothstep01(80.0, 150.0, absf(pz + 55.0))
            var py := (hills + ridges) * flat_zone
            vertices.append(Vector3(px, py - 2.0, pz))
            normals.append(Vector3.UP)
            uvs.append(Vector2(float(x) / CELLS * 12.0, float(z) / CELLS * 12.0))
    for z in range(CELLS):
        for x in range(CELLS):
            var a := z * (CELLS + 1) + x
            var b := a + 1
            var c := a + CELLS + 1
            var d := c + 1
            indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_INDEX] = indices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var ground := MeshInstance3D.new()
    ground.name = "TerrainHeightfield"
    ground.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.24, 0.32, 0.20)
    mat.roughness = 1.0
    mat.uv1_scale = Vector3(5, 5, 5)
    ground.material_override = mat
    add_child(ground)
    var body := StaticBody3D.new()
    body.name = "TerrainCollision"
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(900, 4, 900)
    collision.shape = shape
    collision.position.y = -4.0
    body.add_child(collision)
    add_child(body)

func _build_runway() -> void:
    var runway := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(44, 390)
    runway.mesh = plane
    runway.position = Vector3(0, 0.08, -65)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.12, 0.14, 0.16)
    material.roughness = 0.92
    runway.material_override = material
    add_child(runway)
    for side in [-1.0, 1.0]:
        for i in range(24):
            var stripe := MeshInstance3D.new()
            var stripe_mesh := BoxMesh.new()
            stripe_mesh.size = Vector3(0.65, 0.04, 6.0)
            stripe.mesh = stripe_mesh
            stripe.position = Vector3(side * 0.0, 0.12, -245 + i * 15.0)
            var stripe_mat := StandardMaterial3D.new()
            stripe_mat.albedo_color = Color(0.88, 0.88, 0.82)
            stripe.material_override = stripe_mat
            add_child(stripe)

func _build_distant_ridges() -> void:
    # Distant terrain silhouette is a low-cost mesh, not a placeholder aircraft/building.
    for i in range(9):
        var ridge := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 1.0
        sphere.height = 2.0
        sphere.radial_segments = 12
        sphere.rings = 6
        ridge.mesh = sphere
        ridge.scale = Vector3(85 + (i % 3) * 20, 24 + (i % 4) * 9, 42)
        ridge.position = Vector3(-420 + i * 105, 18, -380 - (i % 2) * 35)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.30, 0.36, 0.35)
        material.roughness = 1.0
        ridge.material_override = material
        add_child(ridge)

func _place_asset(key: String, location: Vector3, scale_factor: float, rot: Vector3) -> void:
    var path: String = ASSETS.get(key, "")
    if not ResourceLoader.exists(path):
        push_error("Missing downloaded environment asset: " + path)
        return
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("Unable to load GLB scene: " + path)
        return
    var instance := packed.instantiate() as Node3D
    instance.position = location
    instance.scale = Vector3.ONE * scale_factor
    instance.rotation = rot
    add_child(instance)

func _smoothstep01(edge0: float, edge1: float, value: float) -> float:
    var t := clampf((value - edge0) / maxf(edge1 - edge0, 0.001), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)
