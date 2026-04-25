local catalog = require("main.game.catalog")
local grid = require("main.game.grid")
local mathx = require("main.app.mathx")
local messages = require("main.app.messages")

local M = {}

local SCHEMA_VERSION = 1
local DEFAULT_BUILDING_FOOTPRINT = {
	{ x = 0, y = 0 },
}

local STATE_SCALAR_SAVE_KEYS = {
	"crew",
	"day",
	"time_of_day",
	"total_time",
	"stability",
	"build_mode",
	"pending_invite",
	"invite_arrived",
	"invite_timer",
	"invite_purchase_count",
	"pending_trade",
	"trade_payload_minerals",
	"trade_payload_credits",
	"storm_timer",
	"wind_initialized",
	"wind_active",
	"wind_timer",
	"wind_strength",
	"effective_wind_strength",
	"solar_modifier",
	"solar_modifier_timer",
	"wind_modifier",
	"wind_modifier_timer",
	"survival_death_progress",
	"survival_death_cooldown",
	"casualties",
	"events_day",
	"events_today",
	"event_next_allowed_time",
	"notice",
	"notice_timer",
	"machine_power_ratio",
	"machine_powered",
	"last_export",
	"total_exported",
	"max_crew",
	"game_over",
	"alert",
}

local function copy_resources(resources)
	return {
		credits = resources.credits,
		power = resources.power,
		oxygen = resources.oxygen,
		food = resources.food,
		waste = resources.waste,
		minerals = resources.minerals,
		intelligence = resources.intelligence,
	}
end

local function copy_event_queue(event_queue)
	local copy = {}
	if type(event_queue) ~= "table" then
		return copy
	end

	for _, entry in ipairs(event_queue) do
		if type(entry) == "table" and type(entry.id) == "string" then
			local copied_entry = {
				id = entry.id,
			}
			if type(entry.trigger_time) == "number" then
				copied_entry.trigger_time = entry.trigger_time
			end
			if type(entry.reason) == "string" then
				copied_entry.reason = entry.reason
			end
			table.insert(copy, copied_entry)
		end
	end

	return copy
end

local function copy_number_table(values)
	local copy = {}
	if type(values) ~= "table" then
		return copy
	end

	for key, value in pairs(values) do
		if type(key) == "string" and type(value) == "number" then
			copy[key] = value
		end
	end

	return copy
end

local function get_building_footprint(definition)
	if definition and definition.footprint and #definition.footprint > 0 then
		return definition.footprint
	end
	return DEFAULT_BUILDING_FOOTPRINT
end

local function can_restore_building(state, x, y, build_key)
	local definition = catalog.BUILDINGS[build_key]
	if not definition then
		return false
	end

	for _, offset in ipairs(get_building_footprint(definition)) do
		local cell = grid.get_cell(state.grid, x + (offset.x or 0), y + (offset.y or 0))
		if not cell or cell.building then
			return false
		end
	end

	return true
end

local function is_starting_building(x, y, build_key)
	for _, entry in ipairs(catalog.STARTING_BUILDINGS) do
		if entry.x == x and entry.y == y and entry.key == build_key then
			return true
		end
	end
	return false
end

local function collect_anchor_buildings(state, get_building_integrity)
	local buildings = {}
	grid.each_cell(state.grid, function(cell)
		if cell.building and cell.building.is_anchor then
			table.insert(buildings, {
				x = cell.x,
				y = cell.y,
				key = cell.building.key,
				variant = cell.building.variant,
				purchased = cell.building.purchased and true or false,
				integrity = get_building_integrity(cell.building),
			})
		end
	end)

	table.sort(buildings, function(a, b)
		if a.y == b.y then
			return a.x < b.x
		end
		return a.y < b.y
	end)

	return buildings
end

local function apply_saved_resources(resources, saved_resources)
	if type(saved_resources) ~= "table" then
		return
	end

	for key, value in pairs(saved_resources) do
		if resources[key] ~= nil and type(value) == "number" then
			resources[key] = value
		end
	end
end

M.SCHEMA_VERSION = SCHEMA_VERSION

---@param snapshot table|nil
---@return boolean
function M.is_compatible(snapshot)
	if type(snapshot) ~= "table" then
		return false
	end

	if snapshot.schema_version == nil then
		return true
	end

	return snapshot.schema_version == SCHEMA_VERSION
end

