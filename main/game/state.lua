local catalog = require("main.game.catalog")
local mathx = require("main.app.mathx")
local grid = require("main.game.grid")

local M = {}

local function copy_resources()
	return {
		credits = catalog.STARTING_RESOURCES.credits,
		power = catalog.STARTING_RESOURCES.power,
		oxygen = catalog.STARTING_RESOURCES.oxygen,
		food = catalog.STARTING_RESOURCES.food,
		waste = catalog.STARTING_RESOURCES.waste,
		minerals = catalog.STARTING_RESOURCES.minerals,
		intelligence = catalog.STARTING_RESOURCES.intelligence,
	}
end

function M.create()
	return {
		grid = grid.create(),
		resources = copy_resources(),
		crew = catalog.STARTING_CREW,
		day = 1,
		time_of_day = mathx.hours_to_time(catalog.DAY_START_HOUR, catalog.DAY_LENGTH, catalog.HOURS_PER_DAY),
		total_time = 0.0,
		stability = catalog.MAX_STABILITY,
		build_mode = nil,
		selected_cell = nil,
		pending_invite = false,
		invite_arrived = false,
		invite_timer = 0.0,
		invite_purchase_count = 0,
		pending_trade = false,
		trade_payload_minerals = 0.0,
		trade_payload_credits = 0.0,
		storm_timer = 0.0,
		wind_initialized = false,
		wind_active = false,
		wind_timer = 0.0,
		wind_strength = 0.0,
		effective_wind_strength = 0.0,
		solar_modifier = 1.0,
		solar_modifier_timer = 0.0,
		wind_modifier = 1.0,
		wind_modifier_timer = 0.0,
		survival_death_progress = 0.0,
		survival_death_cooldown = 0.0,
		casualties = 0,
		event_queue = {},
		urgent_events = {},
		pending_event = nil,
		events_day = 0,
		events_today = 0,
		event_next_allowed_time = 0.0,
		notice = nil,
		notice_timer = 0.0,
		machine_power_ratio = 1.0,
		machine_powered = true,
		last_export = 0.0,
		total_exported = 0.0,
		max_crew = catalog.STARTING_CREW,
		game_over = false,
		alert = "Mission start: invite crew, then build Recycle, Mine, Habitat and Shuttle Pad.",
	}
end

return M
