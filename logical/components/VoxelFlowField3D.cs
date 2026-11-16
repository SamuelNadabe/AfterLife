using Godot;
using System.Collections.Generic;

[GlobalClass]
public partial class VoxelFlowField3D : Node3D
{
	[ExportGroup("Configurações do Terreno")]
	[Export] public NodePath TerrainPath;
	
	[ExportGroup("Configurações do Flow Field")]
	[Export] public Vector3I GridSize = new Vector3I(30, 20, 30);
	[Export] public int CharacterHeight = 2;
	[Export] public int MaxDropHeight = 3;

	[ExportGroup("Visualização (Debug)")]
	[Export] public MultiMeshInstance3D DebugArrowsMultiMesh;
	[Export] public bool ShowDebugArrows = true;

	// OPT: Struct em vez de Class (Zero alocação no Heap, salva memória e CPU do Garbage Collector)
	public struct FlowNode
	{
		public float IntegrationCost;
		public Vector3I BestNeighborPos;
		public bool HasBestNeighbor; // Substitui o Vector3I? para evitar Boxing
	}

	// OPT: Pré-alocação de memória (evita que as coleções travem para se redimensionar)
	private Dictionary<Vector3I, FlowNode> _walkableNodes = new(4096); 
	private Queue<Vector3I> _queue = new(4096); 
	
	private GodotObject _voxelTool;
	private readonly StringName _getVoxelMethod = new StringName("get_voxel"); // OPT: Cache de string

	// OPT: Arrays estáticos não são recriados a cada execução da função
	private static readonly Vector2I[] _cardinalDirs = { Vector2I.Up, Vector2I.Down, Vector2I.Left, Vector2I.Right };
	private static readonly Vector2I[] _allDirs = { 
		Vector2I.Up, Vector2I.Down, Vector2I.Left, Vector2I.Right,
		new Vector2I(1, 1), new Vector2I(1, -1), new Vector2I(-1, 1), new Vector2I(-1, -1)
	};

	public override void _Ready()
	{
		if (TerrainPath != null && !TerrainPath.IsEmpty)
		{
			var terrain = GetNode(TerrainPath);
			_voxelTool = terrain.Call("get_voxel_tool").AsGodotObject();
		}
	}

	// 1. EXTRAÇÃO DO TERRENO
	public void ExtractWalkableSurfaces(Vector3I originPosition)
	{
		if (_voxelTool == null) return;
		_walkableNodes.Clear();

		Vector3I start = originPosition - (GridSize / 2);
		Vector3I end = originPosition + (GridSize / 2);

		for (int x = start.X; x < end.X; x++)
		{
			for (int z = start.Z; z < end.Z; z++)
			{
				for (int y = start.Y; y < end.Y; y++)
				{
					Vector3I currentPos = new Vector3I(x, y, z);
					long voxelValue = _voxelTool.Call(_getVoxelMethod, currentPos).AsInt64();

					if (voxelValue != 0) 
					{
						bool hasClearance = true;
						for (int h = 1; h <= CharacterHeight; h++)
						{
							long aboveVoxel = _voxelTool.Call(_getVoxelMethod, new Vector3I(x, y + h, z)).AsInt64();
							if (aboveVoxel != 0)
							{
								hasClearance = false;
								break;
							}
						}

						if (hasClearance)
						{
							Vector3I walkablePos = new Vector3I(x, y + 1, z);
							// Criação de struct e inserção direta, com o custo já resetado
							_walkableNodes[walkablePos] = new FlowNode { 
								IntegrationCost = float.MaxValue,
								HasBestNeighbor = false
							};
						}
					}
				}
			}
		}
	}

	// 2. CÁLCULO DE CUSTOS (Dijkstra)
	public void GenerateIntegrationField(Vector3I targetPos)
	{
		// Removido o loop que resetava custos. Agora os nós já nascem com float.MaxValue.

		Vector3I validTargetPos = targetPos;
		bool targetFound = false;

		for (int yOffset = 2; yOffset >= -MaxDropHeight - 3; yOffset--)
		{
			Vector3I checkPos = new Vector3I(targetPos.X, targetPos.Y + yOffset, targetPos.Z);
			if (_walkableNodes.ContainsKey(checkPos))
			{
				validTargetPos = checkPos;
				targetFound = true;
				break;
			}
		}

		if (!targetFound) return;

		// Atualiza struct: deve ser copiado, modificado e reinserido
		var targetNode = _walkableNodes[validTargetPos];
		targetNode.IntegrationCost = 0;
		_walkableNodes[validTargetPos] = targetNode;

		_queue.Clear(); // OPT: Limpa a fila existente em vez de instanciar uma nova
		_queue.Enqueue(validTargetPos);

		while (_queue.Count > 0)
		{
			Vector3I current = _queue.Dequeue();
			float currentCost = _walkableNodes[current].IntegrationCost;

			foreach (var dir2D in _cardinalDirs)
			{
				for (int yOffset = -MaxDropHeight; yOffset <= 1; yOffset++)
				{
					Vector3I neighborPos = new Vector3I(current.X + dir2D.X, current.Y + yOffset, current.Z + dir2D.Y);

					if (_walkableNodes.TryGetValue(neighborPos, out FlowNode neighborNode))
					{
						float moveCost = 1.0f + Mathf.Abs(yOffset) * 0.5f;
						float newCost = currentCost + moveCost;

						if (newCost < neighborNode.IntegrationCost)
						{
							neighborNode.IntegrationCost = newCost;
							_walkableNodes[neighborPos] = neighborNode; // Devolve o struct modificado
							_queue.Enqueue(neighborPos);
						}
					}
				}
			}
		}
	}

