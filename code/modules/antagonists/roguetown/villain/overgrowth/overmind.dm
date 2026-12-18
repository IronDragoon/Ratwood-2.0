/**
 * The Overgrowth player's bodiless point of view.
 *
 * It can move only within the Spore Field. It senses through its mycelium, so walls and darkness
 * don't hide anything inside the Spore Field, and fog hides everything outside it.
 */
/mob/camera/overmind
	name = "Overmind" // PLACEHOLDER
	real_name = "Overmind" // PLACEHOLDER
	hud_type = /datum/hud/overmind
	lighting_alpha = LIGHTING_PLANE_ALPHA_INVISIBLE
	see_in_dark = 8
	sight = SEE_SELF|SEE_TURFS|SEE_MOBS|SEE_OBJS
	/// The Overgrowth this Overmind controls.
	var/datum/overgrowth/overgrowth
	/// Fog images, one per turf, made when first needed and kept for reuse.
	var/list/turf/fog_cache = list()
	/// The fog images on show, each mapped to TRUE.
	var/list/image/shown_fog = list()
	/// The client the fog is shown to. A mob's client is already null by the time Logout() runs.
	var/client/fog_client
	/// What clicks do: one of the OVERGROWTH_MODE_* defines.
	var/build_mode = OVERGROWTH_MODE_MAT
	/// The build buttons.
	var/list/datum/action/overgrowth_mode/mode_actions = list()
	/// The button that buys the next Bloom.
	var/datum/action/overgrowth_bloom/bloom_action
	/// Counts down a disconnected player's absence, before the role is offered to ghosts.
	var/absence_timer

/mob/camera/overmind/Initialize(mapload, datum/overgrowth/owner)
	. = ..()
	overgrowth = owner
	overgrowth?.overmind = src
	for(var/action_type in typesof(/datum/action/overgrowth_mode))
		var/datum/action/overgrowth_mode/button = new action_type(src)
		button.Grant(src)
		mode_actions += button
	bloom_action = new(src)
	bloom_action.Grant(src)

/mob/camera/overmind/Destroy()
	clear_fog()
	QDEL_LIST(mode_actions)
	QDEL_NULL(bloom_action)
	if(absence_timer)
		deltimer(absence_timer)
		absence_timer = null
	var/datum/overgrowth/owner = overgrowth
	overgrowth = null
	fog_cache = null
	. = ..()
	// Deleted some other way than by handover or defeat, such as by an admin: the role goes to ghosts.
	if(owner?.overmind == src)
		owner.overmind = null
		if(!owner.defeated)
			owner.offer_handover()

/mob/camera/overmind/Login()
	. = ..()
	if(absence_timer)
		deltimer(absence_timer)
		absence_timer = null
	if(overgrowth?.dormant)
		overgrowth.set_dormant(FALSE)
	update_fog()
	update_readout()

/mob/camera/overmind/Logout()
	clear_fog()
	. = ..()
	if(overgrowth && !overgrowth.defeated)
		// Checked a moment later, once it's clear whether the player disconnected or left the body for good.
		addtimer(CALLBACK(src, PROC_REF(check_absence)), 1 SECONDS)

/// A player who left for good hands over at once; a disconnected one gets a while to come back.
/mob/camera/overmind/proc/check_absence()
	if(client || !overgrowth || overgrowth.defeated)
		return
	if(!key)
		overgrowth.offer_handover()
		return
	if(!absence_timer)
		absence_timer = addtimer(CALLBACK(src, PROC_REF(absence_ran_out)), OVERGROWTH_ABSENCE_TIME, TIMER_STOPPABLE)

/mob/camera/overmind/proc/absence_ran_out()
	absence_timer = null
	if(client || !overgrowth || overgrowth.defeated)
		return
	overgrowth.offer_handover()

/// Gives up the Overgrowth for good. Ghosts are asked to take it over.
/mob/camera/overmind/verb/abandon_overgrowth()
	set name = "Abandon Overgrowth"
	set category = "Overgrowth"
	// PLACEHOLDER: wording.
	if(tgui_alert(src, "Leave the Overgrowth for good? Ghosts will be asked to take it over, and you won't be credited with it.", "Abandon Overgrowth", list("Abandon", "Stay")) != "Abandon")
		return
	mind?.remove_antag_datum(/datum/antagonist/overgrowth)
	ghostize(FALSE)

/mob/camera/overmind/Move(NewLoc, direct)
	if(!overgrowth?.in_field(get_turf(NewLoc)))
		return FALSE
	forceMove(NewLoc)
	return TRUE

