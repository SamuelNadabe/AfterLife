using Godot;

[GlobalClass]
public partial class Walker : RigidBody3D
{
	[Export] public AnimationPlayer Animation { get; set; }

	[ExportGroup("Move")]
	[Export] public float MoveForce { get; set; } = 40f;
	[Export] public float JumpImpulse { get; set; } = 5.5f;
	[Export] public float LookSpeed { get; set; } = 10f;
	[Export] public float Damp { get; set; } = 10f;

	[ExportGroup("Auto Jump")]
	[Export] public bool AutoJump { get; set; } = true;
	[Export] public float BlockHeight { get; set; } = 1.0f;
	[Export] public float CheckDistance { get; set; } = 0.7f;

	public Vector3 MoveDirection { get; set; }
	public Vector3 LookDirection { get; set; }

	private const float MinFloorNormalY = 0.5f;
	private const float RayHeightOffset = 0.2f;

	private bool _isOnFloor;
	private bool _jumpPending;
	private PhysicsRayQueryParameters3D _rayQuery;

	private Vector3 FlatMoveDir => Flatten(MoveDirection);

	public override void _Ready()
	{
		LockRotation = true;
		ContactMonitor = true;
		MaxContactsReported = 4;
		CanSleep = false;
		PhysicsMaterialOverride = new PhysicsMaterial { Friction = 0f };

		_rayQuery = new PhysicsRayQueryParameters3D { Exclude = [GetRid()] };
	}

	public override void _IntegrateForces(PhysicsDirectBodyState3D state)
	{
		UpdateFloorState(state);
		ProcessJump(state);
		ProcessRotation(state);
	}

	// --- Sensores ---

	public bool IsOnFloor() => _isOnFloor;
	public bool WantMove() => FlatMoveDir != Vector3.Zero;
	public bool WantJump() => MoveDirection.Y > 0f;

	public bool CanAutoJump()
	{
		if (!AutoJump) return false;

		Vector3 dir = FlatMoveDir;
		return dir != Vector3.Zero
			&& HasObstacleAt(RayHeightOffset, dir)
			&& !HasObstacleAt(BlockHeight + RayHeightOffset, dir);
	}

	// --- Ações ---

	public void Move()
	{
		Vector3 dir = FlatMoveDir;
		if (dir != Vector3.Zero)
			ApplyCentralForce(dir * MoveForce);
	}

	public void Jump() => _jumpPending = true;

	public void ApplyDamp(float scale = 1f)
	{
		Vector3 horizontalVel = new(LinearVelocity.X, 0f, LinearVelocity.Z);
		ApplyCentralForce(horizontalVel * (-Damp * scale));
	}


	public void PlayAnimation(string animationName)
	{
		if (Animation == null) return;
		if (Animation.CurrentAnimation == animationName && Animation.IsPlaying()) return;

		Animation.Play(animationName);
	}

	// --- Física & Helpers ---

	private void UpdateFloorState(PhysicsDirectBodyState3D state)
	{
		_isOnFloor = false;
		if (state.LinearVelocity.Y >= JumpImpulse * 0.5f) return;

		for (int i = 0; i < state.GetContactCount(); i++)
		{
			if (state.GetContactLocalNormal(i).Y >= MinFloorNormalY)
			{
				_isOnFloor = true;
				break;
			}
		}
	}

	private void ProcessJump(PhysicsDirectBodyState3D state)
	{
		if (!_jumpPending) return;

		_jumpPending = false;
		_isOnFloor = false;

		float downwardVel = Mathf.Min(state.LinearVelocity.Y, 0f);
		state.ApplyCentralImpulse(Vector3.Up * Mass * (JumpImpulse - downwardVel));
	}

	private void ProcessRotation(PhysicsDirectBodyState3D state)
	{
		Vector3 look = Flatten(LookDirection);
		if (look == Vector3.Zero) return;

		float weight = 1f - Mathf.Exp(-LookSpeed * state.Step);
		Transform3D transform = state.Transform;
		transform.Basis = transform.Basis.Slerp(Basis.LookingAt(look, Vector3.Up), weight);
		state.Transform = transform;
	}

	private bool HasObstacleAt(float heightOffset, Vector3 dir)
	{
		Vector3 origin = GlobalPosition + Vector3.Up * heightOffset;
		_rayQuery.From = origin;
		_rayQuery.To = origin + dir * CheckDistance;
		return GetWorld3D().DirectSpaceState.IntersectRay(_rayQuery).Count > 0;
	}

	private static Vector3 Flatten(Vector3 v)
	{
		v.Y = 0f;
		return v.IsZeroApprox() ? Vector3.Zero : v.Normalized();
	}
}
