local app_log = require("main.app.log")
local catalog = require("main.game.catalog")
local grid = require("main.game.grid")
local mathx = require("main.app.mathx")

local M = {}

local SHUTTLE_FACTORY = "#crew_shuttle_factory"

local function get_logger()
	return app_log.get("shuttle")
end

local function get_over_capacity_crew(self, config)
	local counts = config.get_counts(self.state)
	local capacity = config.get_capacity(counts)
	local displaced = math.max(0, self.state.crew - capacity)
	return displaced, capacity
end

local function queue_habitat_evacuation(self, config, displaced)
	if displaced <= 0 then
		return
	end

	self.pending_evacuation_crew = (self.pending_evacuation_crew or 0) + displaced
	self.state.stability = mathx.clamp(self.state.stability - (displaced * 4.0), 0.0, catalog.MAX_STABILITY)
	config.set_temporary_notice(self, string.format("Habitat loss: %d crew awaiting evacuation.", displaced), 5.0)
	self.hud_dirty = true
end

local function get_crew_dock_position()
	return grid.cell_to_world(catalog.CREW_DOCK_CELL_X, catalog.CREW_DOCK_CELL_Y)
end

local function get_trade_pad_positions(self, config)
	local pads = {}
	grid.each_cell(self.state.grid, function(cell)
		if cell.building and cell.building.is_anchor and cell.building.key == "landing_pad" then
			local integrity = config.get_building_integrity(cell.building)
			if integrity > 0.0 then
				table.insert(pads, grid.cell_to_world(cell.x, cell.y))
			end
		end
	end)
	return pads
end

