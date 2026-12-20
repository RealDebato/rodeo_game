class_name HeatConfig
extends Resource
## Tunables of the overheating mechanic (see HeatField). A level without a HeatConfig has no
## overheating.
##
## The laser deposits heat through a round "brush" mask around the hit point: weight K = 1
## inside core_radius_m, falling smoothly to 0 at mask_radius_m. Per surface point:
##   under the mask (K > 0):  dh/dt = K / time_to_explode_s                 (h = 1: explosion)
##   elsewhere:               dh/dt = −1 / full_cooldown_s
## so a beam held still explodes the debris after exactly time_to_explode_s, and a point at the
## threshold that is no longer irradiated has cooled down completely after full_cooldown_s.
## Moving beams leave continuous heat strokes; repeated passes add up (spatial + temporal sum).

## Continuous irradiation of one cold point until the debris explodes [s].
@export_range(0.1, 30.0, 0.1, "suffix:s") var time_to_explode_s: float = 2.0
## Time for a point at the explosion threshold to cool down completely [s].
@export_range(0.1, 120.0, 0.1, "suffix:s") var full_cooldown_s: float = 10.0

@export_group("Heat mask")
## Full heating inside this radius around the laser hit [m]. Must be at least
## voxel_size_m · √3 / 2, so the explosion time is exact wherever the beam hits.
@export_range(0.05, 3.0, 0.01, "suffix:m") var core_radius_m: float = 0.25
## Heating fades smoothly to zero at this radius [m].
@export_range(0.1, 5.0, 0.01, "suffix:m") var mask_radius_m: float = 0.7
## Resolution of the heat grid in the debris body frame [m]. Smaller = finer strokes, more CPU.
@export_range(0.05, 1.0, 0.01, "suffix:m") var voxel_size_m: float = 0.2

@export_group("Glow")
## Emission strength at the explosion threshold (dark red -> orange -> yellow-white).
@export_range(0.0, 40.0, 0.1) var glow_energy: float = 9.0
## How much hot areas darken the base colour (0..1), for contrast against bright paint.
@export_range(0.0, 1.0, 0.05) var scorch_darkening: float = 0.85
## Heat above which the glow pulses as a warning (0..1; 1 = never).
@export_range(0.0, 1.0, 0.05) var warning_heat: float = 0.7


## Returns human-readable problems with this configuration (empty = valid).
func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if time_to_explode_s <= 0.0:
		errors.append("time_to_explode_s must be > 0")
	if full_cooldown_s <= 0.0:
		errors.append("full_cooldown_s must be > 0")
	if voxel_size_m <= 0.0:
		errors.append("voxel_size_m must be > 0")
	if core_radius_m < voxel_size_m * sqrt(3.0) * 0.5:
		errors.append("core_radius_m must be >= voxel_size_m · √3 / 2")
	if mask_radius_m <= core_radius_m:
		errors.append("mask_radius_m must be > core_radius_m")
	return errors


## Heating weight K of the mask at distance d from the laser hit (1 in the core, 0 outside).
func mask_weight(distance_m: float) -> float:
	return 1.0 - smoothstep(core_radius_m, mask_radius_m, distance_m)
