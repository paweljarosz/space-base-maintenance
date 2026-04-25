local app_log = require("main.app.log")
local save_file = require("main.game.save")
local snapshot = require("main.persistence.snapshot")

local M = {}

local function get_logger()
	return app_log.get("persistence")
end

local function restore_pending_shuttles(self, config)
	if self.state.pending_trade then
		local spawned = config.spawn_shuttle(self, config.trade_mission)
		if not spawned then
			config.complete_trade(self.state)
		end
		return
	end

	if self.state.pending_invite then
		local spawned = config.spawn_shuttle(self, config.crew_mission)
		if not spawned then
			self.state.pending_invite = false
			self.state.invite_arrived = false
			self.state.invite_timer = 0.0
		end
		return
	end

	if (self.pending_evacuation_crew or 0) > 0 then
		config.try_start_evacuation_shuttle(self)
	end
end

---@return table|nil
function M.load_snapshot()
	local loaded_snapshot = save_file.load()
	if snapshot.is_compatible(loaded_snapshot) then
		if loaded_snapshot then
			get_logger():debug("Loaded compatible runtime snapshot.")
		end
		return loaded_snapshot
	end

	if loaded_snapshot then
		get_logger():warn("Ignored incompatible runtime snapshot.")
	end
	return nil
end

---@param self table
---@param loaded_snapshot table|nil
function M.apply_runtime_options(self, loaded_snapshot)
	snapshot.apply_runtime_options(self, loaded_snapshot)
end

---@param self table
---@param config table
---@return boolean
function M.save_progress(self, config)
	local save_snapshot = snapshot.capture_controller(self, config)
	if not save_snapshot then
		get_logger():warn("Skipped progress save because runtime state is missing.")
		return false
	end

	local ok = save_file.save(save_snapshot)
	if ok then
		self.save_timer = config.autosave_interval
		get_logger():trace("Persisted runtime snapshot.")
	else
		get_logger():warn("Failed to persist runtime snapshot.")
	end
	return ok
end

---@param self table
---@param loaded_snapshot table|nil
---@param config table
function M.setup_run(self, loaded_snapshot, config)
	self.state = config.create_state()
	self.step_accumulator = 0.0
	self.game_over_reported = false
	self.variant_counters = {}
	self.build_purchase_counts = {}
	self.shuttle_url = nil
	self.pending_evacuation_crew = 0
	self.auto_trade_empty_visit = false
	self.next_auto_trade_day = nil
	self.wind_active_sent = nil
	self.mission_index = 1
	self.mission_notice = nil
	self.mission_notice_timer = 0.0
	config.reset_wind_gust_timer(self)
	config.destroy_preview(self)

	if loaded_snapshot and loaded_snapshot.state then
		snapshot.apply_saved_state(self.state, loaded_snapshot.state)
	end

	config.spawn_tiles(self)
	if loaded_snapshot and type(loaded_snapshot.buildings) == "table" then
		snapshot.restore_saved_buildings(self, loaded_snapshot.buildings, config)
	else
		config.spawn_starting_buildings(self)
	end

	if loaded_snapshot then
		snapshot.apply_runtime_snapshot(self, loaded_snapshot, config)
		config.ensure_evacuation_for_overcapacity(self)
		restore_pending_shuttles(self, config)
	else
		local first_mission = config.get_current_mission(self)
		local mission_title = first_mission and first_mission.title or "Begin"
		config.set_mission_notice(self, string.format("Mission 1: %s.", mission_title))
	end

	self.build_purchase_counts = snapshot.rebuild_build_purchase_counts(self.state)
	config.ensure_evacuation_for_overcapacity(self)
	config.try_start_evacuation_shuttle(self)

	if self.next_auto_trade_day == nil then
		config.schedule_next_auto_trade(self)
	end

	config.update_wind_buildings(self, true)
	local selected_cell = self.state.selected_cell
	if selected_cell and selected_cell.x and selected_cell.y then
		config.update_selection(self, selected_cell.x, selected_cell.y)
	else
		config.update_selection(self, nil, nil)
	end

	self.hud_dirty = true
	self.save_timer = config.autosave_interval
	get_logger():info("Run state prepared.", {
		restored = loaded_snapshot and true or false,
	})
	M.save_progress(self, config)
end

return M
