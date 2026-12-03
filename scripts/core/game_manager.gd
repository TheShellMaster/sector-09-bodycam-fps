extends Node
## Global Warfare State, Persistent Settings, Score/Killstreak, Audio & Display Config.

signal noise_emitted(position: Vector3, radius: float, source_tag: String)
signal event_logged(text: String, level: String)
signal settings_changed()
signal mission_updated()
signal player_damaged(health: float, max_health: float, from_pos: Vector3)
signal player_died()
signal interact_prompt_changed(prompt: String)
signal mag_status_displayed(status_text: String)
signal enemy_hit(is_headshot: bool, is_kill: bool)
signal score_popup(points: int, reason: String)
signal ammo_updated(in_mag: int, mag_cap: int, reserve_rds: int, weapon_name: String, fire_mode: String, grenades: int)

enum WeatherPreset {
	DAWN_CLEAR,     # Jour ensoleillé Warzone (par défaut !)
	OVERCAST_DUSK,  # Crépuscule de guerre
	RAIN_STORM,     # Assaut sous l'orage
	FOGGY_NIGHT,    # Raid nocturne
}

# Settings (persisted to user://settings.cfg)
var graphics_preset: int = 0 # Auto-detected on boot (0=Perf, 1=Balanced, 2=High)
var barrel_strength: float = 0.0
var mouse_sensitivity: float = 0.0020
var invert_y: bool = false
var auto_aim_enabled: bool = true       # GTA San Andreas style auto target-lock!
var keyboard_only_mode: bool = true     # Full keyboard play (turn with Q/D or Left/Right, fire with F/Ctrl, no mouse needed!)
var base_fov: float = 80.0
var show_crosshair: bool = true
var show_help_hints: bool = true
var nvg_enabled: bool = false
var master_volume: float = 0.85
var ambience_volume: float = 0.45
var fullscreen: bool = false
var vsync_enabled: bool = true
var weather_preset: WeatherPreset = WeatherPreset.DAWN_CLEAR
var time_of_day: float = 10.5
var day_cycle_speed: float = 0.005
var power_grid_online: bool = true
var show_title_on_boot: bool = false
var intel_position: Vector3 = Vector3.ZERO
var locked_target: Node3D = null
var soft_target: Node3D = null

# Runtime Warfare Match State
var player: Node3D = null
var player_indoors: bool = false
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_stamina: float = 100.0
var player_bpm: float = 78.0
var player_flashlight_on: bool = false
var player_laser_on: bool = false
var is_paused: bool = false

var score: int = 0
var kills: int = 0
var killstreak: int = 0
var hostiles_total: int = 0
var hostiles_alive: int = 0
var intel_secured: bool = false
var mission_completed: bool = false

var current_level_index: int = 0
const LEVEL_NAMES: Array[String] = [
	"OP. 01 // DUSTFALL — AVENUE EN RUINE",
	"OP. 02 // BLACKHAWK — ZONE DE CRASH",
	"OP. 03 // CITADELLE — ASSAUT DU QG",
]

var weather_controller: Node = null
var hud: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_audio_and_display_settings()


func load_level(index: int) -> void:
	current_level_index = clampi(index, 0, LEVEL_NAMES.size() - 1)
	reset_mission_state()
	get_tree().reload_current_scene()


func next_level() -> void:
	load_level((current_level_index + 1) % LEVEL_NAMES.size())


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "ambience_volume", ambience_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "auto_aim_enabled", auto_aim_enabled)
	cfg.set_value("controls", "keyboard_only_mode", keyboard_only_mode)
	cfg.set_value("controls", "base_fov", base_fov)
	cfg.set_value("controls", "show_crosshair", show_crosshair)
	cfg.set_value("graphics", "preset", graphics_preset)
	cfg.set_value("graphics", "barrel_strength", barrel_strength)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync_enabled", vsync_enabled)
	cfg.save("user://settings.cfg")


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		var gpu_name := RenderingServer.get_video_adapter_name().to_lower()
		graphics_preset = 0 if (gpu_name.contains("intel") or gpu_name.contains("hd graphics") or gpu_name.contains("llvmpipe")) else 1
		barrel_strength = 0.0
		return
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	ambience_volume = float(cfg.get_value("audio", "ambience_volume", ambience_volume))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	auto_aim_enabled = bool(cfg.get_value("controls", "auto_aim_enabled", auto_aim_enabled))
	keyboard_only_mode = bool(cfg.get_value("controls", "keyboard_only_mode", keyboard_only_mode))
	base_fov = float(cfg.get_value("controls", "base_fov", base_fov))
	show_crosshair = bool(cfg.get_value("controls", "show_crosshair", show_crosshair))
	graphics_preset = int(cfg.get_value("graphics", "preset", graphics_preset))
	barrel_strength = float(cfg.get_value("graphics", "barrel_strength", barrel_strength))
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	vsync_enabled = bool(cfg.get_value("display", "vsync_enabled", vsync_enabled))


