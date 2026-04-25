local pigeon = require("pigeon.pigeon")
local app_log = require("main.app.log")

local M = {}

M.URL_MAIN_CONTROLLER = "main:/controller#main"
M.URL_LOADER = "boot:/loader#script"
M.URL_HUD = "boot:/hud#hud"
M.URL_AUDIO = "boot:/audio#script"
M.URL_UI_CONTROLLER = "boot:/ui_controller#script"

M.BOOT_START = hash("boot_start")
M.CANCEL_BUILD = hash("cancel_build")
M.CHOOSE_BUILD = hash("choose_build")
M.EVENT_CHOICE = hash("event_choice")
M.INVITE_CREW = hash("invite_crew")
M.MENU_RESTART = hash("menu_restart")
M.MENU_START = hash("menu_start")
M.OPTIONS_SET_FXAA = hash("options_set_fxaa")
M.OPTIONS_SET_MUSIC = hash("options_set_music")
M.OPTIONS_SET_SHADOWS = hash("options_set_shadows")
M.PLAY_AUDIO = hash("play_audio")
M.REPAIR_SELECTED = hash("repair_selected")
M.REQUEST_TRADE = hash("request_trade")
M.RESTART_GAME = hash("restart_game")
M.SET_BUILD_MODE = hash("set_build_mode")
M.SET_EVENT_POPUP = hash("set_event_popup")
M.SET_GAME_OVER = hash("set_game_over")
M.SET_HUD_STATE = hash("set_hud_state")
M.SET_INTEGRITY = hash("set_integrity")
M.SET_PREVIEW_STATE = hash("set_preview_state")
M.SET_SELECTED = hash("set_selected")
M.SET_SELECTION = hash("set_selection")
M.SET_TIME_PROXY = hash("set_time_proxy")
M.SET_TIME_SCALE = hash("set_time_scale")
M.SET_UI_PAUSE = hash("set_ui_pause")
M.SET_WIND_ACTIVE = hash("set_wind_active")
M.SHUTTLE_DOCKED = hash("shuttle_docked")
M.SHUTTLE_FINISHED = hash("shuttle_finished")
M.WIND_GUST_FINISHED = hash("wind_gust_finished")

local LETTERS = {
	boot_start = {
		id = M.BOOT_START,
	},
	cancel_build = {
		id = M.CANCEL_BUILD,
	},
	choose_build = {
		id = M.CHOOSE_BUILD,
		data = {
			build = "string",
		},
	},
	event_choice = {
		id = M.EVENT_CHOICE,
		data = {
			option = "number",
		},
	},
	invite_crew = {
		id = M.INVITE_CREW,
	},
	menu_restart = {
		id = M.MENU_RESTART,
	},
	menu_start = {
		id = M.MENU_START,
	},
	options_set_fxaa = {
		id = M.OPTIONS_SET_FXAA,
		data = {
			enabled = "number",
		},
	},
	options_set_music = {
		id = M.OPTIONS_SET_MUSIC,
		data = {
			enabled = "number",
		},
	},
	options_set_shadows = {
		id = M.OPTIONS_SET_SHADOWS,
		data = {
			enabled = "number",
		},
	},
	play_audio = {
		id = M.PLAY_AUDIO,
		data = {
			cue = "string",
		},
	},
	repair_selected = {
		id = M.REPAIR_SELECTED,
	},
	request_trade = {
		id = M.REQUEST_TRADE,
	},
	restart_game = {
		id = M.RESTART_GAME,
	},
	set_build_mode = {
		id = M.SET_BUILD_MODE,
		data = {
			build = "string",
		},
	},
	set_event_popup = {
		id = M.SET_EVENT_POPUP,
		data = {
			enabled = "number",
			title = "string",
			body = "string",
			option_a = "string",
			option_b = "string",
			has_option_b = "number",
		},
	},
	set_game_over = {
		id = M.SET_GAME_OVER,
		data = {
			enabled = "number",
			day = "number",
			total_exported = "number",
			max_crew = "number",
		},
	},
	set_hud_state = {
		id = M.SET_HUD_STATE,
		data = {
			credits = "number",
			power = "number",
			power_max = "number",
			oxygen = "number",
			oxygen_max = "number",
			food = "number",
			food_max = "number",
			waste = "number",
			waste_max = "number",
			minerals = "number",
			minerals_max = "number",
			intelligence = "number",
			crew = "number",
			capacity = "number",
			stability = "number",
			stability_max = "number",
			day = "number",
			clock_text = "string",
			alert = "string",
			alert_good = "number",
			invite_pending = "number",
			invite_timer = "number",
			invite_cost = "number",
			repair_visible = "number",
			can_repair = "number",
			repair_cost = "number",
			trade_visible = "number",
			trade_ready = "number",
			habitat_cost = "number",
			solar_cost = "number",
			wind_cost = "number",
			oxygen_cost = "number",
			farm_cost = "number",
			recycler_cost = "number",
			mine_cost = "number",
			landing_pad_cost = "number",
			can_invite = "number",
			trade_pending = "number",
			trade_cost = "number",
			shadows_enabled = "number",
			fxaa_enabled = "number",
			music_enabled = "number",
			time_scale = "number",
			wind_active = "number",
			wind_strength = "number",
			intelligence_goal = "number",
			mission_line = "string",
		},
	},
	set_integrity = {
		id = M.SET_INTEGRITY,
		data = {
			value = "number",
		},
	},
	set_preview_state = {
		id = M.SET_PREVIEW_STATE,
		data = {
			visible = "number",
			can_place = "number",
		},
	},
	set_selected = {
		id = M.SET_SELECTED,
		data = {
			selected = "boolean",
		},
	},
	set_selection = {
		id = M.SET_SELECTION,
		data = {
			title = "string",
			body = "string",
		},
	},
	set_time_proxy = {
		id = M.SET_TIME_PROXY,
		data = {
			scale = "number",
		},
	},
	set_time_scale = {
		id = M.SET_TIME_SCALE,
		data = {
			scale = "number",
		},
	},
	set_ui_pause = {
		id = M.SET_UI_PAUSE,
		data = {
			paused = "number",
		},
	},
	set_wind_active = {
		id = M.SET_WIND_ACTIVE,
		data = {
			active = "boolean",
		},
	},
	shuttle_docked = {
		id = M.SHUTTLE_DOCKED,
		data = {
			mission = "hash",
		},
	},
	shuttle_finished = {
		id = M.SHUTTLE_FINISHED,
	},
	wind_gust_finished = {
		id = M.WIND_GUST_FINISHED,
	},
}

M.LETTERS = LETTERS

local initialized = false

local function count_letters()
	local total = 0
	for _ in pairs(LETTERS) do
		total = total + 1
	end
	return total
end

function M.init()
	if initialized then
		return
	end

	local logger = app_log.get("messages")
	pigeon.set_dependency_module_log(app_log.get("pigeon"))
	pigeon.define_batch(LETTERS)
	initialized = true
	logger:info("Registered custom message contracts.", {
		count = count_letters(),
	})
end

---@param url userdata|string|hash
---@param message_id hash|string|userdata
---@param message table|nil
---@return boolean
function M.send_to(url, message_id, message)
	M.init()
	local result = pigeon.send_to(url, message_id, message)
	if not result then
		app_log.get("messages"):warn("Failed to send validated message.", {
			target = tostring(url),
			message_id = tostring(message_id),
		})
	end
	return result
end

return M
