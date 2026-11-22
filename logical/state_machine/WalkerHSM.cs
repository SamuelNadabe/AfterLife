using Godot;

[GlobalClass]
public partial class WalkerHSM : HSM
{
	[Export] public Walker walker { get; set; }
	[Export] public float AirDampScale { get; set; } = 0.9f;

	protected override void RootState() => Active(Idle);

	private void Idle()
	{
		if (walker.WantMove())
			Active(Walk);

		if (walker.IsOnFloor())
			Active(Grounded);
		else
			Active(Airborne);
	}

	private void Grounded()
	{
		if (walker.WantJump() || walker.CanAutoJump())
			Active(Jump);

		walker.ApplyDamp();
	}

	private void Walk()
	{
		walker.Move();
		walker.LookDirection = walker.MoveDirection;
	}

	private void Jump() => walker.Jump();

	private void Airborne() => Active(Fall);

	private void Fall() => walker.ApplyDamp(AirDampScale);
}
