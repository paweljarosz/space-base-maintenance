---@class wavedash
local M = {}

local function clamp(value, min_value, max_value)
	if value < min_value then
		return min_value
	end
	if value > max_value then
		return max_value
	end
	return value
end

local function run(code)
	if not html5 then
		return nil
	end

	return html5.run(code)
end

function M.is_available()
	return run("window.WavedashJS ? '1' : '0'") == "1"
end

function M.update_load_progress(fraction)
	local normalized = clamp(tonumber(fraction) or 0.0, 0.0, 1.0)
	run("window.WavedashJS && window.WavedashJS.updateLoadProgressZeroToOne(" .. string.format("%.4f", normalized) .. ")")
end

function M.init()
	run([[
if (window.WavedashJS && typeof window.WavedashJS.init === "function") {
	if (!window.__defold_wavedash_init_promise) {
		window.__defold_wavedash_init_promise = window.WavedashJS.init();
	}
}
]])
end

return M
