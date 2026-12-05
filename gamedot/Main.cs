using Godot;

public partial class Main : Node3D
{
    private FlightVehicle? _vehicle;
    private Label? _status;
    private Camera3D? _camera;
    private string _selected = "DRONE";

    public override void _Ready()
    {
        BuildWorld();
        BuildInterface();
        SelectVehicle(FlightVehicle.VehicleKind.Drone);
    }

    public override void _Process(double delta)
    {
        if (_vehicle == null || _camera == null) return;
        Vector3 desired = _vehicle.GlobalPosition + new Vector3(0, 7, 15);
        _camera.GlobalPosition = _camera.GlobalPosition.Lerp(desired, (float)delta * 2.5f);
        _camera.LookAt(_vehicle.GlobalPosition + new Vector3(0, 1, -4), Vector3.Up);
        if (_status != null)
            _status.Text = $"{_selected} | SPEED {(_vehicle.Speed * 3.6f):0} KM/H | ALT {_vehicle.Altitude:0} M | POWER {_vehicle.Throttle * 100:0}%";
    }

    private void BuildWorld()
    {
        var environment = new WorldEnvironment();
        environment.Environment = new Godot.Environment
        {
            BackgroundMode = Godot.Environment.BGMode.Sky,
            Sky = new Sky { SkyMaterial = new ProceduralSkyMaterial() },
            AmbientLightSource = Godot.Environment.AmbientSource.Color,
            AmbientLightColor = new Color(0.72f, 0.78f, 0.85f),
            AmbientLightEnergy = 0.7f
        };
        AddChild(environment);
        AddChild(new DirectionalLight3D { RotationDegrees = new Vector3(-48, -32, 0), ShadowEnabled = true });
        AddChild(new MeshInstance3D
        {
            Name = "Terrain", Mesh = new PlaneMesh { Size = new Vector2(1200, 1200) },
            Position = new Vector3(0, -0.1f, 0),
            MaterialOverride = new StandardMaterial3D { AlbedoColor = new Color(0.19f, 0.34f, 0.22f), Roughness = 1f }
        });
        AddChild(new MeshInstance3D
        {
            Name = "Runway", Mesh = new BoxMesh { Size = new Vector3(24, 0.08f, 260) },
            Position = new Vector3(0, 0.02f, -55),
            MaterialOverride = new StandardMaterial3D { AlbedoColor = new Color(0.16f, 0.17f, 0.18f) }
        });
        for (int i = -5; i <= 5; i++)
            AddChild(new MeshInstance3D
            {
                Mesh = new BoxMesh { Size = new Vector3(0.35f, 0.1f, 5f) },
                Position = new Vector3(0, 0.09f, i * 22 - 55),
                MaterialOverride = new StandardMaterial3D { AlbedoColor = Colors.White }
            });
        _camera = new Camera3D { Current = true, Fov = 72f, Position = new Vector3(0, 9, 18) };
        AddChild(_camera);
    }

    private void BuildInterface()
    {
        var layer = new CanvasLayer();
        AddChild(layer);
        var panel = new PanelContainer();
        panel.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.TopWide);
        panel.OffsetBottom = 76;
        panel.AddThemeStyleboxOverride("panel", new StyleBoxFlat { BgColor = new Color(0.025f, 0.055f, 0.075f, 0.86f), ContentMarginLeft = 14, ContentMarginRight = 14, ContentMarginTop = 8, ContentMarginBottom = 8 });
        layer.AddChild(panel);
        var top = new VBoxContainer();
        panel.AddChild(top);
        _status = new Label { Text = "GAMEDOT FLIGHT SYSTEM", HorizontalAlignment = HorizontalAlignment.Center };
        _status.AddThemeFontSizeOverride("font_size", 18);
        top.AddChild(_status);
        var row = new HBoxContainer { Alignment = BoxContainer.AlignmentMode.Center };
        top.AddChild(row);
        AddButton(row, "DRONE", () => SelectVehicle(FlightVehicle.VehicleKind.Drone));
        AddButton(row, "JET FIGHTER", () => SelectVehicle(FlightVehicle.VehicleKind.Jet));
        AddButton(row, "POWER +", () => _vehicle?.ChangeThrottle(0.1f));
        AddButton(row, "POWER -", () => _vehicle?.ChangeThrottle(-0.1f));
        AddButton(row, "ENGINE", () => _vehicle?.ToggleEngine());
        AddButton(row, "FIRE", () => _vehicle?.RequestFire());

        var controls = new HBoxContainer { Alignment = BoxContainer.AlignmentMode.Center };
        controls.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.BottomWide);
        controls.OffsetTop = -76;
        layer.AddChild(controls);
        AddHoldButton(controls, "PITCH UP", "pitch", -1);
        AddHoldButton(controls, "PITCH DOWN", "pitch", 1);
        AddHoldButton(controls, "ROLL LEFT", "roll", 1);
        AddHoldButton(controls, "ROLL RIGHT", "roll", -1);
        AddHoldButton(controls, "YAW LEFT", "yaw", 1);
        AddHoldButton(controls, "YAW RIGHT", "yaw", -1);
    }

    private void AddButton(HBoxContainer parent, string title, System.Action action)
    {
        var button = new Button { Text = title, CustomMinimumSize = new Vector2(112, 44) };
        button.Pressed += action;
        parent.AddChild(button);
    }
    private void AddHoldButton(HBoxContainer parent, string title, string control, float value)
    {
        var button = new Button { Text = title, CustomMinimumSize = new Vector2(112, 48) };
        button.ButtonDown += () => _vehicle?.SetControl(control, value);
        button.ButtonUp += () => _vehicle?.SetControl(control, 0);
        parent.AddChild(button);
    }
    private void SelectVehicle(FlightVehicle.VehicleKind kind)
    {
        if (_vehicle != null) _vehicle.QueueFree();
        _vehicle = new FlightVehicle { Kind = kind, Name = kind == FlightVehicle.VehicleKind.Drone ? "FPV_Drone" : "Jet_Fighter" };
        _vehicle.Position = new Vector3(0, kind == FlightVehicle.VehicleKind.Drone ? 5 : 1.3f, 0);
        AddChild(_vehicle);
        _selected = kind == FlightVehicle.VehicleKind.Drone ? "FPV DRONE" : "JET FIGHTER";
    }
}
