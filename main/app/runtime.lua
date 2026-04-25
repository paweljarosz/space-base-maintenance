local bus = require("main.app.bus")
local app_log = require("main.app.log")
local messages = require("main.app.messages")

local M = {}

local initialized = false

function M.init()
	if initialized then
		return
	end

	app_log.init()
	bus.init()
	messages.init()
	initialized = true
	app_log.get("app"):info("Shared app runtime initialized.")
end

function M.is_initialized()
	return initialized
end

return M
