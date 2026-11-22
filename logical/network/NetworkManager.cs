using System.Text;
using Godot;

public partial class NetworkManager : Node
{
	[Export] public PackedScene PlayerScene { get; set; }
	[Export] public Node PlayersContainer { get; set; }
	[Export] public int GamePort { get; set; } = 7777;
	[Export] public int DiscoveryPort { get; set; } = 7778;

	private const string MagicHeader = "WALKER_LAN_HOST";

	private readonly ENetMultiplayerPeer _peer = new();
	private readonly PacketPeerUdp _udp = new();

	private bool _isBroadcasting;
	private bool _isSearching;
	private double _broadcastTimer;

	public override void _Process(double delta)
	{
		if (_isBroadcasting)
		{
			_broadcastTimer -= delta;
			if (_broadcastTimer <= 0)
			{
				_broadcastTimer = 0.5;
				_udp.PutPacket(Encoding.UTF8.GetBytes(MagicHeader));
			}
		}
		else if (_isSearching)
		{
			while (_udp.GetAvailablePacketCount() > 0)
			{
				string msg = Encoding.UTF8.GetString(_udp.GetPacket());
				if (msg == MagicHeader)
				{
					string hostIp = _udp.GetPacketIP();
					StopDiscovery();
					GD.Print($"Host encontrado em {hostIp}, conectando...");
					Join(hostIp);
					return;
				}
			}
		}
	}

	public void Host()
	{
		StopDiscovery();

		Error err = _peer.CreateServer(GamePort);
		if (err != Error.Ok)
		{
			GD.PrintErr($"Erro ao hospedar: {err}");
			return;
		}

		Multiplayer.MultiplayerPeer = _peer;
		Multiplayer.PeerConnected += SpawnPlayer;
		Multiplayer.PeerDisconnected += DespawnPlayer;

		// Configura o envio de broadcast (não usa Bind, então não conflita com clientes no mesmo PC)
		_udp.SetBroadcastEnabled(true);
		_udp.SetDestAddress("255.255.255.255", DiscoveryPort);
		_isBroadcasting = true;

		SpawnPlayer(1);
	}

	public void SearchAndJoin()
	{
		StopDiscovery();

		Error err = _udp.Bind(DiscoveryPort);
		if (err != Error.Ok)
		{
			GD.PrintErr($"Erro ao escutar rede local: {err}");
			return;
		}

		_isSearching = true;
		GD.Print("Procurando host na rede local...");
	}

	public void Join(string ipv4)
	{
		StopDiscovery();

		Error err = _peer.CreateClient(ipv4, GamePort);
		if (err != Error.Ok)
		{
			GD.PrintErr($"Erro ao conectar: {err}");
			return;
		}

		Multiplayer.MultiplayerPeer = _peer;
	}

	private void StopDiscovery()
	{
		_isBroadcasting = false;
		_isSearching = false;
		_udp.Close();
	}

	private void SpawnPlayer(long peerId)
	{
		if (!Multiplayer.IsServer() || PlayerScene == null) return;

		Node3D player = PlayerScene.Instantiate<Node3D>();
		player.Name = peerId.ToString();

		Node container = PlayersContainer ?? GetTree().CurrentScene;
		container.AddChild(player, true);
	}

	private void DespawnPlayer(long peerId)
	{
		if (!Multiplayer.IsServer()) return;

		Node container = PlayersContainer ?? GetTree().CurrentScene;
		container.GetNodeOrNull(peerId.ToString())?.QueueFree();
	}

	public override void _ExitTree() => StopDiscovery();
}
