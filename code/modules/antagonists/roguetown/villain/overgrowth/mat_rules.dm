// Where Mat can grow, and how it spreads, including between z-levels.
// These are global procs, with no Overgrowth needed, so unit tests can check them on their own.

/// Whether Mat can cover this turf at all: solid open ground, or shallow water, with nothing dense standing on it.
/proc/overgrowth_can_hold_mat(turf/T)
	if(!isopenturf(T) || istype(T, /turf/open/floor/rogue/overgrowth_mat))
		return FALSE
	// Open space has no floor to take root in, and lava burns it away.
	if(istransparentturf(T) || istype(T, /turf/open/lava))
		return FALSE
	if(istype(T, /turf/open/water))
		var/turf/open/water/water = T
		if(water.swim_skill) // Deep water, the kind you have to swim.
			return FALSE
	// Closed doors, windows and other obstacles have to be broken first (ticket 04).
	for(var/obj/O in T)
		if(O.density && !istype(O, /obj/structure/overgrowth))
			return FALSE
	return TRUE

/**
 * Every turf that Mat on this turf could spread to next, whether or not Mat can actually grow there.
 *
 * Mat moves the way a climber can:
 * * a step in a cardinal direction
 * * up a climbable wall, onto the floor above it, when there's open air above this turf
 * * down from an open-space edge, onto the floor below it
 * * up or down a flight of stairs
 */
/proc/overgrowth_mat_links(turf/T)
	. = list()
	for(var/dir in GLOB.cardinals)
		var/turf/next = get_step(T, dir)
		if(!next)
			continue
		. += next
		if(isclosedturf(next))
			var/turf/closed/wall = next
			if(!wall.wallclimb)
				continue
			// The same checks a person climbing this wall faces, in /turf/closed/attack_hand().
			var/turf/above_here = GET_TURF_ABOVE(T)
			var/turf/above_wall = GET_TURF_ABOVE(wall)
			if(istype(above_here, /turf/open/transparent/openspace) && isopenturf(above_wall) && !istransparentturf(above_wall))
				. += above_wall
		else if(istype(next, /turf/open/transparent/openspace))
			var/turf/below_edge = GET_TURF_BELOW(next)
			if(below_edge)
				. += below_edge
	for(var/obj/structure/stairs/stairs in T)
		for(var/dir in list(stairs.dir, REVERSE_DIR(stairs.dir)))
			var/turf/far_end = stairs.get_target_loc(dir)
			if(far_end)
				. += far_end

/**
 * Every turf whose links could include this one: the reverse of overgrowth_mat_links().
 *
 * Callers check each candidate with overgrowth_mat_links(), so this only has to be generous, never exact.
 */
/proc/overgrowth_mat_link_sources(turf/T)
	. = list()
	var/list/centers = list(T)
	var/turf/below = GET_TURF_BELOW(T) // A wall someone could climb up onto us from.
	if(below)
		centers += below
	var/turf/above = GET_TURF_ABOVE(T) // An open-space edge someone could drop onto us from.
	if(above)
		centers += above
	for(var/turf/center as anything in centers)
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(center, dir)
			if(next)
				. += next
	for(var/obj/structure/stairs/stairs in T)
		for(var/dir in list(stairs.dir, REVERSE_DIR(stairs.dir)))
			var/turf/far_end = stairs.get_target_loc(dir)
			if(far_end)
				. += far_end
