extends RefCounted
## The five quality levels. Every key here is applied by Perf.gd / Settings.apply_env and changes
## something real. "High" is the game's original look.

const IDS := ["very_low", "low", "medium", "high", "ultra"]
const NAMES := ["Very Low", "Low", "Medium", "High", "Ultra"]

## shadow_quality: 0 none, 1 helmet and key spotlights, 2 + nearby lamps, 3 as designed, 4 extended.
## water: "high_quality" = screen-space water reflections; water_lite = no screen/depth sampling.
## effects: 0..3, scales particle counts, glow and how far lamps stay lit.
const LIST := [
	{"render_scale": 0.6, "msaa": 0, "fxaa": false, "shadow_quality": 0, "shadow_size": 512, "texture_quality": 0,
		"ssao": false, "ssr": false, "ssil": false, "fog": false, "high_quality": false, "water_lite": true, "effects": 0},
	{"render_scale": 0.75, "msaa": 0, "fxaa": true, "shadow_quality": 1, "shadow_size": 1024, "texture_quality": 1,
		"ssao": false, "ssr": false, "ssil": false, "fog": false, "high_quality": false, "water_lite": false, "effects": 1},
	{"render_scale": 0.85, "msaa": 0, "fxaa": true, "shadow_quality": 2, "shadow_size": 2048, "texture_quality": 1,
		"ssao": false, "ssr": false, "ssil": false, "fog": true, "high_quality": true, "water_lite": false, "effects": 2},
	{"render_scale": 1.0, "msaa": 1, "fxaa": false, "shadow_quality": 3, "shadow_size": 4096, "texture_quality": 2,
		"ssao": true, "ssr": true, "ssil": false, "fog": true, "high_quality": true, "water_lite": false, "effects": 2},
	{"render_scale": 1.0, "msaa": 2, "fxaa": false, "shadow_quality": 4, "shadow_size": 8192, "texture_quality": 3,
		"ssao": true, "ssr": true, "ssil": true, "fog": true, "high_quality": true, "water_lite": false, "effects": 3},
]

# texture_quality 0..3 -> mip bias and anisotropic filtering
const MIP_BIAS := [0.8, 0.0, 0.0, -0.2]
const ANISO := [Viewport.ANISOTROPY_DISABLED, Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_16X]
# effects 0..3
const PARTICLES := [0.4, 0.65, 1.0, 1.4]
const LIGHT_RANGE := [0.6, 0.8, 1.0, 1.25]
# by shadow_quality
const SHADOW_FILTER := [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD,
	RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
const SHADOW_FADE := [0.0, 10.0, 12.0, 20.0, 32.0]