---@param state table
---@return table
function M.capture_state(state)
	local selected = state.selected_cell
	local pending_event = nil
	if state.pending_event and state.pending_event.id then
		pending_event = { id = state.pending_event.id }
		if type(state.pending_event.reason) == "string" then
			pending_event.reason = state.pending_event.reason
		end
	end

	local state_snapshot = {
		resources = copy_resources(state.resources),
		selected_cell_x = selected and selected.x or nil,
		selected_cell_y = selected and selected.y or nil,
		event_queue = copy_event_queue(state.event_queue),
		urgent_events = copy_event_queue(state.urgent_events),
		pending_event = pending_event,
	}

	for _, key in ipairs(STATE_SCALAR_SAVE_KEYS) do
		state_snapshot[key] = state[key]
	end

	return state_snapshot
end

---@param self table
---@param config table
---@return table|nil
function M.capture_controller(self, config)
	if not self.state then
		return nil
	end

	local camera_focus = self.camera_focus or catalog.CAMERA_LOOK_AT
	return {
		schema_version = SCHEMA_VERSION,
		state = M.capture_state(self.state),
		buildings = collect_anchor_buildings(self.state, config.get_building_integrity),
		variant_counters = copy_number_table(self.variant_counters),
		mission_index = self.mission_index,
		mission_notice = self.mission_notice,
		mission_notice_timer = self.mission_notice_timer,
		step_accumulator = self.step_accumulator,
		next_auto_trade_day = self.next_auto_trade_day,
		auto_trade_empty_visit = self.auto_trade_empty_visit and true or false,
		pending_evacuation_crew = self.pending_evacuation_crew or 0,
		wind_gust_timer = self.wind_gust_timer,
		options = {
			shadows = self.options_shadows and true or false,
			fxaa = self.options_fxaa and true or false,
			music = self.options_music and true or false,
		},
		time_scale = self.time_scale,
		camera = {
			focus_x = camera_focus.x,
			focus_y = camera_focus.y,
			focus_z = camera_focus.z,
			target_yaw = self.camera_target_yaw,
			target_pitch = self.camera_target_pitch,
			target_distance = self.camera_target_distance,
			yaw = self.camera_yaw,
			pitch = self.camera_pitch,
			distance = self.camera_distance,
		},
	}
end

---@param self table
---@param snapshot table|nil
function M.apply_runtime_options(self, snapshot)
	if not M.is_compatible(snapshot) then
		return
	end

	if type(snapshot.options) == "table" then
		if snapshot.options.shadows ~= nil then
			self.options_shadows = snapshot.options.shadows and true or false
		end
		if snapshot.options.fxaa ~= nil then
			self.options_fxaa = snapshot.options.fxaa and true or false
		end
		if snapshot.options.music ~= nil then
			self.options_music = snapshot.options.music and true or false
		end
	end

	if type(snapshot.time_scale) == "number" then
		self.time_scale = mathx.clamp(snapshot.time_scale, catalog.TIME_SPEED_MIN, catalog.TIME_SPEED_MAX)
	end
end

---@param state table
---@param saved_state table|nil
function M.apply_saved_state(state, saved_state)
	if type(saved_state) ~= "table" then
		return
	end

	apply_saved_resources(state.resources, saved_state.resources)

	for _, key in ipairs(STATE_SCALAR_SAVE_KEYS) do
		local value = saved_state[key]
		if value ~= nil then
			state[key] = value
		end
	end

	if state.build_mode and catalog.BUILDINGS[state.build_mode] == nil then
		state.build_mode = nil
	end

	if type(saved_state.selected_cell_x) == "number" and type(saved_state.selected_cell_y) == "number" then
		local x = mathx.round(saved_state.selected_cell_x)
		local y = mathx.round(saved_state.selected_cell_y)
		if grid.get_cell(state.grid, x, y) then
			state.selected_cell = {
				x = x,
				y = y,
			}
		end
	end

	state.event_queue = {}
	for _, entry in ipairs(copy_event_queue(saved_state.event_queue)) do
		if type(entry.trigger_time) == "number" then
			table.insert(state.event_queue, entry)
		end
	end
	state.urgent_events = copy_event_queue(saved_state.urgent_events)
	if type(saved_state.pending_event) == "table" and type(saved_state.pending_event.id) == "string" then
		state.pending_event = { id = saved_state.pending_event.id }
		if type(saved_state.pending_event.reason) == "string" then
			state.pending_event.reason = saved_state.pending_event.reason
		end
	else
		state.pending_event = nil
	end

	state.crew = math.max(0, mathx.round(state.crew))
	state.day = math.max(1, mathx.round(state.day))
	state.time_of_day = mathx.clamp(state.time_of_day, 0.0, catalog.DAY_LENGTH - 0.0001)
	state.event_next_allowed_time = mathx.clamp(state.event_next_allowed_time or 0.0, 0.0, catalog.DAY_LENGTH)
	state.invite_purchase_count = math.max(0, mathx.round(state.invite_purchase_count or 0))
	state.survival_death_progress = mathx.clamp(state.survival_death_progress or 0.0, 0.0, 1.0)
	state.survival_death_cooldown = math.max(0.0, state.survival_death_cooldown or 0.0)
	state.max_crew = math.max(state.max_crew, state.crew)
