using Godot;

public partial class FlightVehicle : Node3D
{
    public enum VehicleKind { Drone, Jet }
    [Export] public VehicleKind Kind { get; set; } = VehicleKind.Drone;
    public float Throttle { get; private set; } = 0.25f;
    public float Speed { get; private set; }
    public float Altitude => GlobalPosition.Y;
    public bool EngineOn { get; private set; } = true;
    private Vector3 _velocity = new(0, 0, -4);
    private float _pitchInput, _rollInput, _yawInput;
    private bool _fireRequested;
    private Node3D? _visual;
    private float _rotorAngle;

    public override void _Ready() => BuildVisual();

    public void SetControl(string control, float value)
    {
        switch (control)
        {
            case "pitch": _pitchInput = value; break;
            case "roll": _rollInput = value; break;
            case "yaw": _yawInput = value; break;
        }
    }
    public void ChangeThrottle(float amount) => Throttle = Mathf.Clamp(Throttle + amount, 0f, 1f);
    public void ToggleEngine() => EngineOn = !EngineOn;
    public void RequestFire() => _fireRequested = true;

    public override void _PhysicsProcess(double delta)
    {
        float dt = (float)delta;
        ReadKeyboard();
        float targetSpeed = Kind == VehicleKind.Jet ? Mathf.Lerp(0f, 115f, Throttle) : Mathf.Lerp(0f, 38f, Throttle);
        Speed = Mathf.MoveToward(Speed, EngineOn ? targetSpeed : 0f, (Kind == VehicleKind.Jet ? 34f : 13f) * dt);

        float turnRate = Kind == VehicleKind.Jet ? 0.82f : 1.25f;
        RotateObjectLocal(Vector3.Right, _pitchInput * turnRate * dt);
        RotateObjectLocal(Vector3.Forward, _rollInput * turnRate * dt);
        RotateObjectLocal(Vector3.Up, _yawInput * turnRate * dt);

        Vector3 forward = -GlobalTransform.Basis.Z.Normalized();
        _velocity.X = Mathf.Lerp(_velocity.X, forward.X * Speed, 2.2f * dt);
        _velocity.Z = Mathf.Lerp(_velocity.Z, forward.Z * Speed, 2.2f * dt);
        if (Kind == VehicleKind.Drone)
            _velocity.Y = Mathf.MoveToward(_velocity.Y, EngineOn ? Mathf.Lerp(-1.5f, 12f, Throttle) : -9.8f, 7f * dt);
        else
        {
            float lift = Mathf.Clamp(Speed / 45f, 0f, 1.25f);
            _velocity.Y = Mathf.Clamp(_velocity.Y + (forward.Y * Speed * 0.55f + lift * 5f - 9.8f) * dt, -22f, 24f);
        }
        GlobalPosition += _velocity * dt;
        if (GlobalPosition.Y < 1.2f)
        {
            GlobalPosition = new Vector3(GlobalPosition.X, 1.2f, GlobalPosition.Z);
            _velocity.Y = Mathf.Max(0, _velocity.Y);
            if (Kind == VehicleKind.Jet && Speed < 18f) Speed = 0f;
        }

        if (Kind == VehicleKind.Drone && _visual != null)
        {
            _rotorAngle += dt * (8f + Throttle * 35f);
            foreach (Node child in _visual.GetChildren())
                if (child is Node3D rotor && rotor.Name.ToString().StartsWith("Rotor"))
                    rotor.Rotation = new Vector3(0, _rotorAngle, 0);
        }
        if (_fireRequested) { FireProjectile(); _fireRequested = false; }
        _pitchInput = Mathf.MoveToward(_pitchInput, 0, dt * 1.8f);
        _rollInput = Mathf.MoveToward(_rollInput, 0, dt * 1.8f);
        _yawInput = Mathf.MoveToward(_yawInput, 0, dt * 1.8f);
    }

