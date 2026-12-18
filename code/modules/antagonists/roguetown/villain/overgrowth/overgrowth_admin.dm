/// Starts an Overgrowth on the admin's turf, played by a chosen player.
/client/proc/spawn_overgrowth_verb()
	set category = "Game Master.Fun"
	set name = "Spawn Overgrowth"
	if(!check_rights(R_FUN))
		return
	var/turf/heart_turf = get_turf(mob)
	if(!isopenturf(heart_turf) || istransparentturf(heart_turf))
		to_chat(src, span_warning("Stand on solid open ground to place the Heart."))
		return
	var/list/candidates = list()
	for(var/client/C as anything in GLOB.clients)
		candidates[key_name(C)] = C
	var/picked = tgui_input_list(src, "Who will play the Overgrowth? They leave their current mob.", "Spawn Overgrowth", sortList(candidates))
	var/client/player = candidates[picked]
	if(!player?.mob)
		return
	if(tgui_alert(src, "Start an Overgrowth here, played by [key_name(player)]?", "Spawn Overgrowth", list("Yes", "No")) != "Yes")
		return
	var/datum/overgrowth/overgrowth = spawn_overgrowth(heart_turf, player.mob)
	if(!overgrowth)
		to_chat(src, span_warning("That player is no longer connected."))
		return
	log_admin("[key_name(src)] spawned an Overgrowth at [AREACOORD(heart_turf)], played by [key_name(player)].")
	message_admins(span_adminnotice("[key_name_admin(src)] spawned an Overgrowth at [ADMIN_VERBOSEJMP(heart_turf)], played by [key_name_admin(player)]."))
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Spawn Overgrowth")

/// Sets the Biomass or Bloom of a living Overgrowth.
/client/proc/adjust_overgrowth_verb()
	set category = "Game Master.Fun"
	set name = "Adjust Overgrowth"
	if(!check_rights(R_FUN))
		return
	var/list/choices = list()
	for(var/datum/overgrowth/overgrowth as anything in GLOB.overgrowths)
		if(!overgrowth.defeated)
			choices["[overgrowth.name] ([overgrowth.overmind ? key_name(overgrowth.overmind) : "no Overmind"])"] = overgrowth
	if(!length(choices))
		to_chat(src, span_warning("There are no living Overgrowths."))
		return
	var/datum/overgrowth/target = choices[tgui_input_list(src, "Which Overgrowth?", "Adjust Overgrowth", choices)]
	if(!target || target.defeated)
		return
	switch(tgui_input_list(src, "Change what?", "Adjust Overgrowth", list("Biomass", "Bloom", "Skip Bloom wait")))
		if("Biomass")
			var/amount = tgui_input_number(src, "Set Biomass to:", "Adjust Overgrowth", round(target.biomass), 100000, 0)
			if(isnull(amount) || target.defeated)
				return
			target.adjust_biomass(amount - target.biomass)
			log_admin("[key_name(src)] set the Biomass of the Overgrowth \"[target.name]\" to [amount].")
			message_admins("[key_name_admin(src)] set the Biomass of the Overgrowth \"[target.name]\" to [amount].")
		if("Bloom")
			var/new_bloom = tgui_input_number(src, "Set Bloom to:", "Adjust Overgrowth", target.bloom, OVERGROWTH_MAX_BLOOM, 1)
			if(isnull(new_bloom) || target.defeated)
				return
			target.set_bloom(new_bloom)
			log_admin("[key_name(src)] set the Bloom of the Overgrowth \"[target.name]\" to [target.bloom].")
			message_admins("[key_name_admin(src)] set the Bloom of the Overgrowth \"[target.name]\" to [target.bloom].")
		if("Skip Bloom wait")
			if(target.bloom >= OVERGROWTH_MAX_BLOOM)
				to_chat(src, span_warning("[target.name] is fully bloomed."))
				return
			target.time_in_bloom = GLOB.overgrowth_bloom_wait[target.bloom]
			log_admin("[key_name(src)] skipped the Bloom wait of the Overgrowth \"[target.name]\".")
			message_admins("[key_name_admin(src)] skipped the Bloom wait of the Overgrowth \"[target.name]\".")