	// 3. CAMPO VETORIAL
	public void GenerateFlowField()
	{
		// Itera sobre as chaves (Keys) pois vamos atualizar os valores dentro do loop
		foreach (var currentPos in _walkableNodes.Keys)
		{
			FlowNode currentNode = _walkableNodes[currentPos];

			if (currentNode.IntegrationCost == float.MaxValue)
			{
				currentNode.HasBestNeighbor = false;
				_walkableNodes[currentPos] = currentNode;
				continue;
			}

			float minCost = currentNode.IntegrationCost;
			Vector3I bestNeighbor = Vector3I.Zero;
			bool foundNeighbor = false;

			foreach (var dir2D in _allDirs)
			{
				for (int yOffset = -MaxDropHeight; yOffset <= 1; yOffset++)
				{
					Vector3I neighborPos = new Vector3I(currentPos.X + dir2D.X, currentPos.Y + yOffset, currentPos.Z + dir2D.Y);

					if (_walkableNodes.TryGetValue(neighborPos, out FlowNode neighborNode))
					{
						if (neighborNode.IntegrationCost < minCost)
						{
							minCost = neighborNode.IntegrationCost;
							bestNeighbor = neighborPos;
							foundNeighbor = true;
						}
					}
				}
			}
			
			currentNode.BestNeighborPos = bestNeighbor;
			currentNode.HasBestNeighbor = foundNeighbor;
			_walkableNodes[currentPos] = currentNode;
		}
	}

	// 4. RETORNO DA DIREÇÃO PARA OS AGENTES
	public Vector3 GetFlowDirection(Vector3 worldPosition)
	{
		Vector3I gridPos = new Vector3I(
			Mathf.FloorToInt(worldPosition.X),
			Mathf.FloorToInt(worldPosition.Y),
			Mathf.FloorToInt(worldPosition.Z)
		);

		for (int yOffset = 2; yOffset >= -MaxDropHeight - 2; yOffset--)
		{
			Vector3I checkPos = new Vector3I(gridPos.X, gridPos.Y + yOffset, gridPos.Z);

			if (_walkableNodes.TryGetValue(checkPos, out FlowNode node))
			{
				if (node.HasBestNeighbor)
				{
					Vector3I nextBlock = node.BestNeighborPos;
					Vector3 targetWorldPos = new Vector3(nextBlock.X + 0.5f, nextBlock.Y, nextBlock.Z + 0.5f);
					Vector3 steerDirection = targetWorldPos - worldPosition;
					
					if (steerDirection.LengthSquared() < 0.04f)
						return Vector3.Zero;

					return steerDirection.Normalized();
				}
				return Vector3.Zero;
			}
		}

		return Vector3.Zero;
	}

	// 5. DEBUG VISUAL
	public void UpdateDebugVisuals()
	{
		if (DebugArrowsMultiMesh == null || DebugArrowsMultiMesh.Multimesh == null) return;
		
		var multiMesh = DebugArrowsMultiMesh.Multimesh;

		if (!ShowDebugArrows)
		{
			if (multiMesh.InstanceCount > 0)
				multiMesh.InstanceCount = 0;
			return;
		}

		multiMesh.TransformFormat = MultiMesh.TransformFormatEnum.Transform3D;
		multiMesh.InstanceCount = _walkableNodes.Count;

		int index = 0;
		foreach (var kvp in _walkableNodes)
		{
			Vector3I gridPos = kvp.Key;
			FlowNode node = kvp.Value;
			Vector3 direction = Vector3.Zero;

			if (node.HasBestNeighbor)
			{
				Vector3I nb = node.BestNeighborPos;
				direction = new Vector3(nb.X - gridPos.X, nb.Y - gridPos.Y, nb.Z - gridPos.Z).Normalized();
			}

			Vector3 worldPos = new Vector3(gridPos.X + 0.5f, gridPos.Y + 0.1f, gridPos.Z + 0.5f);
			Transform3D transform = Transform3D.Identity;
			transform.Origin = worldPos;

			if (direction.LengthSquared() > 0.01f)
			{
				transform = transform.LookingAt(worldPos + direction, Vector3.Up);
			}
			else
			{
				transform.Basis = transform.Basis.Scaled(Vector3.Zero);
			}

			multiMesh.SetInstanceTransform(index, transform);
			index++;
		}
	}
}
