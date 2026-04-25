local app_bus = require("main.app.bus")
local app_log = require("main.app.log")
local app_runtime = require("main.app.runtime")
local saver = require("saver.saver")

local M = {}

local SAVE_VERSION = 1
local SAVE_STATE_KEY = "space_base_progress"
local saver_initialized = false
local saver_state = {
	version = SAVE_VERSION,
	payload = nil,
}

local function get_logger()
	app_runtime.init()
	return app_log.get("save")
end

local function ensure_saver_initialized()
	if saver_initialized then
		return
	end

	saver.init()
	saver.bind_save_state(SAVE_STATE_KEY, saver_state)
	saver_initialized = true
end

function M.save(payload)
	if not payload then
		return false
	end

	local logger = get_logger()
	app_bus.emit(app_bus.EVENT_SAVE_REQUESTED, {
		key = SAVE_STATE_KEY,
		action = "save",
	})
	ensure_saver_initialized()
	saver_state.version = SAVE_VERSION
	saver_state.payload = payload
	saver.save_game_state()
	logger:trace("Saved game snapshot.", { key = SAVE_STATE_KEY })
	app_bus.emit(app_bus.EVENT_SAVE_FINISHED, {
		key = SAVE_STATE_KEY,
		action = "save",
		success = true,
	})
	return true
end

function M.load()
	local logger = get_logger()
	ensure_saver_initialized()
	if saver_state.version == SAVE_VERSION and type(saver_state.payload) == "table" then
		logger:debug("Loaded game snapshot.", {
			key = SAVE_STATE_KEY,
			has_payload = true,
		})
		app_bus.emit(app_bus.EVENT_LOAD_FINISHED, {
			key = SAVE_STATE_KEY,
			has_payload = true,
		})
		return saver_state.payload
	end

	logger:debug("No compatible saved game snapshot found.", {
		key = SAVE_STATE_KEY,
		has_payload = false,
	})
	app_bus.emit(app_bus.EVENT_LOAD_FINISHED, {
		key = SAVE_STATE_KEY,
		has_payload = false,
	})
	return nil
end

function M.clear()
	local logger = get_logger()
	app_bus.emit(app_bus.EVENT_SAVE_REQUESTED, {
		key = SAVE_STATE_KEY,
		action = "clear",
	})
	ensure_saver_initialized()
	saver_state.version = SAVE_VERSION
	saver_state.payload = nil
	saver.save_game_state()
	logger:debug("Cleared saved game snapshot.", { key = SAVE_STATE_KEY })
	app_bus.emit(app_bus.EVENT_SAVE_FINISHED, {
		key = SAVE_STATE_KEY,
		action = "clear",
		success = true,
	})
	return true
end

return M
