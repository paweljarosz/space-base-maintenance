local catalog = require("main.game.catalog")
local grid = require("main.game.grid")
local app_log = require("main.app.log")
local mathx = require("main.app.mathx")
local stringx = require("main.app.stringx")

local M = {}
local logger = app_log.get("sim")
local clamp = mathx.clamp
local random_range = mathx.random_range
local round_number = mathx.round

local POSITIVE_EVENTS = {
	"friendly_ship",
	"program_grant",
	"rich_vein",
	"windy_day",
	"research_breakthrough",
	"life_support_patent",
	"mission_celebration",
	"crew_repair",
	"crop_surge",
	"recycling_breakthrough",
}

local CRISIS_POSITIVE_EVENTS = {
	"friendly_ship",
	"program_grant",
	"rich_vein",
	"crew_repair",
	"crop_surge",
	"recycling_breakthrough",
}

local NEGATIVE_EVENTS = {
	"sandstorm",
	"disease",
	"waste_party",
	"oxygen_leak",
	"cloudy_day",
	"calm_day",
	"field_accident",
	"crew_departure",
	"crew_dispute",
}

local HARD_NEGATIVE_EVENTS = {
	"meteor_impact",
	"critical_failure",
}

local INSTABILITY_ACCIDENT_EVENTS = {
	"field_accident",
	"disease",
	"crew_dispute",
	"oxygen_leak",
}

local DECISION_COST_SANDSTORM_SEAL = 18.0
local DECISION_COST_DISEASE_QUARANTINE = 14.0
local DECISION_COST_OXYGEN_PATCH = 12.0
local DECISION_COST_FIELD_RESCUE = 20.0
local DECISION_COST_CREW_RETENTION = 16.0
local DECISION_COST_CREW_MEMORIAL = 8.0
local DECISION_COST_PATENT_LOCAL = 14.0
local DECISION_COST_MILESTONE_PARTY = 12.0
local DECISION_COST_CREW_MEDIATION = 12.0
local DECISION_COST_METEOR_SHIELD = 28.0
local DECISION_COST_FAILURE_ISOLATION = 24.0

local EVENT_PROMPTS = {
	friendly_ship = {
		title = "Friendly Signal",
		body = "A friendly ship enters orbit and offers limited support.",
		options = {
			{ label = "Request research data" },
			{ label = "Request supply credits" },
		},
	},
	program_grant = {
		title = "Program Grant",
		body = "Mission Control approves an additional budget transfer.",
		options = {
			{ label = "Accept transfer" },
		},
	},
	rich_vein = {
		title = "Rich Vein Found",
		body = "A high-value deposit can be sold quickly or studied.",
		options = {
			{ label = "Sell immediately" },
			{ label = "Analyze sample" },
		},
	},
	windy_day = {
		title = "Powerful Winds",
		body = "Wind fronts are stronger than forecast.",
		options = {
			{ label = "Store extra charge" },
			{ label = "Push turbine output" },
		},
	},
	sandstorm = {
		title = "Sandstorm Front",
		body = "A dense sandstorm approaches the colony perimeter.",
		options = {
			{ label = "Seal exterior systems (-18c)" },
			{ label = "Ride out the storm" },
		},
	},
	disease = {
		title = "Medical Alert",
		body = "An infection spreads through life-support corridors.",
		options = {
			{ label = "Strict quarantine (-14c)" },
			{ label = "Keep operations running" },
		},
	},
	waste_party = {
		title = "Crew Celebration",
		body = "The crew held an unscheduled party between shifts.",
		options = {
			{ label = "Log and continue" },
		},
	},
	oxygen_leak = {
		title = "Oxygen Leak",
		body = "Pressure dropped in one habitat conduit.",
		options = {
			{ label = "Emergency patch (-12c)" },
			{ label = "Wait for normal repair" },
		},
	},
	cloudy_day = {
		title = "Cloud Cover",
		body = "Thick atmospheric haze is reducing solar output.",
		options = {
			{ label = "Adjust operations" },
		},
	},
	calm_day = {
		title = "Calm Air",
		body = "Wind activity dropped across the entire sector.",
		options = {
			{ label = "Accept reduced output" },
		},
	},
	research_breakthrough = {
		title = "Research Breakthrough",
		body = "A major discovery can be commercialized fast or explored deeper.",
		options = {
			{ label = "License the discovery" },
			{ label = "Deepen the study" },
		},
	},
	life_support_patent = {
		title = "Life-Support Patent",
		body = "The crew found a method that can improve survival systems.",
		options = {
			{ label = "Sell rights to Earth" },
			{ label = "Deploy locally first (-14c)" },
		},
	},
	field_accident = {
		title = "Field Accident",
		body = "An external work team suffered a severe accident during exploration.",
		options = {
			{ label = "Run full rescue (-20c)" },
			{ label = "Keep perimeter secure" },
		},
	},
	crew_departure = {
		title = "Crew Transfer Request",
		body = "A long-serving astronaut requests immediate transfer off-world.",
		options = {
			{ label = "Offer retention package (-16c)" },
			{ label = "Approve transfer" },
		},
	},
	crew_dispute = {
		title = "Crew Dispute",
		body = "Two teams are in conflict over shift assignments and research priority.",
		options = {
			{ label = "Fund mediation (-12c)" },
			{ label = "Force overtime" },
		},
	},
	mission_celebration = {
		title = "Mission Milestone",
		body = "The colony reached a public milestone. Crew expects recognition.",
		options = {
			{ label = "Host celebration (-12c)" },
			{ label = "Skip ceremony" },
		},
	},
	crew_repair = {
		title = "Crew Repair",
		body = "An astronaut improvised a low-cost fix on a damaged module.",
		options = {
			{ label = "Apply the repair" },
		},
	},
	crop_surge = {
		title = "Crop Surge",
		body = "The greenhouse team found a way to accelerate plant growth.",
		options = {
			{ label = "Harvest the gain" },
		},
	},
	recycling_breakthrough = {
		title = "Recycling Breakthrough",
		body = "A better recycling routine can cut waste and recover useful supplies.",
		options = {
			{ label = "Deploy the method" },
		},
	},
	meteor_impact = {
		title = "Meteor Impact Warning",
		body = "A fast meteor cluster is about to strike the base perimeter.",
		options = {
			{ label = "Raise shield grid (-28c)" },
			{ label = "Brace for impact" },
		},
	},
	critical_failure = {
		title = "Critical Systems Failure",
		body = "Core distribution systems are failing under stress.",
		options = {
			{ label = "Emergency isolation (-24c)" },
			{ label = "Keep systems online" },
		},
	},
}

local function apply_resource_delta(current, cap_value, delta)
	return mathx.clamp(current + delta, 0.0, cap_value)
end

local function make_counts()
	local counts = {}
	for key in pairs(catalog.BUILDINGS) do
		counts[key] = 0
	end
	return counts
end

local function apply_storage(caps, storage, amount)
	if storage.power then
		caps.power = caps.power + storage.power * amount
	end
	if storage.oxygen then
		caps.oxygen = caps.oxygen + storage.oxygen * amount
	end
	if storage.food then
		caps.food = caps.food + storage.food * amount
	end
	if storage.waste then
		caps.waste = caps.waste + storage.waste * amount
	end
	if storage.minerals then
		caps.minerals = caps.minerals + storage.minerals * amount
	end
end

local function get_daylight(time_of_day)
	return mathx.daylight_factor(
		time_of_day,
		catalog.DAY_LENGTH,
		catalog.HOURS_PER_DAY,
		catalog.DAY_START_HOUR,
		catalog.DAY_END_HOUR
	)
end

local function get_total_power_demand(counts)
	local demand = 0.0
	for key, amount in pairs(counts) do
		local definition = catalog.BUILDINGS[key]
		if definition.power_use then
			demand = demand + (definition.power_use * amount)
		end
	end
	return demand
