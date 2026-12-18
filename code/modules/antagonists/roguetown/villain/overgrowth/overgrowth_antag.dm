/// The player controlling an Overgrowth, as its Overmind.
/datum/antagonist/overgrowth
	name = "Overgrowth" // PLACEHOLDER
	roundend_category = "Overgrowth"
	antagpanel_category = "Overgrowth"
	// Spawned with its own nest through spawn_overgrowth(), never added to an existing mob.
	show_in_antagpanel = FALSE
	show_in_roundend = TRUE
	rogue_enabled = TRUE
	/// The Overgrowth this player controls.
	var/datum/overgrowth/overgrowth
	/// Whether this player's triumphs have been given, so a second report can't give them again.
	var/triumphs_given = FALSE

/datum/antagonist/overgrowth/on_gain()
	var/mob/camera/overmind/overmind = owner.current
	if(istype(overmind))
		overgrowth = overmind.overgrowth
	. = ..()
	if(!silent)
		greet()

/datum/antagonist/overgrowth/greet()
	// PLACEHOLDER: all of this text is for the user to write.
	to_chat(owner.current, span_userdanger("I am the Overgrowth."))
	to_chat(owner.current, span_notice("I am a spreading fungus with no body, only a Heart to protect. If the Heart dies, so do I."))
	to_chat(owner.current, span_notice("I can move only through my Spore Field, the ground my Mat covers and the air just past it. Anyone standing in it hears me when I speak."))
	to_chat(owner.current, span_notice("Biomass gathers over time. I will spend it to spread and to grow."))

/// The credits line, written to everyone's chat as the bandits' is, and the Overmind's triumphs.
/datum/antagonist/overgrowth/roundend_report()
	if(!overgrowth)
		return
	to_chat(world, "[owner.key] was [overgrowth.name]. [overgrowth.result_text()]") // PLACEHOLDER wording
	if(triumphs_given)
		return
	triumphs_given = TRUE
	var/triumphs = overgrowth.triumphs_earned()
	if(triumphs)
		owner.adjust_triumphs(triumphs)
