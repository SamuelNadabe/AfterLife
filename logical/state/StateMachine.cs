using Godot;
using System;
using System.Collections.Generic;
using System.Reflection;
using System.Text.Json;

[GlobalClass]
public partial class StateMachine : Node
{
	class Model
	{
		public Dictionary<string, string[]> Transition { get; set; } = new();
		public Dictionary<string, string> Methods { get; set; } = new();
	}

	static readonly Dictionary<Json, Model> Cache = new();
	static readonly Func<bool> Done = () => true;

	[Export] public Json MachineSource;
	[Export] public string InitialState = "";

	Func<bool>[] _run;
	int[] _next;
	string[] _names;
	int _cur;

	public string CurrentState => _names?[_cur] ?? "";

	void Warn(string msg)
	{
		msg = $"[{Name}] {msg}";
		GD.PushWarning(msg);
		GD.PrintRich($"[color=yellow]WARN: {msg}[/color]");
	}

	public override void _Ready()
	{
		SetProcess(false);

		if (MachineSource == null) { Warn("MachineSource não definido."); return; }

		// O JSON é parseado uma vez por arquivo, não uma vez por instância
		if (!Cache.TryGetValue(MachineSource, out var m))
		{
			try { m = JsonSerializer.Deserialize<Model>(Json.Stringify(MachineSource.Data)) ?? new(); }
			catch (JsonException e) { Warn($"JSON inválido: {e.Message}"); return; }
			Cache[MachineSource] = m;
		}

		// Estados = Methods ∪ chaves e destinos de Transition
		var ids = new Dictionary<string, int>();
		foreach (var k in m.Methods.Keys) ids.TryAdd(k, ids.Count);
		foreach (var (k, dsts) in m.Transition)
		{
			ids.TryAdd(k, ids.Count);
			foreach (var x in dsts) ids.TryAdd(x, ids.Count);
		}

		if (ids.Count == 0) { Warn("Nenhum estado definido."); return; }

		_names = new string[ids.Count];
		_run = new Func<bool>[ids.Count];
		_next = new int[ids.Count];

		foreach (var (name, i) in ids)
		{
			_names[i] = name;
			_run[i] = m.Methods.TryGetValue(name, out var path) ? Resolve(name, path) : Done;
		}

		foreach (var (name, i) in ids)
		{
			_next[i] = i; // sem destino válido: permanece no estado
			if (m.Transition.TryGetValue(name, out var dsts))
				foreach (var x in dsts)
					if (_run[ids[x]] != null) { _next[i] = ids[x]; break; }
		}

		if (!ids.TryGetValue(InitialState ?? "", out var start))
			Warn($"Estado inicial '{InitialState}' não existe.");
		else if (_run[start] == null)
			Warn($"Estado inicial '{InitialState}' sem método válido.");
		else
		{
			_cur = start;
			SetProcess(true);
		}
	}

	Func<bool> Resolve(string state, string path)
	{
		var s = path?.Split(':');
		if (s?.Length != 2)
		{
			Warn($"Estado '{state}': formato inválido '{path}' (esperado 'NodePath:Metodo').");
			return null;
		}

		var node = GetNodeOrNull(s[0]);
		if (node == null)
		{
			Warn($"Estado '{state}': nó '{s[0]}' não encontrado.");
			return null;
		}

		// C#: delegate direto, sem marshalling
		var mi = node.GetType().GetMethod(s[1],
			BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance,
			null, Type.EmptyTypes, null);
		if (mi?.ReturnType == typeof(bool))
			return mi.CreateDelegate<Func<bool>>(node);

		// GDScript: Callable criado uma vez
		if (node.HasMethod(s[1]))
		{
			var c = new Callable(node, s[1]);
			return () => c.Call().AsBool();
		}

		Warn($"Estado '{state}': método '{s[1]}' não encontrado em '{s[0]}'.");
		return null;
	}

	public override void _PhysicsProcess(double delta)
	{
		if (_run[_cur]()) _cur = _next[_cur];
	}
}
