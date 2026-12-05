extends Node
class_name CameraModes
## Camera mode data shared by drone and fighter controllers.
const DRONE_MODES := [
    {"name":"FOLLOW", "position":Vector3(0, 8, 42), "fov":72.0},
    {"name":"FPV", "position":Vector3(0, 1.0, -7.0), "fov":92.0},
    {"name":"FRONT", "position":Vector3(0, 3, -32), "fov":78.0},
    {"name":"REAR", "position":Vector3(0, 5, 35), "fov":78.0},
    {"name":"TOP", "position":Vector3(0, 48, 5), "fov":68.0}
]
