extends RefCounted
## Conservative hardware assessment. It only chooses where Auto mode STARTS; measured frame times
## (AdaptiveController) decide where it ends up. Names are hints, never proof of performance.

enum Tier { VERY_LOW, LOW, ENTRY, MID, HIGH, ULTRA }
const TIER_NAMES := ["Very low-end", "Low-end", "Entry-level / integrated", "Mid-range", "High-end", "Ultra high-end"]
## Starting preset for each tier. Ultra is never a starting point: it must be earned by measurement.
const TIER_PRESET := [0, 1, 1, 2, 3, 3]

const SOFTWARE := ["llvmpipe", "swiftshader", "softpipe", "software rasterizer", "basic render", "warp"]
const WEAK := ["gt 610", "gt 620", "gt 630", "gt 710", "gt 720", "gt 730", "gt 1030", "mx110", "mx130", "mx150",
	"(r) hd graphics", "intel hd graphics", "r5 2", "r7 2", "mali", "adreno"]
const INTEGRATED := ["intel(r) hd", "intel(r) uhd", "intel hd", "intel uhd", "iris", "radeon(tm) graphics",
	"radeon graphics", "vega 3", "vega 6", "vega 8", "radeon 6", "radeon 7", "radeon 8"]
const HIGH := ["rtx 3070", "rtx 3080", "rtx 3090", "rtx 4060 ti", "rtx 4070", "rtx 5070", "rx 6750", "rx 6800",
	"rx 6900", "rx 6950", "rx 7700", "rx 7800", "rx 9070"]
const ULTRA := ["rtx 4080", "rtx 4090", "rtx 5080", "rtx 5090", "rx 7900 xt"]

## Reads what the engine can tell us about this machine.
static func gather() -> Dictionary:
	var headless := DisplayServer.get_name() == "headless"
	var mem := OS.get_memory_info()
	return {
		"adapter": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"device_type": int(RenderingServer.get_video_adapter_type()),
		"api": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"ram_mb": int(mem.get("physical", -1) / 1048576) if int(mem.get("physical", -1)) > 0 else -1,
		"cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(),
		"screen": Vector2i.ZERO if headless else DisplayServer.screen_get_size(),
		"refresh": -1.0 if headless else DisplayServer.screen_get_refresh_rate(),
		"os": OS.get_name(),
	}

static func _has(name: String, list: Array) -> bool:
	for s in list:
		if name.contains(s):
			return true
	return false

## Returns {"tier": Tier, "preset": int, "reason": String}. Pure function of gather()'s output.
static func classify(info: Dictionary) -> Dictionary:
	var name := str(info.get("adapter", "")).to_lower()
	var type := int(info.get("device_type", 0))
	var tier := Tier.ENTRY
	var reason := ""
	if name == "":
		tier = Tier.LOW
		reason = "graphics device unknown, using a safe compatibility preset"
	elif type == RenderingDevice.DEVICE_TYPE_CPU or _has(name, SOFTWARE):
		tier = Tier.VERY_LOW
		reason = "software rendering (no hardware GPU in use)"
	elif _has(name, WEAK):
		tier = Tier.LOW
		reason = "older or entry-level graphics chip"
	elif name.begins_with("apple m"):
		tier = Tier.MID
		reason = "Apple silicon"
	elif type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or _has(name, INTEGRATED):
		tier = Tier.ENTRY
		reason = "integrated graphics"
	elif type == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
		tier = Tier.LOW
		reason = "virtualised graphics"
	elif _has(name, ULTRA):
		tier = Tier.ULTRA
		reason = "very fast graphics card"
	elif _has(name, HIGH):
		tier = Tier.HIGH
		reason = "fast graphics card"
	elif type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU or _has(name, ["geforce", "radeon rx", "arc(tm) a", "arc a"]):
		tier = Tier.MID
		reason = "dedicated graphics card"
	else:
		tier = Tier.LOW
		reason = "unrecognised graphics device, using a safe preset"
	# Laptop variants of fast chips are much slower than their names suggest.
	if tier >= Tier.HIGH and _has(name, ["laptop", "mobile", "max-q"]):
		tier = (tier - 1) as Tier
		reason += " (laptop variant)"
	var ram := int(info.get("ram_mb", -1))
	var threads := int(info.get("threads", 0))
	if (ram > 0 and ram < 3500) or (threads > 0 and threads <= 2):
		if tier > Tier.LOW:
			tier = Tier.LOW
			reason += "; limited memory or processor"
	elif ram > 0 and ram < 7000 and tier > Tier.MID:
		tier = Tier.MID
		reason += "; under 8 GB of memory"
	var preset: int = TIER_PRESET[tier]
	# Integrated graphics driving a very large screen starts one step lower.
	var screen: Vector2i = info.get("screen", Vector2i.ZERO)
	if tier <= Tier.ENTRY and screen.x * screen.y > 2560 * 1440:
		preset = maxi(0, preset - 1)
		reason += "; large screen"
	return {"tier": tier, "preset": preset, "reason": reason}
