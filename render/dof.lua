local M = {}
local catalog = require("main.game.catalog")

M.focus_distance = catalog.DOF_FOCUS_DISTANCE or 18.0
M.focus_range = catalog.DOF_FOCUS_RANGE or 14.0
M.max_blur = catalog.DOF_MAX_BLUR or 0.85
M.near_strength = catalog.DOF_NEAR_STRENGTH or 1.2
M.far_strength = catalog.DOF_FAR_STRENGTH or 1.6
M.tint_intensity = 0.0
M.tint_enabled = false
M.tint_near_color = vmath.vector3(1.0, 0.2, 0.2)
M.tint_focus_color = vmath.vector3(0.2, 1.0, 0.2)
M.tint_far_color = vmath.vector3(0.2, 0.4, 1.0)

function M.get_uniforms()
	return {
		focus = vmath.vector4(M.focus_distance, M.focus_range, M.max_blur, M.near_strength),
		misc = vmath.vector4(M.far_strength, 0.0, 0.0, 0.0),
		tint_control = vmath.vector4(M.tint_intensity, M.tint_enabled and 1.0 or 0.0, 0.0, 0.0),
		tint_near = vmath.vector4(M.tint_near_color.x, M.tint_near_color.y, M.tint_near_color.z, 0.0),
		tint_focus = vmath.vector4(M.tint_focus_color.x, M.tint_focus_color.y, M.tint_focus_color.z, 0.0),
		tint_far = vmath.vector4(M.tint_far_color.x, M.tint_far_color.y, M.tint_far_color.z, 0.0),
	}
end

return M