end

local function sell_intelligence(state, amount)
	local normalized_amount = math.max(0.0, amount or 0.0)
	if normalized_amount <= 0.0 then
		return 0
	end

	local export_value = math.floor((normalized_amount * catalog.EXPORT_RATE) + 0.5)
	state.resources.credits = state.resources.credits + export_value
	state.total_exported = state.total_exported + normalized_amount
	state.resources.intelligence = math.max(0.0, state.resources.intelligence - normalized_amount)
	return export_value
end

local function export_full_intelligence(state, counts)
	local intelligence_goal = M.get_intelligence_goal(state, counts)
	if intelligence_goal <= 0.0 then
		return 0
	end

	local export_value = 0
	local exported_intelligence = 0.0
	while state.resources.intelligence + 0.0001 >= intelligence_goal do
		exported_intelligence = exported_intelligence + intelligence_goal
		export_value = export_value + sell_intelligence(state, intelligence_goal)
	end

	if export_value > 0 then
		state.last_export = export_value
		logger:trace("Intel auto-exported at cap.", {
			intelligence = exported_intelligence,
			credits = export_value,
			goal = intelligence_goal,
		})
	end

	return export_value
end

local function get_crew_cycle(daylight)
	if daylight > 0.05 then
		return {
			oxygen = 1.30,
			food = 1.70,
			waste = 1.50,
		}
	end

	return {
		oxygen = 0.65,
		food = 0.0,
		waste = 0.0,
	}
end

local function capture_event_snapshot(state)
	return {
		credits = state.resources.credits,
		power = state.resources.power,
		oxygen = state.resources.oxygen,
		food = state.resources.food,
		waste = state.resources.waste,
		minerals = state.resources.minerals,
		intelligence = state.resources.intelligence,
		crew = state.crew,
		stability = state.stability,
	}
end

local function append_snapshot_delta(parts, label, before_value, after_value)
	local delta = after_value - before_value
	if math.abs(delta) < 0.01 then
		return
	end

	local sign = delta > 0 and "+" or "-"
	table.insert(parts, string.format("%s%s %s", sign, stringx.format_delta_amount(delta), label))
end

local function build_event_outcome_text(before_snapshot, after_snapshot)
	local parts = {}
	append_snapshot_delta(parts, "credits", before_snapshot.credits, after_snapshot.credits)
	append_snapshot_delta(parts, "power", before_snapshot.power, after_snapshot.power)
	append_snapshot_delta(parts, "O2", before_snapshot.oxygen, after_snapshot.oxygen)
	append_snapshot_delta(parts, "food", before_snapshot.food, after_snapshot.food)
	append_snapshot_delta(parts, "waste", before_snapshot.waste, after_snapshot.waste)
	append_snapshot_delta(parts, "minerals", before_snapshot.minerals, after_snapshot.minerals)
	append_snapshot_delta(parts, "intel", before_snapshot.intelligence, after_snapshot.intelligence)

	local crew_delta = after_snapshot.crew - before_snapshot.crew
	if crew_delta ~= 0 then
		table.insert(parts, string.format("%+d crew", crew_delta))
	end

	append_snapshot_delta(parts, "stability", before_snapshot.stability, after_snapshot.stability)

	if #parts == 0 then
		return ""
	end

	return "(" .. table.concat(parts, ", ") .. ")"
end

local function set_notice(state, text, duration)
	state.notice = text
	state.notice_timer = duration or 5.0
end

local function adjust_stability(state, delta)
	state.stability = clamp(state.stability + delta, 0.0, catalog.MAX_STABILITY)
end

local function try_spend_credits(state, cost)
	if state.resources.credits < cost then
		return false
	end
	state.resources.credits = state.resources.credits - cost
	return true
end

local function spend_credits_up_to(state, max_cost)
	local cost = math.min(state.resources.credits, max_cost)
	state.resources.credits = state.resources.credits - cost
	return cost
end

local function ensure_urgent_events(state)
	if type(state.urgent_events) ~= "table" then
		state.urgent_events = {}
	end
	return state.urgent_events
end

local function queue_urgent_event(state, event_id, reason)
	local urgent_events = ensure_urgent_events(state)
	table.insert(urgent_events, {
		id = event_id,
		reason = reason,
	})
end

local function register_crew_deaths(state, requested_losses, reason, allow_last_death)
	local loss_count = math.max(0, round_number(requested_losses or 0))
	local max_losses = allow_last_death and state.crew or math.max(0, state.crew - 1)
	local losses = math.min(max_losses, loss_count)
	if losses <= 0 then
		return 0
	end

	for _ = 1, losses do
		state.crew = state.crew - 1
		state.casualties = state.casualties + 1
		queue_urgent_event(state, "crew_death", reason or "crew fatality")
	end

	return losses
end

local function each_anchor_building(state, callback)
	grid.each_cell(state.grid, function(cell)
		if cell.building and cell.building.is_anchor then
			callback(cell, cell.building)
		end
	end)
end

local function ensure_integrity(building)
	if building.integrity == nil then
		building.integrity = 1.0
	end
end

local function get_output_counts(state)
	local counts = make_counts()
	each_anchor_building(state, function(_, building)
		ensure_integrity(building)
		if building.integrity > 0.0 then
			counts[building.key] = counts[building.key] + clamp(building.integrity, 0.0, 1.0)
		end
	end)
	return counts
end

local function get_breakable_anchors(state)
	local anchors = {}
	each_anchor_building(state, function(cell, building)
		ensure_integrity(building)
		if building.key ~= "command" and building.integrity > 0.0 then
			table.insert(anchors, {
				cell = cell,
				building = building,
			})
		end
	end)
	return anchors
end

local function get_damaged_anchors(state)
	local anchors = {}
	each_anchor_building(state, function(_, building)
		ensure_integrity(building)
		if building.key ~= "command" and building.integrity > 0.0 and building.integrity < 0.92 then
			table.insert(anchors, building)
		end
	end)
	return anchors
end