local function pick_trade_pad_position(self, config)
	local pads = get_trade_pad_positions(self, config)
	if #pads <= 0 then
		return nil
	end
	return pads[math.random(1, #pads)]
end

---@param self table
function M.destroy(self)
	if not self.shuttle_url then
		return
	end

	get_logger():debug("Shuttle destroyed before normal completion.")
	pcall(go.delete, self.shuttle_url)
	self.shuttle_url = nil
end

---@param self table
---@return boolean
function M.has_active(self)
	return self.shuttle_url ~= nil
end

---@param self table
---@return boolean
function M.has_request_lock(self)
	return M.has_active(self)
		or self.state.pending_invite
		or self.state.pending_trade
		or (self.pending_evacuation_crew or 0) > 0
end

---@param self table
---@param config table
function M.ensure_evacuation_for_overcapacity(self, config)
	local displaced = get_over_capacity_crew(self, config)
	local queued = math.max(0, mathx.round(self.pending_evacuation_crew or 0))

	if displaced <= 0 then
		if queued > 0 then
			self.pending_evacuation_crew = 0
			self.hud_dirty = true
		end
		return
	end

	if queued > displaced then
		self.pending_evacuation_crew = displaced
		queued = displaced
		self.hud_dirty = true
	end

	local missing = displaced - queued
	if missing > 0 then
		queue_habitat_evacuation(self, config, missing)
	end
end

---@param self table
---@param config table
---@return number
function M.resolve_evacuation_transfer(self, config)
	local pending = math.max(0, mathx.round(self.pending_evacuation_crew or 0))
	if pending <= 0 then
		return 0
	end

	local displaced = get_over_capacity_crew(self, config)
	if displaced <= 0 then
		self.pending_evacuation_crew = 0
		self.hud_dirty = true
		return 0
	end

	local removed = math.min(pending, displaced, self.state.crew)
	if removed <= 0 then
		self.pending_evacuation_crew = 0
		self.hud_dirty = true
		return 0
	end

	self.state.crew = math.max(0, self.state.crew - removed)
	self.pending_evacuation_crew = math.max(0, pending - removed)
	M.ensure_evacuation_for_overcapacity(self, config)
	if removed > 0 then
		config.set_temporary_notice(self, string.format("%d crew evacuated after habitat collapse.", removed), 5.0)
		self.hud_dirty = true
	end
	return removed
end

---@param self table
---@param config table
---@param mission hash|string|nil
---@param explicit_pad_position table|nil
---@return boolean
function M.spawn(self, config, mission, explicit_pad_position)
	local pad_position = explicit_pad_position
	if not pad_position then
		if mission == config.trade_mission then
			pad_position = pick_trade_pad_position(self, config)
		else
			pad_position = get_crew_dock_position()
		end
	end
	if not pad_position then
		return false
	end

	M.destroy(self)
	self.shuttle_url = factory.create(SHUTTLE_FACTORY, pad_position, nil, {
		mission = mission or config.crew_mission,
		dock_x = pad_position.x,
		dock_y = pad_position.y,
		dock_z = pad_position.z,
		approach_time = catalog.SHUTTLE_APPROACH_TIME,
		touchdown_time = catalog.SHUTTLE_TOUCHDOWN_TIME,
		hold_time = catalog.SHUTTLE_HOLD_TIME,
		depart_time = catalog.SHUTTLE_DEPART_TIME,
	})
	get_logger():info("Shuttle spawned.", {
		mission = mission and tostring(mission) or "unknown",
		x = pad_position.x,
		y = pad_position.y,
		z = pad_position.z,
	})
	return true
end

---@param self table
---@param config table
---@return boolean
function M.try_start_evacuation(self, config)
	if (self.pending_evacuation_crew or 0) <= 0 then
		return false
	end
	if M.has_active(self) or self.state.pending_trade or self.state.pending_invite then
		return false
	end

	return M.spawn(self, config, config.evac_mission)
end

---@param self table
function M.schedule_next_auto_trade(self)
	self.next_auto_trade_day = self.state.day + math.random(catalog.AUTO_TRADE_MIN_DAYS, catalog.AUTO_TRADE_MAX_DAYS)
end

---@param self table
---@param config table
function M.update_auto_trade(self, config)
	if self.state.game_over then
		return
	end
	if self.next_auto_trade_day == nil or self.state.day < self.next_auto_trade_day then
		return
	end
	if M.has_request_lock(self) then
		return
	end

	local pad_position = pick_trade_pad_position(self, config)
	if not pad_position then
		self.next_auto_trade_day = self.state.day + 1
		return
	end

	self.auto_trade_empty_visit = false
	local success, reason = config.request_trade(self.state)
	if success then
		M.spawn(self, config, config.trade_mission, pad_position)
	elseif reason and string.find(reason, "Need at least", 1, true) then
		self.auto_trade_empty_visit = true
		M.spawn(self, config, config.trade_mission, pad_position)
	else
		config.set_temporary_notice(self, reason or "Automatic trade request failed.", 4.0)
	end

	M.schedule_next_auto_trade(self)
	self.hud_dirty = true
end

---@param self table
---@param config table
function M.handle_finished(self, config)
	self.shuttle_url = nil
	get_logger():debug("Shuttle finished.")
	if self.state.pending_trade and config.complete_trade(self.state) then
		self.hud_dirty = true
	end
	if self.auto_trade_empty_visit then
		self.auto_trade_empty_visit = false
		config.set_temporary_notice(self, "Trader shuttle found no minerals and departed.", 4.0)
		self.hud_dirty = true
	end
	if M.try_start_evacuation(self, config) then
		self.hud_dirty = true
	end
end

---@param self table
---@param config table
---@param message table
function M.handle_docked(self, config, message)
	config.play_audio_cue(config.cue_shuttle_landing)
	get_logger():info("Shuttle docked.", {
		mission = message.mission and tostring(message.mission) or "unknown",
	})
	if message.mission == config.trade_mission then
		if config.complete_trade(self.state) then
			self.hud_dirty = true
		end
		return
	end
	if message.mission == config.evac_mission then
		M.resolve_evacuation_transfer(self, config)
		self.hud_dirty = true
	end
end

return M
