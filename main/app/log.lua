local squid = require("squid.squid")

local M = {}

local ROOT_TAG = "app"

local initialized = false
local loggers = {}

local function create_logger(tag)
	local logger = squid.new(tag, true)
	loggers[tag] = logger
	return logger
end

function M.init()
	if initialized then
		return
	end

	squid.init()
	initialized = true
	create_logger(ROOT_TAG):info("Shared app logging initialized.")
end

---@param tag string
---@return table
function M.get(tag)
	if not initialized then
		M.init()
	end

	if loggers[tag] then
		return loggers[tag]
	end

	return create_logger(tag)
end

function M.is_initialized()
	return initialized
end

return M