end

---@param self table
---@param saved_buildings table|nil
---@param config table
function M.restore_saved_buildings(self, saved_buildings, config)
	if type(saved_buildings) ~= "table" then
		return
	end

	for _, entry in ipairs(saved_buildings) do
		if type(entry) == "table" and type(entry.key) == "string" then
			local x = mathx.round(entry.x or 0)
			local y = mathx.round(entry.y or 0)
			local variant = type(entry.variant) == "number" and mathx.round(entry.variant) or nil
			if can_restore_building(self.state, x, y, entry.key) then
				local purchased = entry.purchased
				if purchased == nil then
					purchased = not is_starting_building(x, y, entry.key)
				else
					purchased = purchased and true or false
				end

				config.spawn_building(self, x, y, entry.key, variant, false, purchased)

				local building = config.get_anchor_building(self.state, x, y)
				if building then
					building.integrity = mathx.clamp(entry.integrity or 1.0, 0.0, 1.0)
					building.last_integrity_visual = nil
					if building.url then
						messages.send_to(building.url, messages.SET_INTEGRITY, { value = building.integrity })
					end
				end
			end
		end
	end
end

---@param self table
---@param snapshot table|nil
---@param config table
function M.apply_runtime_snapshot(self, snapshot, config)
	if not snapshot or not M.is_compatible(snapshot) then
		return
	end

	self.variant_counters = copy_number_table(snapshot.variant_counters)
	if type(snapshot.mission_index) == "number" then
		self.mission_index = math.max(1, mathx.round(snapshot.mission_index))
	end
	self.mission_notice = snapshot.mission_notice
	if type(snapshot.mission_notice_timer) == "number" then
		self.mission_notice_timer = math.max(0.0, snapshot.mission_notice_timer)
	end
	if type(snapshot.step_accumulator) == "number" then
		self.step_accumulator = mathx.clamp(snapshot.step_accumulator, 0.0, catalog.SIM_STEP)
	end
	if type(snapshot.next_auto_trade_day) == "number" then
		self.next_auto_trade_day = mathx.round(snapshot.next_auto_trade_day)
	end
	self.auto_trade_empty_visit = snapshot.auto_trade_empty_visit and true or false
	if type(snapshot.pending_evacuation_crew) == "number" then
		self.pending_evacuation_crew = math.max(0, mathx.round(snapshot.pending_evacuation_crew))
	end
	if type(snapshot.wind_gust_timer) == "number" then
		self.wind_gust_timer = math.max(0.0, snapshot.wind_gust_timer)
	end
	if type(snapshot.time_scale) == "number" then
		self.time_scale = mathx.clamp(snapshot.time_scale, catalog.TIME_SPEED_MIN, catalog.TIME_SPEED_MAX)
	end

	if type(snapshot.camera) == "table" then
		local camera = snapshot.camera
		local base_focus = self.camera_focus or catalog.CAMERA_LOOK_AT
		self.camera_focus = vmath.vector3(
			camera.focus_x or base_focus.x,
			camera.focus_y or base_focus.y,
			camera.focus_z or base_focus.z
		)
		self.camera_target_yaw = camera.target_yaw or self.camera_target_yaw
		self.camera_target_pitch = mathx.clamp(camera.target_pitch or self.camera_target_pitch, config.camera_pitch_min, config.camera_pitch_max)
		self.camera_target_distance = mathx.clamp(camera.target_distance or self.camera_target_distance, config.camera_distance_min, config.camera_distance_max)
		self.camera_yaw = camera.yaw or self.camera_target_yaw
		self.camera_pitch = mathx.clamp(camera.pitch or self.camera_target_pitch, config.camera_pitch_min, config.camera_pitch_max)
		self.camera_distance = mathx.clamp(camera.distance or self.camera_target_distance, config.camera_distance_min, config.camera_distance_max)
	end
end

---@param state table
---@return table
function M.rebuild_build_purchase_counts(state)
	local build_purchase_counts = {}
	grid.each_cell(state.grid, function(cell)
		if not cell.building or not cell.building.is_anchor or not cell.building.purchased then
			return
		end

		local definition = catalog.BUILDINGS[cell.building.key]
		if not definition or not definition.cost then
			return
		end

		local current = build_purchase_counts[cell.building.key] or 0
		build_purchase_counts[cell.building.key] = current + 1
	end)

	return build_purchase_counts
end

return M
