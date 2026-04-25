local catalog = require("main.game.catalog")
local sim = require("main.game.sim")
local stringx = require("main.app.stringx")
local mission_presenter = require("main.presentation.mission_presenter")

local M = {}

local BUILD_COST_KEYS = {
	"habitat",
	"solar",
	"wind",
	"oxygen",
	"farm",
	"recycler",
	"mine",
	"landing_pad",
}

local function get_intelligence_goal(context)
	return sim.get_intelligence_goal(context.state, context.counts)
end

local function get_status_payload(context)
	local lines = {}
	local seen = {}
	local alert_text = context.state.alert
	if alert_text and alert_text ~= "" then
		table.insert(lines, alert_text)
		seen[alert_text] = true
	end

	if context.state.notice_timer > 0.0 and context.state.notice and context.state.notice ~= "" and not seen[context.state.notice] then
		table.insert(lines, context.state.notice)
		seen[context.state.notice] = true
	end

	if context.mission_notice_timer > 0.0 and context.mission_notice and context.mission_notice ~= "" and not seen[context.mission_notice] then
		table.insert(lines, context.mission_notice)
	end

	local base_alert_lower = string.lower(context.state.alert or "")
	local alert_good = string.find(base_alert_lower, "stable", 1, true) ~= nil
	return stringx.join_lines(lines), alert_good
end

local function get_selected_hud_action_state(context)
	local action_state = {
		repair_cost = 0,
		repair_visible = 0,
		can_repair = 0,
		trade_visible = 0,
		trade_ready = 0,
	}

	if context.state.build_mode then
		return action_state
	end

	local selected_building = context.selected_building
	if not selected_building then
		return action_state
	end

	local integrity = context.get_building_integrity(selected_building)
	local repair_cost = sim.get_repair_cost(selected_building.key, integrity)
	action_state.repair_cost = repair_cost
	if integrity <= 0.90 and repair_cost > 0 then
		action_state.repair_visible = 1
		if context.state.resources.credits >= repair_cost then
			action_state.can_repair = 1
		end
	end

	if selected_building.key ~= "landing_pad" then
		return action_state
	end

	action_state.trade_visible = 1
	local trade_blocked = context.shuttle_request_locked or context.state.game_over or context.state.pending_event or context.ui_pause
	if not trade_blocked
		and context.state.resources.minerals >= catalog.TRADE_MIN_MINERALS
		and context.state.resources.credits >= catalog.MANUAL_TRADE_REQUEST_COST then
		action_state.trade_ready = 1
	end

	return action_state
end

local function get_hud_build_costs(context)
	local costs = {}
	for _, build_key in ipairs(BUILD_COST_KEYS) do
		costs[build_key] = context.get_build_cost(build_key)
	end
	return costs
end

local function can_invite_crew(context)
	if context.state.crew >= context.capacity then
		return 0
	end
	if context.shuttle_request_locked then
		return 0
	end
	return 1
end

---@param context table
---@return table
function M.build_state(context)
	local invite_cost = context.get_invite_cost()
	local alert_text, alert_good = get_status_payload(context)
	local action_state = get_selected_hud_action_state(context)
	local build_costs = get_hud_build_costs(context)
	local can_invite = can_invite_crew(context)
	local mission_data = mission_presenter.get_data({
		mission = context.mission,
		counts = context.counts,
		capacity = context.capacity,
		crew = context.state.crew,
		total_exported = context.state.total_exported,
		invite_cost = invite_cost,
		resources = context.state.resources,
		pending_invite = context.state.pending_invite,
		pending_trade = context.state.pending_trade,
	})

	return {
		credits = context.state.resources.credits,
		power = context.state.resources.power,
		power_max = context.caps.power,
		oxygen = context.state.resources.oxygen,
		oxygen_max = context.caps.oxygen,
		food = context.state.resources.food,
		food_max = context.caps.food,
		waste = context.state.resources.waste,
		waste_max = context.caps.waste,
		minerals = context.state.resources.minerals,
		minerals_max = context.caps.minerals,
		intelligence = context.state.resources.intelligence,
		crew = context.state.crew,
		capacity = context.capacity,
		stability = context.state.stability,
		stability_max = catalog.MAX_STABILITY,
		day = context.state.day,
		clock_text = stringx.format_clock_from_time(context.visual_time, catalog.DAY_LENGTH, catalog.HOURS_PER_DAY),
		alert = alert_text,
		alert_good = alert_good and 1 or 0,
		invite_pending = context.state.pending_invite and 1 or 0,
		invite_timer = context.state.invite_timer,
		invite_cost = invite_cost,
		repair_visible = action_state.repair_visible,
		can_repair = action_state.can_repair,
		repair_cost = action_state.repair_cost,
		trade_visible = action_state.trade_visible,
		trade_ready = action_state.trade_ready,
		habitat_cost = build_costs.habitat,
		solar_cost = build_costs.solar,
		wind_cost = build_costs.wind,
		oxygen_cost = build_costs.oxygen,
		farm_cost = build_costs.farm,
		recycler_cost = build_costs.recycler,
		mine_cost = build_costs.mine,
		landing_pad_cost = build_costs.landing_pad,
		can_invite = can_invite,
		trade_pending = context.state.pending_trade and 1 or 0,
		trade_cost = catalog.MANUAL_TRADE_REQUEST_COST,
		shadows_enabled = context.options_shadows and 1 or 0,
		fxaa_enabled = context.options_fxaa and 1 or 0,
		music_enabled = context.options_music and 1 or 0,
		time_scale = context.time_scale,
		wind_active = context.state.effective_wind_strength > 0.05 and 1 or 0,
		wind_strength = context.state.effective_wind_strength,
		intelligence_goal = get_intelligence_goal(context),
		mission_line = mission_data.goal_line,
	}
end

---@param build_mode string|nil
---@return table
function M.build_mode(build_mode)
	return {
		build = build_mode or "",
	}
end

---@param context table
---@return table
function M.game_over(context)
	return {
		enabled = context.state.game_over and 1 or 0,
		day = context.state.day,
		total_exported = math.floor(context.state.total_exported + 0.5),
		max_crew = context.state.max_crew,
	}
end

---@param pending_event table|nil
---@param event_prompt table|nil
---@return table
function M.event_popup(pending_event, event_prompt)
	if not pending_event or not pending_event.id then
		return {
			enabled = 0,
			title = "",
			body = "",
			option_a = "",
			option_b = "",
			has_option_b = 0,
		}
	end

	local prompt = event_prompt or {}
	local options = prompt.options or {}
	return {
		enabled = 1,
		title = prompt.title or "Event",
		body = prompt.body or "",
		option_a = options[1] and options[1].label or "Acknowledge",
		option_b = options[2] and options[2].label or "",
		has_option_b = options[2] and 1 or 0,
	}
end

return M
