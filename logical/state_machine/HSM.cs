using System;
using System.Collections.Generic;
using Godot;

[GlobalClass]
public abstract partial class HSM : Node
{
	[Export] public AnimationTree AnimationMachine { get; set; }
	[Export] public string ParameterPrefix { get; set; } = "parameters/conditions/";
	[Export] public string NegationPrefix { get; set; } = "not_";

	private sealed class StateInfo
	{
		public Action Action;
		public StringName On;
		public StringName Off;
		public bool HasOn;
		public bool HasOff;
		public int Frame = -1; // frame em que ficou ativo pela última vez
	}

	private readonly Dictionary<Action, StateInfo> _states = new();
	private readonly List<StateInfo> _active = new();
	private readonly List<StateInfo> _previous = new();
	private int _frame;

	protected abstract void RootState();

	public override void _PhysicsProcess(double delta)
	{
		_frame++;
		_active.Clear();

		RootState();

		// Quem estava ativo no frame anterior e não está mais: desliga
		foreach (StateInfo s in _previous)
		{
			if (s.Frame != _frame)
				SetAnim(s, false);
		}

		_previous.Clear();
		_previous.AddRange(_active);
	}

	protected void Active(Action state)
	{
		StateInfo info = GetInfo(state);

		if (info.Frame == _frame) return; // já ativo neste frame

		bool wasActive = info.Frame == _frame - 1;
		info.Frame = _frame;
		_active.Add(info);

		if (!wasActive)
			SetAnim(info, true);

		state();
	}

	protected bool IsEntering(Action state)
		=> _states.TryGetValue(state, out StateInfo info) && info.Frame != _frame - 1;

	private StateInfo GetInfo(Action state)
	{
		if (_states.TryGetValue(state, out StateInfo info))
			return info;

		string name = state.Method.Name;
		info = new StateInfo
		{
			Action = state,
			On = new StringName($"{ParameterPrefix}{name}"),
			Off = new StringName($"{ParameterPrefix}{NegationPrefix}{name}"),
		};

		if (AnimationMachine != null)
		{
			info.HasOn = AnimationMachine.Get(info.On).VariantType != Variant.Type.Nil;
			info.HasOff = AnimationMachine.Get(info.Off).VariantType != Variant.Type.Nil;
		}

		_states[state] = info;
		return info;
	}

	private void SetAnim(StateInfo info, bool active)
	{
		if (AnimationMachine == null) return;
		if (info.HasOn) AnimationMachine.Set(info.On, active);
		if (info.HasOff) AnimationMachine.Set(info.Off, !active);
	}
}
