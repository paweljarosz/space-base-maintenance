local M = {}

local function quat_from_matrix(matrix)
	local trace = matrix.c0.x + matrix.c1.y + matrix.c2.z
	local quaternion = nil

	if trace > 0.0 then
		local scale = math.sqrt(trace + 1.0) * 2.0
		local inverse_scale = 1.0 / scale
		quaternion = vmath.quat(
			(matrix.c2.y - matrix.c1.z) * inverse_scale,
			(matrix.c0.z - matrix.c2.x) * inverse_scale,
			(matrix.c1.x - matrix.c0.y) * inverse_scale,
			0.25 * scale
		)
	elseif matrix.c0.x > matrix.c1.y and matrix.c0.x > matrix.c2.z then
		local scale = math.sqrt(1.0 + matrix.c0.x - matrix.c1.y - matrix.c2.z) * 2.0
		local inverse_scale = 1.0 / scale
		quaternion = vmath.quat(
			0.25 * scale,
			(matrix.c0.y + matrix.c1.x) * inverse_scale,
			(matrix.c0.z + matrix.c2.x) * inverse_scale,
			(matrix.c2.y - matrix.c1.z) * inverse_scale
		)
	elseif matrix.c1.y > matrix.c2.z then
		local scale = math.sqrt(1.0 + matrix.c1.y - matrix.c0.x - matrix.c2.z) * 2.0
		local inverse_scale = 1.0 / scale
		quaternion = vmath.quat(
			(matrix.c0.y + matrix.c1.x) * inverse_scale,
			0.25 * scale,
			(matrix.c1.z + matrix.c2.y) * inverse_scale,
			(matrix.c0.z - matrix.c2.x) * inverse_scale
		)
	else
		local scale = math.sqrt(1.0 + matrix.c2.z - matrix.c0.x - matrix.c1.y) * 2.0
		local inverse_scale = 1.0 / scale
		quaternion = vmath.quat(
			(matrix.c0.z + matrix.c2.x) * inverse_scale,
			(matrix.c1.z + matrix.c2.y) * inverse_scale,
			0.25 * scale,
			(matrix.c1.x - matrix.c0.y) * inverse_scale
		)
	end

	return quaternion
end

local function quat_to_matrix(quaternion)
	local x = quaternion.x
	local y = quaternion.y
	local z = quaternion.z
	local w = quaternion.w
	local xx = x * x
	local yy = y * y
	local zz = z * z
	local xy = x * y
	local xz = x * z
	local yz = y * z
	local wx = w * x
	local wy = w * y
	local wz = w * z

	local matrix = vmath.matrix4()
	matrix.c0 = vmath.vector4(1.0 - (2.0 * (yy + zz)), 2.0 * (xy + wz), 2.0 * (xz - wy), 0.0)
	matrix.c1 = vmath.vector4(2.0 * (xy - wz), 1.0 - (2.0 * (xx + zz)), 2.0 * (yz + wx), 0.0)
	matrix.c2 = vmath.vector4(2.0 * (xz + wy), 2.0 * (yz - wx), 1.0 - (2.0 * (xx + yy)), 0.0)
	matrix.c3 = vmath.vector4(0.0, 0.0, 0.0, 1.0)
	return matrix
end

local function quat_slerp(t, from_quaternion, to_quaternion)
	local cosine = from_quaternion.x * to_quaternion.x
		+ from_quaternion.y * to_quaternion.y
		+ from_quaternion.z * to_quaternion.z
		+ from_quaternion.w * to_quaternion.w

	if cosine < 0.0 then
		to_quaternion = vmath.quat(-to_quaternion.x, -to_quaternion.y, -to_quaternion.z, -to_quaternion.w)
		cosine = -cosine
	end

	if cosine > 0.9995 then
		local quaternion = vmath.quat(
			from_quaternion.x + (t * (to_quaternion.x - from_quaternion.x)),
			from_quaternion.y + (t * (to_quaternion.y - from_quaternion.y)),
			from_quaternion.z + (t * (to_quaternion.z - from_quaternion.z)),
			from_quaternion.w + (t * (to_quaternion.w - from_quaternion.w))
		)
		local length = math.sqrt(
			(quaternion.x * quaternion.x)
			+ (quaternion.y * quaternion.y)
			+ (quaternion.z * quaternion.z)
			+ (quaternion.w * quaternion.w)
		)
		return vmath.quat(
			quaternion.x / length,
			quaternion.y / length,
			quaternion.z / length,
			quaternion.w / length
		)
	end

	local angle = math.acos(cosine)
	local sine = math.sin(angle)
	local from_weight = math.sin((1.0 - t) * angle) / sine
	local to_weight = math.sin(t * angle) / sine

	return vmath.quat(
		(from_quaternion.x * from_weight) + (to_quaternion.x * to_weight),
		(from_quaternion.y * from_weight) + (to_quaternion.y * to_weight),
		(from_quaternion.z * from_weight) + (to_quaternion.z * to_weight),
		(from_quaternion.w * from_weight) + (to_quaternion.w * to_weight)
	)
end

function M.init(self)
	self.skybox_predicate = render.predicate({ "skybox" })
	self.skybox_rotation_strength = -0.85
	self.skybox_pitch_degrees = -4.0
	self.skybox_offset = vmath.vector4(0.0, 200.0, 0.0, 0.0)
	self.skybox_constants = render.constant_buffer()
end

function M.draw(self, view, projection)
	if not view or not projection then
		return
	end

	local rotation_only_view = vmath.matrix4()
	rotation_only_view.c0 = view.c0
	rotation_only_view.c1 = view.c1
	rotation_only_view.c2 = view.c2
	rotation_only_view.c3 = vmath.vector4(0.0, 0.0, 0.0, 1.0)

	local blended_rotation = quat_slerp(
		self.skybox_rotation_strength,
		vmath.quat(),
		quat_from_matrix(rotation_only_view)
	)
	local tilt_rotation = quat_to_matrix(vmath.quat_rotation_x(math.rad(self.skybox_pitch_degrees)))
	local final_view = quat_to_matrix(blended_rotation) * tilt_rotation

	self.skybox_constants.sky_offset = self.skybox_offset

	render.set_view(final_view)
	render.set_projection(projection)
	render.set_depth_mask(false)
	render.disable_state(graphics.STATE_DEPTH_TEST)
	render.disable_state(graphics.STATE_CULL_FACE)
	render.set_depth_func(graphics.COMPARE_FUNC_LEQUAL)
	render.draw(self.skybox_predicate, { constants = self.skybox_constants })
	render.set_depth_func(graphics.COMPARE_FUNC_LESS)
	render.enable_state(graphics.STATE_DEPTH_TEST)
	render.set_depth_mask(true)
	render.set_view(view)
	render.set_projection(projection)
end

return M
