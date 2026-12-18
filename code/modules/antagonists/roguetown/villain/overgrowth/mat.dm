/**
 * Fungal ground. It replaces a floor and remembers it, so destroying the Mat restores the floor.
 *
 * Blades hack it away like undergrowth, and it burns readily, carrying fire from tile to tile.
 */
/turf/open/floor/rogue/overgrowth_mat
	name = "fungal mat" // PLACEHOLDER
	desc = "A spongy carpet of fungus, threaded with pale roots." // PLACEHOLDER
	icon_state = "mud1" // PLACEHOLDER sprite: tinted mud
	color = "#9a7fae" // PLACEHOLDER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	max_integrity = OVERGROWTH_MAT_INTEGRITY
	damage_deflection = 0
	blade_dulling = DULLING_CUT
	attacked_sound = list("plantcross")
	burn_power = 20
	spread_chance = 15
	/// The Overgrowth this Mat belongs to.
	var/datum/overgrowth/overgrowth
	/// The floor this Mat replaced, put back when the Mat is destroyed.
	var/restore_type
	var/restore_icon_state
	var/restore_dir

/// Whatever replaces this turf, its Overgrowth stops counting it as Mat.
/turf/open/floor/rogue/overgrowth_mat/Destroy(force)
	// A turf is only really destroyed when something replaces it.
	if(changing_turf)
		overgrowth?.forget_mat(src)
		overgrowth = null
	return ..()

/// Puts back the floor this Mat replaced. The owning Overgrowth's bookkeeping is done in remove_mat().
/turf/open/floor/rogue/overgrowth_mat/proc/restore_floor()
	if(!restore_type)
		return ScrapeAway()
	var/saved_icon_state = restore_icon_state
	var/saved_dir = restore_dir
	var/turf/restored = ChangeTurf(restore_type)
	// Smoothed floors work out their own icon_state; others may have been randomised or var-edited.
	if(!restored.smooth)
		restored.icon_state = saved_icon_state
	restored.setDir(saved_dir)
	return restored

/turf/open/floor/rogue/overgrowth_mat/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, object_damage_multiplier = 1)
	if(damage_type == BURN || damage_flag == "fire")
		damage_amount *= OVERGROWTH_FIRE_DAMAGE_MULT
	return ..()

/turf/open/floor/rogue/overgrowth_mat/turf_destruction(damage_flag)
	if(overgrowth)
		overgrowth.remove_mat(src)
	else
		restore_floor()

/// A fire burning on this tile eats the Mat away. Called each time the fire on it burns.
/turf/open/floor/rogue/overgrowth_mat/fire_act(added, maxstacks)
	. = ..()
	take_damage(OVERGROWTH_MAT_FIRE_DAMAGE, BURN, "fire", FALSE)

/// Touching a flame to the Mat sets it alight.
/turf/open/floor/rogue/overgrowth_mat/attackby(obj/item/I, mob/user, params)
	if(I.get_temperature() && !active_hotspot)
		user.visible_message(span_warning("[user] sets the fungal mat alight!"), span_warning("I set the fungal mat alight.")) // PLACEHOLDER
		new /obj/effect/hotspot(src)
		return TRUE
	return ..()