/mob/camera/overmind/Moved(atom/OldLoc, Dir, Forced = FALSE)
	. = ..()
	update_fog()

/// It can rise into the open air above its Spore Field, and sink back, but never leave it.
/mob/camera/overmind/canZMove(direction, turf/target)
	return overgrowth?.in_field(target)

/mob/camera/overmind/verb/overmind_rise()
	set name = "Rise"
	set category = "Overgrowth"
	zMove(UP, TRUE)

/mob/camera/overmind/verb/overmind_sink()
	set name = "Sink"
	set category = "Overgrowth"
	zMove(DOWN, TRUE)

/// Shift-click examines; any other click does whatever the current build mode does to the tile clicked.
/mob/camera/overmind/ClickOn(atom/A, params)
	if(check_click_intercept(params, A))
		return
	var/list/modifiers = params2list(params)
	if(modifiers["shift"])
		ShiftClickOn(A)
		return
	if(world.time <= next_move)
		return
	var/turf/T = get_turf(A)
	if(!T || !overgrowth)
		return
	// Structures check the path rule, which searches the whole nest, so they can't be placed as fast as Mat.
	changeNext_move(build_mode == OVERGROWTH_MODE_MAT ? CLICK_CD_RAPID : CLICK_CD_MELEE)
	switch(build_mode)
		if(OVERGROWTH_MODE_MAT)
			overgrowth.try_spread(T, src)
		if(OVERGROWTH_MODE_WALL)
			overgrowth.try_build(T, /obj/structure/overgrowth/wall, OVERGROWTH_WALL_COST, src)
		if(OVERGROWTH_MODE_LASHER)
			overgrowth.try_build(T, /obj/structure/overgrowth/lasher, OVERGROWTH_LASHER_COST, src)
		if(OVERGROWTH_MODE_WONDER)
			overgrowth.try_start_wonder(T, src)
		if(OVERGROWTH_MODE_MEND)
			var/obj/structure/overgrowth/growth = istype(A, /obj/structure/overgrowth) ? A : (locate(/obj/structure/overgrowth) in T)
			overgrowth.try_mend(growth, src)

/// Redraws every button, for when what's available has changed.
/mob/camera/overmind/proc/refresh_buttons()
	for(var/datum/action/button as anything in mode_actions)
		button.build_all_button_icons()
	bloom_action?.build_all_button_icons()

/mob/camera/overmind/proc/set_build_mode(new_mode)
	build_mode = new_mode
	to_chat(src, span_notice("My clicks now: [new_mode].")) // PLACEHOLDER
	update_readout()

/// Puts the Overmind back on its Heart, after the Spore Field shrinks out from under it.
/mob/camera/overmind/proc/return_to_heart()
	if(overgrowth?.heart)
		forceMove(get_turf(overgrowth.heart))

/// Shows fog over every turf in view that is outside the Spore Field, and clears it from the rest.
/mob/camera/overmind/proc/update_fog()
	if(!client)
		return
	if(fog_client != client)
		clear_fog()
		fog_client = client
	var/list/view_size = getviewsize(client.view)
	var/radius = CEILING(max(view_size[1], view_size[2]) / 2, 1) + 1
	var/turf/center = get_turf(src)
	if(!center)
		return
	var/list/needed = list()
	for(var/turf/T as anything in RANGE_TURFS(radius, center))
		if(overgrowth?.in_field(T))
			continue
		var/image/fog = fog_cache[T]
		if(!fog)
			fog = image('icons/effects/alphacolors.dmi', T, "white")
			fog.plane = ABOVE_LIGHTING_PLANE
			fog.color = "#000000"
			fog.appearance_flags = RESET_COLOR|RESET_ALPHA|RESET_TRANSFORM
			fog_cache[T] = fog
		needed[fog] = TRUE
	// Both lists are associative, so the comparison stays cheap even with a wide view.
	var/list/to_remove = list()
	for(var/image/fog as anything in shown_fog)
		if(!needed[fog])
			to_remove += fog
	var/list/to_add = list()
	for(var/image/fog as anything in needed)
		if(!shown_fog[fog])
			to_add += fog
	fog_client.images -= to_remove
	fog_client.images += to_add
	shown_fog = needed

/mob/camera/overmind/proc/clear_fog()
	if(fog_client)
		for(var/image/fog as anything in shown_fog)
			fog_client.images -= fog
	shown_fog = list()
	fog_client = null

