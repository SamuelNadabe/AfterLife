class_name Telemetry
extends Label

@export_range(0.1, 5.0, 0.05) var update_interval: float = 0.25

@export_group("Orçamento e Alertas de VRAM")
@export var max_vram_budget_mb: float = 350.0       # Teto máximo de VRAM aceitável para o jogo
@export var max_texture_vram_mb: float = 200.0     # Teto específico para texturas
@export var warning_color: Color = Color(1.0, 0.35, 0.35) # Cor do texto em alerta
@export var normal_color: Color = Color.WHITE

var _timer: float = 0.0
var _viewport_rid: RID


func _ready() -> void:
	_viewport_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport_rid, true)


func _process(delta: float) -> void:
	_timer += delta
	if _timer < update_interval:
		return
	_timer = 0.0

	# --- Tempo ---
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var cpu_render_ms: float = RenderingServer.viewport_get_measured_render_time_cpu(_viewport_rid)
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(_viewport_rid)

	# --- Memória Detalhada ---
	var ram_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vram_total_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var vram_tex_mb: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var vram_buf_mb: float = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0

	# --- Renderização ---
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objects: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))

	# --- ANÁLISE E DIAGNÓSTICO DE ANOMALIAS DE VRAM ---
	var alerts: Array[String] = []

	# 1. Teto global estourado
	if vram_total_mb > max_vram_budget_mb:
		alerts.append("VRAM Total acima do orçamento (%.1f > %.1f MB)" % [vram_total_mb, max_vram_budget_mb])
	
	# 2. Texturas sem compressão VRAM ou resoluções excessivas (ex: PNG/JPG carregados crus)
	if vram_tex_mb > max_texture_vram_mb:
		alerts.append("VRAM de Texturas alta (%.1f MB). Verifique VRAM Compression no import!" % vram_tex_mb)

	# 3. Anomalia: Poucos objetos renderizados, mas consumo de VRAM muito alto
	if objects > 0 and objects < 50 and vram_total_mb > 250.0:
		alerts.append("ANOMALIA: Apenas %d objetos visíveis consumindo %.1f MB de VRAM!" % [objects, vram_total_mb])

	# 4. Anomalia: Poucas primitivas/polígonos, mas VRAM de Buffers alta (Shadow Maps grandes / Render Targets)
	if primitives < 20000 and vram_buf_mb > 100.0:
		alerts.append("BUFFERS ALTOS (%.1f MB) para poucas primitivas. Reduza o Shadow Atlas/Resolution!" % vram_buf_mb)

	# --- MONTAGEM DA INTERFACE ---
	var has_alert: bool = alerts.size() > 0

	text = "--- DESEMPENHO ---\n"
	text += "FPS: %d\n" % int(fps)
	text += "Frame: %.2f ms\n" % frame_ms
	text += "Render CPU: %.2f ms\n" % cpu_render_ms
	text += "Render GPU: %.2f ms\n" % gpu_ms
	text += "--- MEMÓRIA ---\n"
	text += "RAM (engine): %.1f MB\n" % ram_mb
	text += "VRAM Total: %.1f MB\n" % vram_total_mb
	text += "  ├─ Texturas: %.1f MB\n" % vram_tex_mb
	text += "  └─ Buffers: %.1f MB\n" % vram_buf_mb
	text += "--- RENDER ---\n"
	text += "Draw Calls: %d\n" % draw_calls
	text += "Primitivas: %d\n" % primitives
	text += "Objetos: %d" % objects

	if has_alert:
		text += "\n\n⚠️ --- ALERTAS DE VRAM --- ⚠️\n"
		for alert in alerts:
			text += "• %s\n" % alert
		modulate = warning_color
	else:
		modulate = normal_color