    private void ReadKeyboard()
    {
        if (Input.IsKeyPressed(Key.W)) _pitchInput = -0.7f;
        if (Input.IsKeyPressed(Key.S)) _pitchInput = 0.7f;
        if (Input.IsKeyPressed(Key.A)) _rollInput = 0.7f;
        if (Input.IsKeyPressed(Key.D)) _rollInput = -0.7f;
        if (Input.IsKeyPressed(Key.Q)) _yawInput = 0.7f;
        if (Input.IsKeyPressed(Key.E)) _yawInput = -0.7f;
        if (Input.IsKeyPressed(Key.Shift)) ChangeThrottle(0.004f);
        if (Input.IsKeyPressed(Key.Ctrl)) ChangeThrottle(-0.004f);
        if (Input.IsKeyPressed(Key.Space)) _fireRequested = true;
    }

    private void BuildVisual()
    {
        _visual = new Node3D { Name = "AircraftVisual" };
        AddChild(_visual);
        AddPart("Fuselage", new BoxMesh { Size = Kind == VehicleKind.Jet ? new Vector3(1.15f, 0.75f, 6.5f) : new Vector3(1.35f, 0.45f, 2.1f) }, Vector3.Zero, new Color(0.22f, 0.28f, 0.32f));
        if (Kind == VehicleKind.Jet)
        {
            AddPart("Wings", new BoxMesh { Size = new Vector3(9.5f, 0.16f, 1.65f) }, new Vector3(0, 0, 0.2f), new Color(0.34f, 0.39f, 0.43f));
            AddPart("Tail", new BoxMesh { Size = new Vector3(3.2f, 0.14f, 0.9f) }, new Vector3(0, 0.55f, 2.45f), new Color(0.25f, 0.3f, 0.34f));
            AddPart("Nose", new SphereMesh { Radius = 0.52f, Height = 1.05f }, new Vector3(0, 0, -3.1f), new Color(0.12f, 0.16f, 0.19f));
        }
        else
        {
            AddPart("ArmX", new BoxMesh { Size = new Vector3(4.5f, 0.12f, 0.18f) }, Vector3.Zero, new Color(0.12f, 0.15f, 0.17f));
            AddPart("ArmZ", new BoxMesh { Size = new Vector3(0.18f, 0.12f, 4.5f) }, Vector3.Zero, new Color(0.12f, 0.15f, 0.17f));
            Vector3[] positions = { new(-1.85f, 0.18f, -1.85f), new(1.85f, 0.18f, -1.85f), new(-1.85f, 0.18f, 1.85f), new(1.85f, 0.18f, 1.85f) };
            for (int i = 0; i < positions.Length; i++)
            {
                var rotor = new Node3D { Name = $"Rotor{i + 1}", Position = positions[i] };
                _visual.AddChild(rotor);
                rotor.AddChild(new MeshInstance3D { Mesh = new CylinderMesh { TopRadius = 0.95f, BottomRadius = 0.95f, Height = 0.07f }, MaterialOverride = Material(new Color(0.08f, 0.1f, 0.12f)) });
            }
        }
    }

    private void AddPart(string name, Mesh mesh, Vector3 position, Color color)
    {
        _visual!.AddChild(new MeshInstance3D { Name = name, Mesh = mesh, Position = position, MaterialOverride = Material(color) });
    }
    private static StandardMaterial3D Material(Color color) => new() { AlbedoColor = color, Metallic = 0.28f, Roughness = 0.48f };

    private void FireProjectile()
    {
        var projectile = new MeshInstance3D { Name = "TrainingProjectile", Mesh = new SphereMesh { Radius = 0.12f, Height = 0.24f }, MaterialOverride = Material(new Color(1f, 0.55f, 0.08f)), GlobalPosition = GlobalPosition + -GlobalTransform.Basis.Z * 4f };
        GetTree().CurrentScene!.AddChild(projectile);
        var mover = new ProjectileMover { Direction = -GlobalTransform.Basis.Z.Normalized() };
        projectile.AddChild(mover);
    }
}

public partial class ProjectileMover : Node
{
    public Vector3 Direction { get; set; } = Vector3.Forward;
    private float _life = 3f;
    public override void _Process(double delta)
    {
        float dt = (float)delta;
        if (GetParent() is Node3D body) body.GlobalPosition += Direction * 90f * dt;
        _life -= dt;
        if (_life <= 0) GetParent().QueueFree();
    }
}