func apply_audio_and_display_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.01)
	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx >= 0:
		AudioServer.set_bus_volume_db(amb_idx, linear_to_db(maxf(ambience_volume, 0.0001)) - 8.0)
		AudioServer.set_bus_mute(amb_idx, ambience_volume <= 0.01)

	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)


func emit_noise(pos: Vector3, radius: float, source_tag: String = "player") -> void:
	noise_emitted.emit(pos, radius, source_tag)


func log_event(msg: String, level: String = "INFO") -> void:
	event_logged.emit(msg, level)


func register_hostile() -> void:
	hostiles_total += 1
	hostiles_alive += 1
	mission_updated.emit()


func on_hostile_eliminated(by_player: bool = true, is_headshot: bool = false, is_explosion: bool = false) -> void:
	hostiles_alive = maxi(0, hostiles_alive - 1)
	if by_player:
		kills += 1
		killstreak += 1
		var pts := 100
		var reason := "ÉLIMINATION"
		if is_explosion:
			pts = 200
			reason = "ÉLIMINATION EXPLOSIVE"
		elif is_headshot:
			pts = 150
			reason = "TIR EN TÊTE"
		score += pts
		score_popup.emit(pts, reason)
		if killstreak == 3:
			score_popup.emit(250, "SÉRIE ×3 — RECON ACTIF")
			log_event("SÉRIE ×3 CONFIRMÉE !", "OK")
		elif killstreak == 5:
			score_popup.emit(500, "SÉRIE ×5 — DOMINATION")
	log_event("HOSTILE NEUTRALISÉ (%d RESTANTS)" % hostiles_alive, "WARN")
	_check_mission_complete()
	mission_updated.emit()


func on_intel_secured() -> void:
	if intel_secured:
		return
	intel_secured = true
	score += 500
	score_popup.emit(500, "OBJECTIF CAPTURÉ")
	log_event("OBJECTIF ALPHA SÉCURISÉ !", "OK")
	_check_mission_complete()
	mission_updated.emit()


func _check_mission_complete() -> void:
	if (intel_secured and hostiles_alive == 0) or (hostiles_alive == 0 and hostiles_total > 0):
		if not mission_completed:
			mission_completed = true
			log_event("VICTOIRE // SECTEUR LIBÉRÉ !", "OK")


func apply_damage_to_player(amount: float, from_pos: Vector3 = Vector3.ZERO) -> void:
	if player_health <= 0.0:
		return
	player_health = maxf(0.0, player_health - amount)
	player_bpm = minf(165.0, player_bpm + 22.0)
	player_damaged.emit(player_health, player_max_health, from_pos)
	if player_health <= 0.0:
		killstreak = 0
		log_event("SOLDAT À TERRE — MISSION ÉCHOUÉE", "CRIT")
		player_died.emit()


func reset_mission_state() -> void:
	player_health = player_max_health
	player_stamina = 100.0
	player_bpm = 78.0
	hostiles_total = 0
	hostiles_alive = 0
	intel_secured = false
	mission_completed = false
	power_grid_online = true
	is_paused = false
	get_tree().paused = false


func set_paused(paused: bool) -> void:
	is_paused = paused
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func cycle_weather_preset() -> void:
	var next_idx: int = (int(weather_preset) + 1) % 4
	weather_preset = next_idx as WeatherPreset
	var names := ["JOUR ENSOLEILLÉ", "CRÉPUSCULE DE GUERRE", "ASSAUT ORAGEUX", "RAID NOCTURNE"]
	log_event("ATMOSPHÈRE : " + names[next_idx], "INFO")
	settings_changed.emit()


func notify_settings_changed() -> void:
	settings_changed.emit()
