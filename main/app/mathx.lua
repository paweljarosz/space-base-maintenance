local defmath = require("defmath.defmath")

local M = {}

M.clamp = defmath.clamp
M.random_range = defmath.rand_range
M.round = defmath.round

---@param a number
---@param b number
---@param t number
---@return number
function M.mix(a, b, t)
	return a + ((b - a) * t)
end

function M.mix_color(a, b, t)
	return vmath.vector4(
		M.mix(a.x, b.x, t),
		M.mix(a.y, b.y, t),
		M.mix(a.z, b.z, t),
		M.mix(a.w, b.w, t)
	)
end

---@param edge0 number
---@param edge1 number
---@param value number
---@return number
function M.smoothstep(edge0, edge1, value)
	if edge0 == edge1 then
		if value <= edge0 then
			return 0.0
		end
		return 1.0
	end

	local t = M.clamp((value - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - (2.0 * t))
end

---@param time_value number
---@param day_length number
---@param hours_per_day number
---@return number
function M.time_to_hours(time_value, day_length, hours_per_day)
	return (time_value / day_length) * hours_per_day
end

---@param hours number
---@param day_length number
---@param hours_per_day number
---@return number
function M.hours_to_time(hours, day_length, hours_per_day)
	return (hours / hours_per_day) * day_length
end

---@param time_value number
---@param day_length number
---@param hours_per_day number
---@param day_start_hour number
---@param day_end_hour number
---@return number
function M.daylight_factor(time_value, day_length, hours_per_day, day_start_hour, day_end_hour)
	local hour = M.time_to_hours(time_value, day_length, hours_per_day)
	if hour <= day_start_hour or hour >= day_end_hour then
		return 0.0
	end

	local day_span = day_end_hour - day_start_hour
	local t = (hour - day_start_hour) / day_span
	return math.sin(t * math.pi)
end

---@param near_z number|nil
---@param far_z number|nil
---@return number, number
function M.sanitize_depth_range(near_z, far_z)
	local near_plane = near_z or 0.1
	local far_plane = far_z or (near_plane + 1000.0)
	if near_plane < 0.0001 then
		near_plane = 0.1
	end
	if far_plane - near_plane < 0.01 then
		far_plane = near_plane + 0.01
	end
	return near_plane, far_plane
end

return M
