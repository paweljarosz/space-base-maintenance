local messages = require("main.app.messages")

local M = {}

M.MSG_PLAY_AUDIO = messages.PLAY_AUDIO
M.MSG_OPTIONS_SET_MUSIC = messages.OPTIONS_SET_MUSIC
M.URL = messages.URL_AUDIO

M.CUE_UI_CLICK = "ui_click"
M.CUE_UI_TOGGLE = "ui_toggle"
M.CUE_UI_BACK = "ui_back"
M.CUE_UI_CONFIRM = "ui_confirm"
M.CUE_UI_SELECT = "ui_select"
M.CUE_UI_QUESTION = "ui_question"
M.CUE_UI_ERROR = "ui_error"
M.CUE_BUILD_PLACE = "build_place"
M.CUE_REPAIR = "repair"
M.CUE_SHUTTLE_LANDING = "shuttle_landing"
M.CUE_WIND_LOOP_START = "wind_loop_start"
M.CUE_WIND_LOOP_STOP = "wind_loop_stop"
M.CUE_COLLAPSE = "collapse"

function M.play(cue)
	messages.send_to(M.URL, M.MSG_PLAY_AUDIO, { cue = cue })
end

function M.set_music_enabled(enabled)
	messages.send_to(M.URL, M.MSG_OPTIONS_SET_MUSIC, {
		enabled = enabled and 1 or 0,
	})
end

return M
