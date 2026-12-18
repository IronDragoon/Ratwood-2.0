/// Fungal ground. It replaces a floor and remembers it, so destroying the Mat restores the floor.
/turf/open/floor/rogue/overgrowth_mat
	name = "fungal mat" // PLACEHOLDER
	desc = "A spongy carpet of fungus, threaded with pale roots." // PLACEHOLDER
	icon_state = "mud1" // PLACEHOLDER sprite: tinted mud
	color = "#9a7fae" // PLACEHOLDER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	/// The Overgrowth this Mat belongs to.
	var/datum/overgrowth/overgrowth
	/// The floor this Mat replaced, put back when the Mat is destroyed.
	var/restore_type
	var/restore_icon_state
	var/restore_dir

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
