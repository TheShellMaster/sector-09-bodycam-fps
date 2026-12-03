extends Node3D
## Modern Warfare Sunlit / Golden-Hour / Night Ops Atmospheric Lighting Controller
## Engineered for crystal-clear combat visibility AND locked 50-60 FPS on Intel HD / Linux OpenGL.

var world_env: WorldEnvironment
var env: Environment
var sky_mat: Material
var proc_sky: ProceduralSkyMaterial = null
var sun_light: DirectionalLight3D

var outdoor_wet_materials: Array[StandardMaterial3D] = []
var street_lights: Array[Node3D] = []


func _ready() -> void:
	GameManager.weather_controller = self
	_setup_environment()
	_setup_sun()
	GameManager.settings_changed.connect(_apply_graphics_and_weather)
	_apply_graphics_and_weather()


func _exit_tree() -> void:
	if GameManager.settings_changed.is_connected(_apply_graphics_and_weather):
		GameManager.settings_changed.disconnect(_apply_graphics_and_weather)


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()

	var sky := Sky.new()
	if ResourceLoader.exists("res://assets/sky_warzone.jpg"):
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load("res://assets/sky_warzone.jpg")
		sky_mat = pano
	else:
		proc_sky = ProceduralSkyMaterial.new()
		proc_sky.sky_top_color = Color(0.24, 0.42, 0.66)
		proc_sky.sky_horizon_color = Color(0.76, 0.68, 0.56)
		proc_sky.ground_bottom_color = Color(0.18, 0.16, 0.14)
		proc_sky.ground_horizon_color = Color(0.56, 0.50, 0.42)
		proc_sky.sun_angle_max = 22.0
		sky_mat = proc_sky
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	# Crisp Modern Warfare filmic contrast
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.tonemap_white = 4.5

	# Bright, readable tactical hemisphere lighting (zero pitch-black mud!)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 0.92

	# Warm dusty warzone horizon haze (classic CoD4 Modern Warfare look!)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.76, 0.68, 0.56)
	env.fog_light_energy = 0.95
	env.fog_density = 0.0085
	env.fog_sky_affect = 0.45

	env.glow_enabled = false
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.92

	world_env.environment = env
	add_child(world_env)


func _setup_sun() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
	sun_light.light_color = Color(1.0, 0.91, 0.78)
	sun_light.light_energy = 1.65
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.directional_shadow_max_distance = 48.0
	sun_light.directional_shadow_fade_start = 0.85
	sun_light.shadow_bias = 0.08
	sun_light.shadow_normal_bias = 1.2
	add_child(sun_light)


func _apply_graphics_and_weather() -> void:
	match GameManager.graphics_preset:
		0: # Performance + Crisp Orthogonal Sun Shadows (Intel HD 4000 ready!)
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun_light.directional_shadow_max_distance = 48.0
			env.glow_enabled = false
			get_viewport().scaling_3d_scale = 0.72
		1: # Équilibré (Ombres solaires étendues)
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun_light.directional_shadow_max_distance = 62.0
			env.glow_enabled = false
			get_viewport().scaling_3d_scale = 0.85
		2: # Haut (Natif + Ombres + Bloom)
			sun_light.shadow_enabled = true
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun_light.directional_shadow_max_distance = 75.0
			env.glow_enabled = true
			get_viewport().scaling_3d_scale = 1.0

	match GameManager.weather_preset:
		GameManager.WeatherPreset.DAWN_CLEAR: # Crisp high-contrast Modern Warfare Daylight
			if proc_sky != null:
				proc_sky.sky_top_color = Color(0.20, 0.38, 0.62)
				proc_sky.sky_horizon_color = Color(0.76, 0.66, 0.52)
				proc_sky.ground_horizon_color = Color(0.50, 0.44, 0.36)
			env.background_energy_multiplier = 1.05
			env.fog_light_color = Color(0.74, 0.66, 0.54)
			env.fog_density = 0.0055
			env.ambient_light_energy = 0.58
			sun_light.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
			sun_light.light_color = Color(1.0, 0.91, 0.78)
			sun_light.light_energy = 1.65
		GameManager.WeatherPreset.OVERCAST_DUSK: # Sunset Desert/Urban Siege
			if proc_sky != null:
				proc_sky.sky_top_color = Color(0.18, 0.24, 0.36)
				proc_sky.sky_horizon_color = Color(0.84, 0.48, 0.28)
				proc_sky.ground_horizon_color = Color(0.42, 0.30, 0.24)
			env.background_energy_multiplier = 0.78
			env.fog_light_color = Color(0.68, 0.46, 0.34)
			env.fog_density = 0.0095
			env.ambient_light_energy = 0.65
			sun_light.rotation_degrees = Vector3(-22.0, 52.0, 0.0)
			sun_light.light_color = Color(1.0, 0.64, 0.38)
			sun_light.light_energy = 1.72
		GameManager.WeatherPreset.RAIN_STORM: # Stormy Urban Assault
			if proc_sky != null:
				proc_sky.sky_top_color = Color(0.16, 0.20, 0.26)
				proc_sky.sky_horizon_color = Color(0.38, 0.43, 0.48)
				proc_sky.ground_horizon_color = Color(0.24, 0.27, 0.30)
			env.background_energy_multiplier = 0.58
			env.fog_light_color = Color(0.38, 0.43, 0.48)
			env.fog_density = 0.0125
			env.ambient_light_energy = 0.68
			sun_light.rotation_degrees = Vector3(-48.0, 20.0, 0.0)
			sun_light.light_color = Color(0.82, 0.88, 0.96)
			sun_light.light_energy = 1.32
		GameManager.WeatherPreset.FOGGY_NIGHT: # Night Ops NVG Raid
			if proc_sky != null:
				proc_sky.sky_top_color = Color(0.05, 0.08, 0.14)
				proc_sky.sky_horizon_color = Color(0.14, 0.19, 0.28)
				proc_sky.ground_horizon_color = Color(0.09, 0.11, 0.15)
			env.background_energy_multiplier = 0.26
			env.fog_light_color = Color(0.13, 0.18, 0.25)
			env.fog_density = 0.016
			env.ambient_light_energy = 0.52
			sun_light.rotation_degrees = Vector3(-35.0, -40.0, 0.0)
			sun_light.light_color = Color(0.60, 0.72, 0.94)
			sun_light.light_energy = 0.85
