using Godot;

[GlobalClass]
public partial class Walker : RigidBody3D
{
	[Export] 
	public AnimationTree anim { get; set; }

	public Vector3 move_direction { get; set; } = Vector3.Zero;
	public Vector3 look_direction { get; set; } = Vector3.Zero;

	public bool floor_stop_on_slope { get; set; } = true;
	public bool floor_constant_speed { get; set; } = true;
	public float floor_snap_length { get; set; } = 0.3f;
	static double FLOOR_MIN_DOT { get; set; } = 0.5;

	// Variável interna para guardar o estado do chão
	private bool _is_on_floor = false;

	public override void _Ready()
	{
		floor_stop_on_slope  = true;
		floor_constant_speed = true;
		floor_snap_length    = 0.3f;

		AxisLockAngularX = true;
		AxisLockAngularY = true;
		AxisLockAngularZ = true;

		// GravityScale = 0f;

		// Precisamos habilitar os contatos para que o RigidBody3D reporte as colisões
		ContactMonitor      = true;
		MaxContactsReported = 12; // 5 é um bom número para detectar chão e paredes ao mesmo tempo
	}

	// Usamos _IntegrateForces para ter acesso direto e preciso aos dados da física (contatos)
	public override void _IntegrateForces(PhysicsDirectBodyState3D state)
	{
		_is_on_floor = false; // Resetamos o estado a cada frame de física

		for (int i = 0; i < state.GetContactCount(); i++)
		{
			// Pega a "normal" da superfície em que tocamos (ex: chão plano = vetor apontando para cima)
			Vector3 normal = state.GetContactLocalNormal(i);

			// Se o ângulo for menor ou igual ao limite que definimos (50 graus), consideramos como chão!
			if (normal.Y >= FLOOR_MIN_DOT) {
				_is_on_floor = true;
			}
		}
	}

	public override void _PhysicsProcess(double delta)
	{
		move_and_slide();
	}

	public bool move_and_slide()
	{
		return false; 
	}

	// Função que substitui a nativa do CharacterBody3D
	public bool is_on_floor()
	{
		return _is_on_floor;
	}

	public void look(float turn_speed, float delta)
	{
		if (look_direction.IsZeroApprox()) return;
		
		Vector3 dir = look_direction.Normalized();
		dir.Y = 0f;
		
		if (dir.IsZeroApprox()) return;
		
		Basis targetBasis = Basis.LookingAt(dir, Vector3.Up);
		Transform3D transform = Transform;
		transform.Basis = transform.Basis.Slerp(targetBasis, turn_speed * delta);
		Transform = transform;
	}

	public void move(float move_force, float delta)
	{
		if (move_direction.IsZeroApprox()) return;
		
		Vector3 dir = move_direction.Normalized();
		dir.Y = 0f;
		
		ApplyCentralForce(dir * move_force);
	}

	public void apply_damp(Vector3 damp)
	{
		ApplyCentralForce(-LinearVelocity * damp);
	}
}
