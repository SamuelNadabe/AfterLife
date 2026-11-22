using Godot;

[GlobalClass]
public partial class PlayerNetwork : Node
{
	[Export] public Walker Walker { get; set; }
	[Export] public WalkerHSM Hsm { get; set; }
	[Export] public Camera3D Camera { get; set; }

	public override void _EnterTree()
	{
		// Define o dono da cena inteira do jogador antes do _Ready rodar
		if (int.TryParse(GetParent().Name, out int peerId))
			GetParent().SetMultiplayerAuthority(peerId);
	}

	public override void _Ready()
	{
		bool isOwner = IsMultiplayerAuthority();

		if (Camera != null)
			Camera.Current = isOwner;

		// Só o dono calcula física e estados; nos outros PCs o RigidBody vira um boneco guiado pela rede
		if (Walker != null)
			Walker.Freeze = !isOwner;

		if (Hsm != null)
			Hsm.SetPhysicsProcess(isOwner);
	}
}