/// The Overmind speaks into the minds of everyone inside the Spore Field, and no one else.
/mob/camera/overmind/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null, message_range = 7, message_mode = null)
	if(client)
		if(client.prefs.muted & MUTE_IC)
			to_chat(src, span_warning("I cannot speak (muted)."))
			return
		if(client.handle_spam_prevention(message, MUTE_IC))
			return
	message = trim(copytext_char(sanitize(message), 1, MAX_MESSAGE_LEN))
	if(!message || !overgrowth)
		return
	log_talk(message, LOG_SAY, tag = "overmind")
	var/rendered = span_purple("<i>A voice in the spores whispers, \"[message]\"</i>") // PLACEHOLDER
	to_chat(src, rendered)
	// Typed, not "as anything": the list holds the Overmind too, which has already been shown the line.
	for(var/mob/living/listener in GLOB.alive_mob_list)
		if(listener.client && overgrowth.in_field(get_turf(listener)))
			to_chat(listener, rendered)
	for(var/mob/dead/observer/ghost as anything in GLOB.dead_mob_list)
		if(istype(ghost) && ghost.client)
			to_chat(ghost, "[FOLLOW_LINK(ghost, src)] <b>[overgrowth.name]</b>: [rendered]")

/**
 * The Overmind hears speech near its point of view, as anyone would, but only from speakers inside the Spore Field.
 *
 * It's given the speaker's own rendering of the message, so it understands every language.
 */
/mob/camera/overmind/Hear(message, atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, list/spans, message_mode, original_message)
	. = ..()
	if(!client || speaker == src || !overgrowth?.in_field(get_turf(speaker)))
		return
	to_chat(src, message)

/// Asks the player to name their Overgrowth. The name shows in the credits and can show in omens.
/mob/camera/overmind/proc/prompt_name()
	while(client && overgrowth)
		var/chosen = tgui_input_text(src, "Name your Overgrowth. The town may come to know it by this name.", "Overgrowth", overgrowth.name, MAX_NAME_LEN, encode = FALSE, timeout = 2 MINUTES) // PLACEHOLDER
		// Left unencoded because reject_bad_name() only lets letters, spaces and name punctuation through.
		if(!chosen)
			break
		var/clean = reject_bad_name(chosen, FALSE)
		if(clean)
			set_overgrowth_name(clean)
			break
		to_chat(src, span_warning("That name won't do. Try another.")) // PLACEHOLDER
	log_game("[key_name(src)] named their Overgrowth \"[overgrowth?.name]\".")

/mob/camera/overmind/proc/set_overgrowth_name(new_name)
	overgrowth.name = new_name
	name = new_name
	real_name = new_name
	mind?.name = new_name
	update_readout()

/// Refreshes the HUD readout of Biomass and Bloom.
/mob/camera/overmind/proc/update_readout()
	var/datum/hud/overmind/overmind_hud = hud_used
	if(!istype(overmind_hud) || !overgrowth)
		return
	var/next_bloom
	// PLACEHOLDER: readout wording.
	if(overgrowth.bloom >= OVERGROWTH_MAX_BLOOM)
		next_bloom = "Fully bloomed"
	else if(overgrowth.bloom_wait_left() > 0)
		next_bloom = "Next Bloom in [time2text(overgrowth.bloom_wait_left(), "mm:ss", 0)]"
	else
		next_bloom = "Ready to Bloom ([overgrowth.bloom_price()] Biomass)"
	if(overgrowth.wonder_complete)
		next_bloom = "My Wonder has bloomed"
	else if(overgrowth.wonder)
		next_bloom = "Wonder blooms in [time2text(overgrowth.wonder.time_left(), "mm:ss", 0)]"
	overmind_hud.readout.maptext = MAPTEXT("<b>[overgrowth.name]</b><br>Biomass: [round(overgrowth.biomass)] (+[overgrowth.income_per_minute()]/min)<br>Bloom: [overgrowth.bloom]<br>[next_bloom]<br>Fruiting Bodies: [length(overgrowth.fruiting_bodies)]/[overgrowth.fruiting_cap()]<br>Clicks: [build_mode]")

/datum/hud/overmind
	var/atom/movable/screen/overmind_readout/readout

/datum/hud/overmind/New(mob/owner)
	..()
	readout = new
	readout.hud = src
	infodisplay += readout

/datum/hud/overmind/Destroy()
	readout = null // Deleted with infodisplay.
	return ..()

/atom/movable/screen/overmind_readout
	name = "Overgrowth"
	screen_loc = "WEST:6,NORTH-3"
	maptext_width = 192
	maptext_height = 128
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
