local defstring = require("defstring.defstring")
local mathx = require("main.app.mathx")

local M = {}

M.join = defstring.join
M.pad_zero = defstring.pad_zero
M.trim = defstring.trim

---@param parts table
---@param text string|nil
function M.append_if_text(parts, text)
	if text and not defstring.is_empty(text) then
		table.insert(parts, text)
	end
end

---@param lines string[]
---@return string
function M.join_lines(lines)
	return defstring.join(lines, "\n")
end

---@param total_minutes number
---@return string
function M.format_clock_from_minutes(total_minutes)
	local hour = math.floor(total_minutes / 60)
	local minute = total_minutes % 60
	return M.pad_zero(tostring(hour), 2) .. ":" .. M.pad_zero(tostring(minute), 2)
end

---@param time_value number
---@param day_length number
---@param hours_per_day number
---@return string
function M.format_clock_from_time(time_value, day_length, hours_per_day)
	local total_minutes = math.floor((time_value / day_length) * hours_per_day * 60.0)
	local day_minutes = hours_per_day * 60
	total_minutes = math.max(0, math.min(total_minutes, day_minutes - 1))
	return M.format_clock_from_minutes(total_minutes)
end

---@param delta number
---@return string
function M.format_delta_amount(delta)
	local absolute = math.abs(delta)
	if absolute >= 10.0 then
		return string.format("%d", mathx.round(absolute))
	end
	if absolute >= 1.0 then
		return string.format("%.1f", absolute)
	end
	return string.format("%.2f", absolute)
end

return M