local function repair_random_damaged_building(state, min_repair, max_repair)
	local anchors = get_damaged_anchors(state)
	if #anchors <= 0 then
		return nil, 0.0
	end

	local target = anchors[math.random(1, #anchors)]
	local before = target.integrity
	target.integrity = clamp(target.integrity + random_range(min_repair, max_repair), 0.0, 1.0)
	target.last_integrity_visual = nil
	return target.key, target.integrity - before
end

local function destroy_random_breakable_building(state)
	local anchors = get_breakable_anchors(state)
	if #anchors <= 0 then
		return nil
	end

	local target = anchors[math.random(1, #anchors)]
	target.building.integrity = 0.0
	target.building.last_integrity_visual = nil
	return target.building.key
end

local function get_building_label(build_key)
	local definition = catalog.BUILDINGS[build_key]
	if definition and definition.label then
		return definition.label
	end
	return "module"
end

local function get_performance(state, caps, capacity)
	local oxygen_ratio = state.resources.oxygen / math.max(caps.oxygen, 1.0)
	local food_ratio = state.resources.food / math.max(caps.food, 1.0)
	local power_ratio = state.resources.power / math.max(caps.power, 1.0)
	local waste_ratio = 1.0 - (state.resources.waste / math.max(caps.waste, 1.0))
	local crew_ratio = capacity > 0 and (state.crew / capacity) or 0.5
	local stability_ratio = state.stability / math.max(catalog.MAX_STABILITY, 1.0)
	return clamp((oxygen_ratio + food_ratio + power_ratio + waste_ratio + crew_ratio + stability_ratio) / 6.0, 0.0, 1.0)
end

local function get_instability_factor(stability)
	if type(stability) ~= "number" then
		return 0.0
	end
	return clamp(1.0 - (stability / math.max(catalog.MAX_STABILITY, 1.0)), 0.0, 1.0)
end

local function get_crisis_factor(state, caps, capacity)
	local oxygen_ratio = state.resources.oxygen / math.max(caps.oxygen, 1.0)
	local food_ratio = state.resources.food / math.max(caps.food, 1.0)
	local power_ratio = state.resources.power / math.max(caps.power, 1.0)
	local waste_ratio = state.resources.waste / math.max(caps.waste, 1.0)
	local overcrowd = math.max(0, state.crew - capacity)
	local crisis = 0.0

	if oxygen_ratio <= 0.20 then
		crisis = crisis + (((0.20 - oxygen_ratio) / 0.20) * 0.38)
	end
	if food_ratio <= 0.20 then
		crisis = crisis + (((0.20 - food_ratio) / 0.20) * 0.28)
	end
	if power_ratio <= 0.20 then
		crisis = crisis + (((0.20 - power_ratio) / 0.20) * 0.16)
	end
	if waste_ratio >= 0.80 then
		crisis = crisis + (((waste_ratio - 0.80) / 0.20) * 0.24)
	end
	if overcrowd > 0 then
		crisis = crisis + math.min(0.14, overcrowd * 0.06)
	end

	crisis = crisis + (get_instability_factor(state.stability) * 0.12)
	return clamp(crisis, 0.0, 1.0)
end

local function has_critical_shortage(state, caps)
	return state.resources.oxygen <= 0.0
		or state.resources.food <= 0.0
		or state.resources.waste >= (caps.waste * 0.90)
end

local function pick_event_id(state, caps, capacity, performance)
	local crew = state.crew
	local day = state.day
	local stability = state.stability
	local crew_ratio = capacity > 0 and (crew / capacity) or 0.5
	local crew_pressure = clamp((crew_ratio - 0.45) * 1.2, 0.0, 1.0)
	local instability = get_instability_factor(stability)
	local crisis = get_crisis_factor(state, caps, capacity)
	local recovery_bias = clamp((crisis * 0.85) + (has_critical_shortage(state, caps) and 0.18 or 0.0), 0.0, 0.90)
	if crisis > 0.30 and math.random() < recovery_bias then
		return CRISIS_POSITIVE_EVENTS[math.random(1, #CRISIS_POSITIVE_EVENTS)]
	end

	if instability > 0.35 then
		local accident_bias = clamp(((instability - 0.35) * 1.15) + (crew_pressure * 0.20) - (crisis * 0.22), 0.0, 0.75)
		if math.random() < accident_bias then
			return INSTABILITY_ACCIDENT_EVENTS[math.random(1, #INSTABILITY_ACCIDENT_EVENTS)]
		end
	end

	if day >= catalog.HARD_EVENTS_UNLOCK_DAY then
		local hard_bias = clamp(catalog.HARD_EVENT_CHANCE + (crew_pressure * 0.12) + ((performance - 0.5) * 0.10) + (instability * 0.28) - (crisis * 0.26), 0.08, 0.82)
		if math.random() < hard_bias then
			return HARD_NEGATIVE_EVENTS[math.random(1, #HARD_NEGATIVE_EVENTS)]
		end
	end

	local harmful_bias = clamp(0.30 + ((performance - 0.5) * 0.9) + (crew_pressure * 0.42) + (instability * 0.30) - (crisis * 0.45), 0.08, 0.90)
	if math.random() < harmful_bias then
		return NEGATIVE_EVENTS[math.random(1, #NEGATIVE_EVENTS)]
	end
	return POSITIVE_EVENTS[math.random(1, #POSITIVE_EVENTS)]
end

local function schedule_wind_phase(state, active)
	state.wind_active = active
	if active then
		state.wind_strength = random_range(catalog.WIND_POWER_MIN, catalog.WIND_POWER_MAX)
		state.wind_timer = mathx.hours_to_time(random_range(catalog.WIND_ACTIVE_MIN_HOURS, catalog.WIND_ACTIVE_MAX_HOURS), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	else
		state.wind_strength = 0.0
		state.wind_timer = mathx.hours_to_time(random_range(catalog.WIND_CALM_MIN_HOURS, catalog.WIND_CALM_MAX_HOURS), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	end
end

local function update_active_modifiers(state, dt)
	if state.solar_modifier_timer > 0.0 then
		state.solar_modifier_timer = math.max(0.0, state.solar_modifier_timer - dt)
		if state.solar_modifier_timer <= 0.0 then
			state.solar_modifier = 1.0
		end
	end

	if state.wind_modifier_timer > 0.0 then
		state.wind_modifier_timer = math.max(0.0, state.wind_modifier_timer - dt)
		if state.wind_modifier_timer <= 0.0 then
			state.wind_modifier = 1.0
		end
	end

	if state.notice_timer > 0.0 then
		state.notice_timer = math.max(0.0, state.notice_timer - dt)
		if state.notice_timer <= 0.0 then
			state.notice = nil
		end
	end
end

local function update_wind_cycle(state, dt)
	if not state.wind_initialized then
		state.wind_initialized = true
		schedule_wind_phase(state, true)
	end

	state.wind_timer = math.max(0.0, state.wind_timer - dt)
	if state.wind_timer <= 0.0 then
		schedule_wind_phase(state, not state.wind_active)
	end

	local effective_wind = state.wind_active and state.wind_strength or 0.0
	effective_wind = effective_wind * state.wind_modifier
	if state.storm_timer > 0.0 then
		effective_wind = math.max(effective_wind, catalog.STORM_WIND_POWER)
	end
	state.effective_wind_strength = effective_wind
end

local function get_efficiency(state, caps, power_ratio, overcrowd)
	local waste_pressure = state.resources.waste / math.max(caps.waste, 1.0)
	local efficiency = 1.0

	efficiency = efficiency - math.min(0.35, waste_pressure * 0.35)
	efficiency = efficiency - math.min(0.3, overcrowd * 0.15)
	efficiency = efficiency * (0.6 + power_ratio * 0.4)

	if state.resources.oxygen <= 0.0 then
		efficiency = efficiency * 0.35
	end
	if state.resources.food <= 0.0 then
		efficiency = efficiency * 0.45
	end

	return clamp(efficiency, 0.1, 1.0)
end

local function update_alert(state, caps, power_ratio, overcrowd, daylight)
	if state.pending_event then
		state.alert = "Event awaiting command decision."
		return
	end

	if state.game_over then
		state.alert = "The base has fallen silent."
	elseif state.resources.oxygen <= 0.0 then
		state.alert = "Oxygen depleted. Crew is dying."
	elseif state.resources.food <= 0.0 then
		state.alert = "Food exhausted. Crew is starving."
	elseif state.machine_power_ratio <= 0.01 and state.machine_powered == false then
		state.alert = "No power. Machines offline."
	elseif power_ratio < 0.5 then
		state.alert = "Rolling blackout."
	elseif state.resources.waste >= caps.waste * 0.9 then
		state.alert = "Waste is overflowing."
	elseif overcrowd > 0 then
		state.alert = "Habitats are overcrowded."
	elseif state.storm_timer > 0.0 then
		state.alert = "Sandstorm reducing solar output."
	elseif state.pending_trade then
		state.alert = "Trade shuttle inbound."
	elseif state.pending_invite and state.invite_arrived then
		state.alert = "Shuttle docked. Transfer in progress."
	elseif state.pending_invite then
		state.alert = "Crew shuttle inbound."
	elseif daylight > 0.05 then
		state.alert = "Day shift stable."
	else
		state.alert = "Night shift stable."
	end
end

local function schedule_day_events(state, caps, capacity)
	if state.events_day == state.day then
		return
	end

	state.events_day = state.day
	state.events_today = 0
	state.event_queue = {}
	state.event_next_allowed_time = 0.0

	if state.day < catalog.EVENTS_UNLOCK_DAY then
		return
	end

	local performance = get_performance(state, caps, capacity)
	local crisis = get_crisis_factor(state, caps, capacity)
	local critical_shortage = has_critical_shortage(state, caps)
	local event_count = math.random(0, catalog.EVENTS_MAX_PER_DAY)
	local crew_pressure = clamp((state.crew - catalog.STARTING_CREW) / 6.0, 0.0, 1.0)
	if state.crew >= 3 then
		event_count = math.max(1, event_count)
	end
	if crew_pressure > 0.34 then
		event_count = math.min(catalog.EVENTS_MAX_PER_DAY, event_count + 1)
	end
	if performance > 0.75 then
		event_count = math.min(catalog.EVENTS_MAX_PER_DAY, event_count + 1)
	elseif performance < 0.35 then
		event_count = math.max(0, event_count - 1)
	end
	if crisis > 0.35 then
		event_count = math.max(0, event_count - 1)
	end
	if crisis > 0.70 then
		event_count = math.min(event_count, 1)
	end
	if critical_shortage and math.random() < 0.65 then
		event_count = math.max(1, math.min(event_count, 1))
	end

	local min_trigger_time = mathx.hours_to_time(catalog.EVENT_MIN_HOUR, catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	local max_trigger_time = mathx.hours_to_time(catalog.EVENT_MAX_HOUR, catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	local min_gap_time = mathx.hours_to_time(catalog.EVENT_MIN_GAP_HOURS * (1.0 + (crisis * 0.9)), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	local next_min_trigger = min_trigger_time

	for _ = 1, event_count do
		if next_min_trigger > max_trigger_time then
			break
		end

		table.insert(state.event_queue, {
			trigger_time = random_range(next_min_trigger, max_trigger_time),
			id = pick_event_id(state, caps, capacity, performance),
		})

		local event_entry = state.event_queue[#state.event_queue]
		next_min_trigger = event_entry.trigger_time + min_gap_time
	end

	table.sort(state.event_queue, function(a, b)
		return a.trigger_time < b.trigger_time
	end)
end

local function remove_resource_with_margin(value, loss, cap_value)
	local floor_value = cap_value * catalog.EVENT_MIN_RESOURCE_RATIO
	return math.max(floor_value, value - loss)
end

local function cap_waste_event(value, cap_value)
	local max_value = cap_value * catalog.EVENT_MAX_WASTE_RATIO
	return math.min(max_value, value)
end

local function apply_integrity_damage(state, damage, floor_value)
	each_anchor_building(state, function(_, building)
		ensure_integrity(building)
		local spread = random_range(0.8, 1.2)
		building.integrity = math.max(floor_value, building.integrity - (damage * spread))
	end)
end

local function normalize_event_choice_index(choice_index, option_count)
	return math.max(1, math.min(round_number(choice_index or 1), option_count))
end

local function clamp_post_event_state(state, caps)
	state.resources.power = clamp(state.resources.power, 0.0, caps.power)
	state.resources.oxygen = clamp(state.resources.oxygen, 0.0, caps.oxygen)
	state.resources.food = clamp(state.resources.food, 0.0, caps.food)
	state.resources.waste = clamp(state.resources.waste, 0.0, caps.waste)
	state.resources.minerals = clamp(state.resources.minerals, 0.0, caps.minerals)
	state.resources.intelligence = math.max(0.0, state.resources.intelligence)
	state.crew = math.max(0, state.crew)
end

local function apply_event_choice(state, event_id, choice, caps, pending_event)
	if event_id == "friendly_ship" then
		if choice == 2 then
			local credits_bonus = random_range(14.0, 28.0)
			state.resources.credits = state.resources.credits + credits_bonus
			adjust_stability(state, 2.0)
			set_notice(state, "Friendly ship delivered emergency supplies.", 5.0)
		else
			local intel_bonus = random_range(6.0, 12.0)
			state.resources.intelligence = state.resources.intelligence + intel_bonus
			adjust_stability(state, 3.0)
			set_notice(state, "Friendly ship shared research data.", 5.0)
		end
		return
	end

	if event_id == "program_grant" then
		local credits_bonus = random_range(25.0, 45.0)
		state.resources.credits = state.resources.credits + credits_bonus
		adjust_stability(state, 4.0)
		set_notice(state, "Mission Control transferred additional credits.", 5.0)
		return
	end

	if event_id == "rich_vein" then
		if choice == 2 then
			local sample_amount = math.min(state.resources.minerals, random_range(2.0, 4.0))
			state.resources.minerals = state.resources.minerals - sample_amount
			state.resources.intelligence = state.resources.intelligence + random_range(10.0, 16.0)
			state.resources.credits = state.resources.credits + random_range(4.0, 8.0)
			adjust_stability(state, 2.0)
			set_notice(state, "Sample analysis improved scientific output.", 5.0)
			return
		end

		local sell_amount = math.min(state.resources.minerals, random_range(5.0, 10.0))
		if sell_amount <= 0.5 then
			state.resources.credits = state.resources.credits + random_range(8.0, 14.0)
			set_notice(state, "Survey rights sold for a small profit.", 5.0)
			return
		end

		local payout = sell_amount * catalog.TRADE_MINERAL_VALUE * 2.8
		state.resources.minerals = state.resources.minerals - sell_amount
		state.resources.credits = state.resources.credits + payout
		adjust_stability(state, 1.0)
		set_notice(state, "Rare mineral sold at premium market rate.", 5.0)
		return
	end

	if event_id == "windy_day" then
		local duration = mathx.hours_to_time(random_range(catalog.EVENT_EFFECT_MIN_HOURS, catalog.EVENT_EFFECT_MAX_HOURS), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
		if choice == 2 then
			state.wind_modifier = math.max(state.wind_modifier, catalog.EVENT_WINDY_WIND_FACTOR + 0.2)
			state.wind_modifier_timer = math.max(state.wind_modifier_timer, duration)
			apply_integrity_damage(state, random_range(0.01, 0.03), 0.10)
			adjust_stability(state, -1.0)
			set_notice(state, "Turbines overdriven for maximum power.", 5.0)
		else
			state.wind_modifier = math.max(state.wind_modifier, catalog.EVENT_WINDY_WIND_FACTOR)
			state.wind_modifier_timer = math.max(state.wind_modifier_timer, duration)
			state.resources.power = state.resources.power + (caps.power * 0.12)
			adjust_stability(state, 2.0)
			set_notice(state, "Stored additional power from strong winds.", 5.0)
		end
		return
	end

	if event_id == "sandstorm" then
		state.storm_timer = math.max(state.storm_timer, mathx.hours_to_time(random_range(2.0, 4.0), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY))
		if choice == 1 and try_spend_credits(state, DECISION_COST_SANDSTORM_SEAL) then
			apply_integrity_damage(state, random_range(0.03, 0.08), 0.08)
			adjust_stability(state, -2.0)
			set_notice(state, "Storm shielding reduced damage.", 5.0)
		else
			apply_integrity_damage(state, random_range(0.08, 0.15), 0.04)
			adjust_stability(state, -6.0)
			set_notice(state, "Sandstorm damaged exposed modules.", 5.0)
		end
		return
	end

	if event_id == "disease" then
		if choice == 1 then
			local used_quarantine = try_spend_credits(state, DECISION_COST_DISEASE_QUARANTINE)

			if state.crew > 1 then
				local losses = register_crew_deaths(state, math.random(0, 1), "infection outbreak")
				adjust_stability(state, -(losses * 6.0))
			else
				state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.08, caps.oxygen)
			end

			if used_quarantine then
				set_notice(state, "Quarantine contained the outbreak.", 5.0)
			else
				set_notice(state, "Partial quarantine applied. Funds were low.", 5.0)
			end
			return
		end

		if state.crew > 1 then
			local losses = register_crew_deaths(state, 1, "infection outbreak")
			adjust_stability(state, -(losses * 9.0))
		else
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.16, caps.oxygen)
		end
		state.resources.intelligence = state.resources.intelligence + random_range(2.0, 5.0)
		set_notice(state, "Outbreak spread through the active shift.", 5.0)
		return
	end

	if event_id == "waste_party" then
		local waste_gain = (caps.waste * 0.22) + (state.crew * 0.35)
		state.resources.waste = cap_waste_event(state.resources.waste + waste_gain, caps.waste)
		adjust_stability(state, -3.0)
		set_notice(state, "Crew celebration increased waste load.", 5.0)
		return
	end

	if event_id == "oxygen_leak" then
		if choice == 1 and try_spend_credits(state, DECISION_COST_OXYGEN_PATCH) then
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.10, caps.oxygen)
			adjust_stability(state, -2.0)
			set_notice(state, "Emergency patch reduced oxygen losses.", 5.0)
		else
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.24, caps.oxygen)
			adjust_stability(state, -6.0)
			set_notice(state, "Leak vented oxygen reserves.", 5.0)
		end
		return
	end

	if event_id == "cloudy_day" then
		local duration = mathx.hours_to_time(random_range(catalog.EVENT_EFFECT_MIN_HOURS, catalog.EVENT_EFFECT_MAX_HOURS), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
		state.solar_modifier = math.min(state.solar_modifier, catalog.EVENT_CLOUDY_SOLAR_FACTOR)
		state.solar_modifier_timer = math.max(state.solar_modifier_timer, duration)
		adjust_stability(state, -1.0)
		set_notice(state, "Cloudy conditions reduced solar gain.", 5.0)
		return
	end

	if event_id == "calm_day" then
		local duration = mathx.hours_to_time(random_range(catalog.EVENT_EFFECT_MIN_HOURS, catalog.EVENT_EFFECT_MAX_HOURS), catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
		state.wind_modifier = math.min(state.wind_modifier, catalog.EVENT_CALM_WIND_FACTOR)
		state.wind_modifier_timer = math.max(state.wind_modifier_timer, duration)
		adjust_stability(state, -1.0)
		set_notice(state, "Calm air reduced turbine output.", 5.0)
		return
	end

	if event_id == "research_breakthrough" then
		if choice == 2 then
			local power_loss = caps.power * 0.18
			local food_loss = caps.food * 0.08
			state.resources.power = remove_resource_with_margin(state.resources.power, power_loss, caps.power)
			state.resources.food = remove_resource_with_margin(state.resources.food, food_loss, caps.food)
			state.resources.intelligence = state.resources.intelligence + random_range(12.0, 18.0)
			adjust_stability(state, 3.0)
			set_notice(state, "Deep analysis raised intel output at the cost of reserves.", 5.0)
		else
			local intel_spent = math.min(state.resources.intelligence, random_range(4.0, 8.0))
			state.resources.intelligence = math.max(0.0, state.resources.intelligence - intel_spent)
			state.resources.credits = state.resources.credits + random_range(26.0, 44.0)
			adjust_stability(state, 2.0)
			set_notice(state, "Breakthrough licensed for mission funding.", 5.0)
		end
		return
	end

	if event_id == "life_support_patent" then
		if choice == 2 then
			spend_credits_up_to(state, DECISION_COST_PATENT_LOCAL)
			state.resources.oxygen = state.resources.oxygen + (caps.oxygen * 0.18)
			adjust_stability(state, 6.0)
			set_notice(state, "Patent deployed locally. Crew morale improved.", 5.0)
		else
			local minerals_use = math.min(state.resources.minerals, random_range(2.0, 5.0))
			state.resources.minerals = state.resources.minerals - minerals_use
			state.resources.credits = state.resources.credits + random_range(18.0, 32.0)
			state.resources.intelligence = state.resources.intelligence + random_range(4.0, 8.0)
			adjust_stability(state, 2.0)
			set_notice(state, "Earth licensing deal increased funding and prestige.", 5.0)
		end
		return
	end

	if event_id == "field_accident" then
		if choice == 1 then
			if not try_spend_credits(state, DECISION_COST_FIELD_RESCUE) then
				spend_credits_up_to(state, 8.0)
			end
			state.resources.power = remove_resource_with_margin(state.resources.power, caps.power * 0.12, caps.power)
			local losses = register_crew_deaths(state, math.random(0, 1), "worksite accident")
			adjust_stability(state, 3.0 - (losses * 6.0))
			set_notice(state, "Rescue teams deployed after the accident.", 5.0)
		else
			state.resources.intelligence = state.resources.intelligence + random_range(3.0, 7.0)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.10, caps.oxygen)
			local losses = register_crew_deaths(state, 1, "exploration accident")
			adjust_stability(state, -7.0 - (losses * 7.0))
			set_notice(state, "Outer perimeter held, but casualties were reported.", 5.0)
		end
		return
	end

	if event_id == "crew_departure" then
		if choice == 1 then
			if try_spend_credits(state, DECISION_COST_CREW_RETENTION) then
				state.resources.intelligence = math.max(0.0, state.resources.intelligence - random_range(2.0, 4.0))
				adjust_stability(state, 5.0)
				set_notice(state, "Retention package accepted. Crew stayed aboard.", 5.0)
			else
				local leavers = 0
				if state.crew > 1 then
					state.crew = state.crew - 1
					leavers = 1
				end
				adjust_stability(state, -5.0)
				state.resources.credits = state.resources.credits + random_range(4.0, 8.0)
				if leavers > 0 then
					set_notice(state, "Funds were insufficient. One astronaut transferred out.", 5.0)
				else
					set_notice(state, "Retention failed, but no transfer was approved for a solo crew.", 5.0)
				end
			end
		else
			local leavers = 0
			if state.crew > 1 then
				state.crew = state.crew - 1
				leavers = 1
			end
			state.resources.credits = state.resources.credits + random_range(10.0, 16.0)
			state.resources.intelligence = math.max(0.0, state.resources.intelligence - random_range(3.0, 6.0))
			adjust_stability(state, -4.0)
			if leavers > 0 then
				set_notice(state, "Transfer approved. Team load eased but output dropped.", 5.0)
			else
				set_notice(state, "Transfer denied for a solo crew; morale still dropped.", 5.0)
			end
		end
		return
	end

	if event_id == "crew_dispute" then
		if choice == 1 then
			if not try_spend_credits(state, DECISION_COST_CREW_MEDIATION) then
				spend_credits_up_to(state, 6.0)
			end
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.05, caps.oxygen)
			state.resources.waste = cap_waste_event(state.resources.waste + (caps.waste * 0.08), caps.waste)
			adjust_stability(state, 3.0)
			set_notice(state, "Mediation cooled tensions, but resources were spent.", 5.0)
		else
			state.resources.credits = state.resources.credits + random_range(6.0, 12.0)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.08, caps.oxygen)
			state.resources.waste = cap_waste_event(state.resources.waste + (caps.waste * 0.12), caps.waste)
			adjust_stability(state, -9.0)
			set_notice(state, "Overtime pushed output, but morale fell sharply.", 5.0)
		end
		return
	end

	if event_id == "mission_celebration" then
		if choice == 1 then
			if not try_spend_credits(state, DECISION_COST_MILESTONE_PARTY) then
				spend_credits_up_to(state, 5.0)
			end
			state.resources.intelligence = state.resources.intelligence + random_range(3.0, 7.0)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.06, caps.oxygen)
			state.resources.waste = cap_waste_event(state.resources.waste + (caps.waste * 0.16), caps.waste)
			adjust_stability(state, 7.0)
			set_notice(state, "Milestone celebration raised morale but increased waste.", 5.0)
		else
			state.resources.credits = state.resources.credits + random_range(8.0, 14.0)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.04, caps.oxygen)
			adjust_stability(state, -5.0)
			set_notice(state, "Ceremony skipped. Budget improved, morale dropped.", 5.0)
		end
		return
	end

	if event_id == "crew_repair" then
		local repaired_key, restored = repair_random_damaged_building(state, 0.18, 0.42)
		if repaired_key and restored > 0.0 then
			adjust_stability(state, 3.0)
			set_notice(state, string.format("Crew repaired %s with an improvised low-cost fix.", get_building_label(repaired_key)), 5.0)
		else
			state.resources.credits = state.resources.credits + random_range(8.0, 14.0)
			adjust_stability(state, 2.0)
			set_notice(state, "Crew maintenance work prevented outside repair costs.", 5.0)
		end
		return
	end

	if event_id == "crop_surge" then
		state.resources.food = clamp(state.resources.food + (caps.food * 0.18) + random_range(2.0, 5.0), 0.0, caps.food)
		adjust_stability(state, 4.0)
		set_notice(state, "Greenhouse crop growth surged after a crew adjustment.", 5.0)
		return
	end

	if event_id == "recycling_breakthrough" then
		state.resources.waste = clamp(state.resources.waste - (caps.waste * 0.24), 0.0, caps.waste)
		state.resources.oxygen = clamp(state.resources.oxygen + (caps.oxygen * 0.12), 0.0, caps.oxygen)
		state.resources.food = clamp(state.resources.food + (caps.food * 0.08), 0.0, caps.food)
		adjust_stability(state, 5.0)
		set_notice(state, "A recycling breakthrough recovered air, food, and waste capacity.", 5.0)
		return
	end

	if event_id == "meteor_impact" then
		local destroyed_key = nil
		if choice == 1 and try_spend_credits(state, DECISION_COST_METEOR_SHIELD) then
			apply_integrity_damage(state, random_range(0.10, 0.20), 0.05)
			if math.random() < 0.35 then
				destroyed_key = destroy_random_breakable_building(state)
			end
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.12, caps.oxygen)
			adjust_stability(state, -8.0)
		else
			destroyed_key = destroy_random_breakable_building(state)
			apply_integrity_damage(state, random_range(0.18, 0.32), 0.05)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.20, caps.oxygen)
			state.resources.power = remove_resource_with_margin(state.resources.power, caps.power * 0.16, caps.power)
			adjust_stability(state, -15.0)
		end

		if destroyed_key then
			set_notice(state, string.format("Meteor impact destroyed %s.", get_building_label(destroyed_key)), 6.0)
		else
			set_notice(state, "Meteor impact caused severe structural damage.", 6.0)
		end
		return
	end

	if event_id == "critical_failure" then
		local destroyed_key = nil
		if choice == 1 and try_spend_credits(state, DECISION_COST_FAILURE_ISOLATION) then
			apply_integrity_damage(state, random_range(0.08, 0.18), 0.05)
			if math.random() < 0.30 then
				destroyed_key = destroy_random_breakable_building(state)
			end
			state.resources.power = remove_resource_with_margin(state.resources.power, caps.power * 0.18, caps.power)
			state.resources.waste = cap_waste_event(state.resources.waste + (caps.waste * 0.10), caps.waste)
			adjust_stability(state, -7.0)
		else
			destroyed_key = destroy_random_breakable_building(state)
			apply_integrity_damage(state, random_range(0.16, 0.30), 0.05)
			state.resources.power = remove_resource_with_margin(state.resources.power, caps.power * 0.24, caps.power)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.14, caps.oxygen)
			state.resources.waste = cap_waste_event(state.resources.waste + (caps.waste * 0.14), caps.waste)
			adjust_stability(state, -13.0)
		end

		if destroyed_key then
			set_notice(state, string.format("Critical failure destroyed %s.", get_building_label(destroyed_key)), 6.0)
		else
			set_notice(state, "Critical failure disrupted multiple systems.", 6.0)
		end
		return
	end

	if event_id == "crew_death" then
		local death_reason = "unexpected incident"
		if pending_event and pending_event.reason and pending_event.reason ~= "" then
			death_reason = pending_event.reason
		end

		if choice == 2 then
			state.resources.intelligence = state.resources.intelligence + random_range(2.0, 5.0)
			state.resources.oxygen = remove_resource_with_margin(state.resources.oxygen, caps.oxygen * 0.06, caps.oxygen)
			adjust_stability(state, -8.0)
			set_notice(state, "Operations continued after the fatality (" .. death_reason .. ").", 5.0)
		else
			spend_credits_up_to(state, DECISION_COST_CREW_MEMORIAL)
			state.resources.power = remove_resource_with_margin(state.resources.power, caps.power * 0.05, caps.power)
			adjust_stability(state, 4.0)
			set_notice(state, "Crew held a memorial service (" .. death_reason .. ").", 5.0)
		end
	end
end

local function process_events(state)
	if state.pending_event then
		return
	end

	if state.urgent_events and #state.urgent_events > 0 then
		state.pending_event = table.remove(state.urgent_events, 1)
		return
	end

	if state.time_of_day < (state.event_next_allowed_time or 0.0) then
		return
	end

	local next_event = state.event_queue[1]
	if not next_event then
		return
	end

	if type(next_event.trigger_time) ~= "number" then
		table.remove(state.event_queue, 1)
		return
	end

	if state.time_of_day >= next_event.trigger_time then
		state.pending_event = table.remove(state.event_queue, 1)
		state.events_today = state.events_today + 1
	end
end

local function update_building_integrity(state, dt, caps)
	local waste_ratio = state.resources.waste / math.max(caps.waste, 1.0)
	local wear = catalog.BUILDING_BASE_DECAY + (waste_ratio * catalog.BUILDING_WASTE_DECAY)
	if state.storm_timer > 0.0 then
		wear = wear + catalog.BUILDING_STORM_DECAY
	end
	if state.machine_power_ratio < 0.25 then
		wear = wear + ((0.25 - state.machine_power_ratio) * catalog.BUILDING_UNPOWERED_DECAY)
	end

	each_anchor_building(state, function(_, building)
		ensure_integrity(building)
		if building.integrity > 0.0 then
			building.integrity = math.max(0.0, building.integrity - (wear * dt))
		end
	end)
end

local function update_survival_losses(state, dt)
	if state.crew <= 0 then
		return
	end

	state.survival_death_cooldown = math.max(0.0, (state.survival_death_cooldown or 0.0) - dt)

	local pressure = 0.0
	local death_reason = "life-support failure"
	if state.resources.oxygen <= 0.0 then
		pressure = pressure + (dt / math.max(1.0, catalog.OXYGEN_DEATH_SECONDS))
		death_reason = "oxygen depletion"
	end
	if state.resources.food <= 0.0 then
		pressure = pressure + (dt / math.max(1.0, catalog.FOOD_DEATH_SECONDS))
		if state.resources.oxygen <= 0.0 then
			death_reason = "oxygen depletion and starvation"
		else
			death_reason = "starvation"
		end
	end

	if pressure <= 0.0 then
		state.survival_death_progress = math.max(0.0, state.survival_death_progress - (dt * 0.05))
		return
	end

	if state.survival_death_cooldown > 0.0 then
		return
	end

	state.survival_death_progress = state.survival_death_progress + pressure
	if state.survival_death_progress >= 1.0 and state.crew > 0 then
		state.survival_death_progress = 0.0
		state.survival_death_cooldown = catalog.SURVIVAL_DEATH_COOLDOWN
		register_crew_deaths(state, 1, death_reason, true)
		adjust_stability(state, -12.0)
	end
end

local function export_day(state)
	local export_value = sell_intelligence(state, state.resources.intelligence)
	state.last_export = export_value
	state.day = state.day + 1
	state.events_day = 0
	state.events_today = 0
	state.event_queue = {}
	state.pending_event = nil
	state.event_next_allowed_time = 0.0
end

local function resolve_arrival(state, capacity)
	if not state.pending_invite then
		return
	end

	if not state.invite_arrived and state.invite_timer <= catalog.INVITE_TRANSFER_REMAINING then
		if state.crew < capacity then
			state.invite_arrived = true
			state.crew = state.crew + 1
			state.max_crew = math.max(state.max_crew, state.crew)
			adjust_stability(state, 8.0)
		else
			state.pending_invite = false
			state.invite_arrived = false
		end
	end

	if state.invite_timer > 0.0 then
		return
	end

	state.pending_invite = false
	state.invite_arrived = false
end

function M.get_counts(state)
	local counts = make_counts()
	each_anchor_building(state, function(_, building)
		ensure_integrity(building)
		if building.integrity > 0.0 then
			counts[building.key] = counts[building.key] + 1
		end
	end)
	return counts
end

function M.get_resource_caps(counts)
	local caps = {
		power = catalog.BASE_CAPS.power,
		oxygen = catalog.BASE_CAPS.oxygen,
		food = catalog.BASE_CAPS.food,
		waste = catalog.BASE_CAPS.waste,
		minerals = catalog.BASE_CAPS.minerals,
	}

	for key, amount in pairs(counts) do
		local definition = catalog.BUILDINGS[key]
		if definition.storage then
			apply_storage(caps, definition.storage, amount)
		end
	end

	return caps
end

function M.get_capacity(counts)
	return counts.habitat * catalog.BUILDINGS.habitat.capacity
end

function M.get_intelligence_goal(state, counts)
	local effective_counts = counts or M.get_counts(state)
	local daily_research = (state.crew * catalog.CREW.intelligence) + ((effective_counts.mine or 0) * catalog.BUILDINGS.mine.intelligence)
	return math.max(catalog.INTELLIGENCE_PROGRESS_FLOOR, daily_research * catalog.DAY_LENGTH)
end

function M.get_repair_cost(build_key, integrity)
	local definition = catalog.BUILDINGS[build_key]
	if not definition then
		return 0
	end
	local base_cost = definition.repair_base_cost or definition.cost
	if not base_cost then
		return 0
	end

	local missing_ratio = clamp(1.0 - (integrity or 1.0), 0.0, 1.0)
	if missing_ratio <= 0.0 then
		return 0
	end

	local full_repair = math.max(1, math.floor((base_cost * catalog.REPAIR_COST_FACTOR) + 0.5))
	return math.max(1, math.floor((full_repair * missing_ratio) + 0.999))
end

function M.get_pending_event(state)
	return state.pending_event
end

function M.get_event_prompt(event_data)
	local event_id = event_data
	local reason = nil
	if type(event_data) == "table" then
		event_id = event_data.id
		reason = event_data.reason
	end

	if event_id == "crew_death" then
		local reason_text = reason or "unknown cause"
		return {
			title = "Crew Fatality",
			body = "An astronaut died due to " .. reason_text .. ". Should the base hold a memorial?",
			options = {
				{ label = "Hold a memorial" },
				{ label = "Get back to full operations" },
			},
		}
	end

	local prompt = EVENT_PROMPTS[event_id]
	if prompt then
		return prompt
	end

	return {
		title = "Event",
		body = "Unexpected planetary event detected.",
		options = {
			{ label = "Acknowledge" },
		},
	}
end

function M.resolve_pending_event(state, choice_index)
	if not state.pending_event or not state.pending_event.id then
		return false, "No pending event."
	end

	local pending_event = state.pending_event
	local prompt = M.get_event_prompt(pending_event)
	local before_snapshot = capture_event_snapshot(state)
	local option_count = 1
	if prompt.options and #prompt.options > 1 then
		option_count = #prompt.options
	end
	local choice = normalize_event_choice_index(choice_index, option_count)
	local counts = M.get_counts(state)
	local caps = M.get_resource_caps(counts)
	apply_event_choice(state, pending_event.id, choice, caps, pending_event)
	local effect_notice = state.notice
	local effect_duration = state.notice_timer

	clamp_post_event_state(state, caps)
	export_full_intelligence(state, M.get_counts(state))
	local after_snapshot = capture_event_snapshot(state)
	local outcome_text = build_event_outcome_text(before_snapshot, after_snapshot)
	local result_notice = outcome_text
	if effect_notice and effect_notice ~= "" then
		result_notice = effect_notice .. " " .. outcome_text
	end
	set_notice(state, result_notice, math.max(5.0, effect_duration or 0.0))
	state.event_next_allowed_time = math.min(
		catalog.DAY_LENGTH,
		state.time_of_day + mathx.hours_to_time(catalog.EVENT_POST_CHOICE_COOLDOWN_HOURS, catalog.DAY_LENGTH, catalog.HOURS_PER_DAY)
	)
	state.pending_event = nil
	if state.crew <= 0 and (not state.urgent_events or #state.urgent_events <= 0) then
		state.game_over = true
	end
	logger:info("Pending event resolved.", {
		event_id = pending_event.id,
		choice = choice,
		notice = result_notice,
	})

	return true, result_notice
end

function M.request_invite(state, invite_cost)
	local normalized_cost = math.max(1, round_number(invite_cost or catalog.INVITE_COST))
	local counts = M.get_counts(state)
	local capacity = M.get_capacity(counts)
	if state.pending_invite then
		return false, "A shuttle is already inbound."
	end
	if state.pending_trade then
		return false, "Trade shuttle is already inbound."
	end
	if state.crew >= capacity then
		return false, "No free habitat space."
	end
	if state.resources.credits < normalized_cost then
		return false, "Not enough credits."
	end

	state.resources.credits = state.resources.credits - normalized_cost
	state.pending_invite = true
	state.invite_arrived = false
	state.invite_timer = catalog.INVITE_TIME
	set_notice(state, "Crew shuttle inbound.", 4.0)
	logger:info("Crew invite requested.", {
		cost = normalized_cost,
		crew = state.crew,
		capacity = capacity,
	})
	return true
end

function M.request_trade(state, request_cost)
	local normalized_request_cost = math.max(0, round_number(request_cost or 0))
	local counts = M.get_counts(state)
	if state.pending_trade then
		return false, "Trade shuttle already inbound."
	end
	if state.pending_invite then
		return false, "Crew shuttle inbound. Wait for docking to finish."
	end
	if counts.landing_pad <= 0 then
		return false, "Build a landing pad first."
	end
	if state.resources.minerals < catalog.TRADE_MIN_MINERALS then
		return false, string.format("Need at least %d minerals to trade.", math.floor(catalog.TRADE_MIN_MINERALS + 0.5))
	end
	if normalized_request_cost > 0 and state.resources.credits < normalized_request_cost then
		return false, string.format("Need %d credits to request trade.", normalized_request_cost)
	end

	local payload = clamp(state.resources.minerals, catalog.TRADE_MIN_MINERALS, catalog.TRADE_MAX_MINERALS)
	local credits = payload * catalog.TRADE_MINERAL_VALUE
	if normalized_request_cost > 0 then
		state.resources.credits = state.resources.credits - normalized_request_cost
	end
	state.resources.minerals = state.resources.minerals - payload
	state.pending_trade = true
	state.trade_payload_minerals = payload
	state.trade_payload_credits = credits
	if normalized_request_cost > 0 then
		set_notice(state, string.format("Trade shuttle inbound for %d minerals (-%dc request).", math.floor(payload + 0.5), normalized_request_cost), 4.0)
	else
		set_notice(state, string.format("Trade shuttle inbound for %d minerals.", math.floor(payload + 0.5)), 4.0)
	end
	logger:info("Trade requested.", {
		payload = payload,
		credits = credits,
		request_cost = normalized_request_cost,
	})
	return true, payload, credits, normalized_request_cost
end

function M.complete_trade(state)
	if not state.pending_trade then
		return false
	end

	state.resources.credits = state.resources.credits + state.trade_payload_credits
	set_notice(state, string.format("Trade completed: +%d credits.", math.floor(state.trade_payload_credits + 0.5)), 5.0)
	state.pending_trade = false
	state.trade_payload_minerals = 0.0
	state.trade_payload_credits = 0.0
	logger:info("Trade completed.", {
		credits = state.resources.credits,
	})
	return true
end

function M.advance(state, dt)
	if state.game_over then
		return
	end

	state.total_time = state.total_time + dt
	state.time_of_day = state.time_of_day + dt
	if state.time_of_day >= catalog.DAY_LENGTH then
		while state.time_of_day >= catalog.DAY_LENGTH do
			state.time_of_day = state.time_of_day - catalog.DAY_LENGTH
			export_day(state)
		end
	end

	if state.storm_timer > 0.0 then
		state.storm_timer = math.max(0.0, state.storm_timer - dt)
	end
	if state.pending_invite then
		state.invite_timer = math.max(0.0, state.invite_timer - dt)
	end
	update_active_modifiers(state, dt)
	update_wind_cycle(state, dt)

	local counts = M.get_counts(state)
	local output_counts = get_output_counts(state)
	local caps = M.get_resource_caps(counts)
	local capacity = M.get_capacity(counts)
	schedule_day_events(state, caps, capacity)
	process_events(state)
	if state.pending_event then
		update_alert(state, caps, 1.0, math.max(0, state.crew - capacity), get_daylight(state.time_of_day))
		return
	end
	resolve_arrival(state, capacity)

	local daylight = get_daylight(state.time_of_day)
	local crew_cycle = get_crew_cycle(daylight)
	local storm_solar = state.storm_timer > 0.0 and 0.42 or 1.0
	local solar_output = output_counts.solar * catalog.BUILDINGS.solar.power_solar * daylight * storm_solar * state.solar_modifier
	local wind_output = output_counts.wind * catalog.BUILDINGS.wind.power_wind * state.effective_wind_strength
	local power_supply = solar_output + wind_output

	local crew_power_demand = state.crew * catalog.CREW.power_use
	local machine_power_demand = get_total_power_demand(counts)

	local available_power = state.resources.power + (power_supply * dt)
	local power_ratio = 1.0
	if crew_power_demand > 0.0 then
		power_ratio = math.min(1.0, available_power / (crew_power_demand * dt))
		available_power = available_power - (crew_power_demand * dt * power_ratio)
	end

	local machine_power_ratio = 1.0
	if machine_power_demand > 0.0 then
		machine_power_ratio = math.min(1.0, math.max(0.0, available_power) / (machine_power_demand * dt))
		available_power = available_power - (machine_power_demand * dt * machine_power_ratio)
	end
	state.machine_power_ratio = machine_power_ratio
	state.machine_powered = machine_power_demand <= 0.0 or machine_power_ratio > 0.01
	state.resources.power = clamp(available_power, 0.0, caps.power)

	local overcrowd = math.max(0, state.crew - capacity)
	local efficiency = get_efficiency(state, caps, power_ratio, overcrowd)
	local day_intel = daylight > 0.05 and catalog.INTEL_DAY_MULTIPLIER or catalog.INTEL_NIGHT_MULTIPLIER
	local stability_ratio = state.stability / math.max(catalog.MAX_STABILITY, 1.0)
	local stability_intel_factor = clamp(0.50 + (stability_ratio * 0.50), 0.50, 1.0)
	local stability_mining_factor = clamp(0.88 + (stability_ratio * 0.12), 0.88, 1.0)
	local intel_gather_multiplier = catalog.INTEL_GATHER_MULTIPLIER or 1.0
	local stability_loss_multiplier = catalog.STABILITY_LOSS_MULTIPLIER or 1.0

	local oxygen_delta =
		((output_counts.oxygen * catalog.BUILDINGS.oxygen.oxygen) * dt * machine_power_ratio)
		+ ((output_counts.recycler * catalog.BUILDINGS.recycler.oxygen) * dt * machine_power_ratio)
		- (state.crew * catalog.CREW.oxygen_use * crew_cycle.oxygen * dt)
	state.resources.oxygen = apply_resource_delta(state.resources.oxygen, caps.oxygen, oxygen_delta)

	local food_delta =
		((output_counts.farm * catalog.BUILDINGS.farm.food) * dt * machine_power_ratio)
		- (state.crew * catalog.CREW.food_use * crew_cycle.food * dt)
	state.resources.food = apply_resource_delta(state.resources.food, caps.food, food_delta)

	local waste_delta =
		(state.crew * catalog.CREW.waste * crew_cycle.waste * dt)
		- ((output_counts.recycler * catalog.BUILDINGS.recycler.waste_cleanup) * dt * machine_power_ratio)
	state.resources.waste = apply_resource_delta(state.resources.waste, caps.waste, waste_delta)

	local minerals_delta =
		((output_counts.mine * catalog.BUILDINGS.mine.minerals) * dt * machine_power_ratio * stability_mining_factor)
		+ ((output_counts.recycler * catalog.BUILDINGS.recycler.minerals) * dt * machine_power_ratio * stability_mining_factor)
		- ((output_counts.farm * catalog.BUILDINGS.farm.minerals_use) * dt * machine_power_ratio)
	state.resources.minerals = apply_resource_delta(state.resources.minerals, caps.minerals, minerals_delta)

	state.resources.intelligence = math.max(
		0.0,
		state.resources.intelligence
			+ (state.crew * catalog.CREW.intelligence * dt * efficiency * day_intel * stability_intel_factor * intel_gather_multiplier)
			+ ((output_counts.mine * catalog.BUILDINGS.mine.intelligence) * dt * machine_power_ratio * efficiency * day_intel * stability_intel_factor * intel_gather_multiplier)
	)
	export_full_intelligence(state, counts)

	update_building_integrity(state, dt, caps)
	update_survival_losses(state, dt)
	if not state.pending_event and state.urgent_events and #state.urgent_events > 0 then
		state.pending_event = table.remove(state.urgent_events, 1)
	end

	local stability_delta = 0.0
	if state.resources.oxygen <= 0.0 then
		stability_delta = stability_delta - (2.6 * stability_loss_multiplier * dt)
	else
		stability_delta = stability_delta + (0.08 * dt)
	end
	if state.resources.food <= 0.0 then
		stability_delta = stability_delta - (1.6 * stability_loss_multiplier * dt)
	end
	if power_ratio < 0.6 then
		stability_delta = stability_delta - ((0.6 - power_ratio) * 1.8 * stability_loss_multiplier * dt)
	end
	if state.resources.waste >= caps.waste * 0.85 then
		stability_delta = stability_delta - (0.9 * stability_loss_multiplier * dt)
	end
	if overcrowd > 0 then
		stability_delta = stability_delta - (overcrowd * 0.6 * stability_loss_multiplier * dt)
	end
	local calm_moment = state.resources.food > 0.0
		and state.resources.oxygen > 0.0
		and power_ratio > 0.75
		and state.resources.waste < (caps.waste * 0.55)
		and overcrowd == 0
		and state.storm_timer <= 0.0
	if calm_moment then
		if daylight > 0.05 then
			stability_delta = stability_delta + (0.04 * dt)
		else
			stability_delta = stability_delta + (0.10 * dt)
		end
	end
	if daylight > 0.0 and state.resources.food > 0.0 and state.resources.oxygen > 0.0 and state.resources.waste < caps.waste * 0.5 and power_ratio > 0.9 and overcrowd == 0 then
		stability_delta = stability_delta + (0.12 * dt)
	end
	state.stability = clamp(state.stability + stability_delta, 0.0, catalog.MAX_STABILITY)

	if state.crew <= 0 then
		state.crew = 0
		if not state.pending_event and (not state.urgent_events or #state.urgent_events <= 0) then
			state.game_over = true
		end
	end

	update_alert(state, caps, power_ratio, overcrowd, daylight)
end

return M
