local dof = require("render.dof")
local mathx = require("main.app.mathx")

local M = {}

local IDENTITY_MATRIX = vmath.matrix4()

local function delete_target(target)
	if target then
		render.delete_render_target(target)
	end
end

local function ensure_targets(self, width, height)
	local scene_width = mathx.round(width)
	local scene_height = mathx.round(height)
	if scene_width <= 0 or scene_height <= 0 then
		return
	end
	if self.dof_scene_rt and self.dof_scene_width == scene_width and self.dof_scene_height == scene_height then
		return
	end

	delete_target(self.dof_scene_rt)
	delete_target(self.dof_depth_rt)
	delete_target(self.dof_prefilter_rt)
	delete_target(self.dof_blur_rt)

	local color_params = {
		format = render.FORMAT_RGBA16F,
		width = scene_width,
		height = scene_height,
		min_filter = render.FILTER_LINEAR,
		mag_filter = render.FILTER_LINEAR,
		u_wrap = render.WRAP_CLAMP_TO_EDGE,
		v_wrap = render.WRAP_CLAMP_TO_EDGE,
	}
	local depth_params = {
		format = render.FORMAT_DEPTH,
		width = scene_width,
		height = scene_height,
		min_filter = render.FILTER_NEAREST,
		mag_filter = render.FILTER_NEAREST,
		u_wrap = render.WRAP_CLAMP_TO_EDGE,
		v_wrap = render.WRAP_CLAMP_TO_EDGE,
	}

	self.dof_scene_rt = render.render_target("dof_scene_buffer", {
		[render.BUFFER_COLOR_BIT] = color_params,
		[render.BUFFER_DEPTH_BIT] = depth_params,
	})

	self.dof_depth_rt = render.render_target("dof_depth_buffer", {
		[render.BUFFER_COLOR_BIT] = {
			format = render.FORMAT_R32F,
			width = scene_width,
			height = scene_height,
			min_filter = render.FILTER_LINEAR,
			mag_filter = render.FILTER_LINEAR,
			u_wrap = render.WRAP_CLAMP_TO_EDGE,
			v_wrap = render.WRAP_CLAMP_TO_EDGE,
		},
		[render.BUFFER_DEPTH_BIT] = depth_params,
	})

	local half_width = math.max(1, math.floor(scene_width * 0.5))
	local half_height = math.max(1, math.floor(scene_height * 0.5))
	local half_color = {
		format = render.FORMAT_RGBA16F,
		width = half_width,
		height = half_height,
		min_filter = render.FILTER_LINEAR,
		mag_filter = render.FILTER_LINEAR,
		u_wrap = render.WRAP_CLAMP_TO_EDGE,
		v_wrap = render.WRAP_CLAMP_TO_EDGE,
	}

	self.dof_prefilter_rt = render.render_target("dof_prefilter_buffer", {
		[render.BUFFER_COLOR_BIT] = half_color,
	})
	self.dof_blur_rt = render.render_target("dof_blur_buffer", {
		[render.BUFFER_COLOR_BIT] = half_color,
	})

	self.dof_scene_width = scene_width
	self.dof_scene_height = scene_height
	self.dof_half_width = half_width
	self.dof_half_height = half_height
end

function M.init(self)
	self.dof_prefilter_cb = render.constant_buffer()
	self.dof_blur_cb = render.constant_buffer()
	self.dof_composite_cb = render.constant_buffer()
	self.dof_predicate = render.predicate({ "postfx" })
end

function M.update_window(self, width, height)
	ensure_targets(self, width, height)
end

function M.update_uniforms(self, near_z, far_z)
	if not self.dof_scene_width then
		return
	end

	local near_plane, far_plane = mathx.sanitize_depth_range(near_z, far_z)
	local uniforms = dof.get_uniforms()
	local half_texel = vmath.vector4(1.0 / self.dof_half_width, 1.0 / self.dof_half_height, self.dof_half_width, self.dof_half_height)
	local full_texel = vmath.vector4(1.0 / self.dof_scene_width, 1.0 / self.dof_scene_height, self.dof_scene_width, self.dof_scene_height)
	local depth_params = vmath.vector4(near_plane, far_plane, 0.0, 0.0)

	self.dof_prefilter_cb.focus_params = uniforms.focus
	self.dof_prefilter_cb.misc_params = uniforms.misc
	self.dof_prefilter_cb.depth_params = depth_params
	self.dof_prefilter_cb.texel_size = full_texel

	self.dof_blur_cb.focus_params = uniforms.focus
	self.dof_blur_cb.blur_params = half_texel

	self.dof_composite_cb.focus_params = uniforms.focus
	self.dof_composite_cb.misc_params = uniforms.misc
	self.dof_composite_cb.depth_params = depth_params
	self.dof_composite_cb.enable_params = vmath.vector4(1.0, 0.0, 0.0, 0.0)
	self.dof_composite_cb.tint_control = uniforms.tint_control
	self.dof_composite_cb.tint_near = uniforms.tint_near
	self.dof_composite_cb.tint_focus = uniforms.tint_focus
	self.dof_composite_cb.tint_far = uniforms.tint_far
end

function M.begin_scene(self, clear_buffers, width, height)
	M.update_window(self, width, height)
	render.set_render_target(self.dof_scene_rt)
	render.set_viewport(0, 0, self.dof_scene_width, self.dof_scene_height)
	render.set_depth_mask(true)
	render.set_stencil_mask(0xff)
	render.clear(clear_buffers)
end

function M.render_depth_pass(self, predicates, options, view, projection)
	render.set_render_target(self.dof_depth_rt)
	render.set_viewport(0, 0, self.dof_scene_width, self.dof_scene_height)
	render.set_view(view)
	render.set_projection(projection)
	render.set_depth_func(graphics.COMPARE_FUNC_LESS)
	render.set_depth_mask(true)
	render.enable_state(graphics.STATE_DEPTH_TEST)
	render.enable_state(graphics.STATE_CULL_FACE)
	render.clear({
		[graphics.BUFFER_TYPE_COLOR0_BIT] = vmath.vector4(1.0, 1.0, 1.0, 1.0),
		[graphics.BUFFER_TYPE_DEPTH_BIT] = 1.0,
	})

	render.enable_material("dof_model_depth")
	render.draw(predicates.model, options)
	render.draw(predicates.model2, options)
	render.draw(predicates.model3, options)
	render.draw(predicates.model_alpha_blend, options)
	render.disable_material()
	render.disable_state(graphics.STATE_CULL_FACE)
	render.disable_state(graphics.STATE_DEPTH_TEST)
	render.set_depth_mask(false)

	render.set_render_target(self.dof_scene_rt)
	render.set_viewport(0, 0, self.dof_scene_width, self.dof_scene_height)
	render.set_view(view)
	render.set_projection(projection)
end

function M.apply(self, width, height, output_target)
	render.disable_state(graphics.STATE_DEPTH_TEST)
	render.disable_state(graphics.STATE_CULL_FACE)
	render.set_depth_mask(false)
	render.set_blend_func(graphics.BLEND_FACTOR_ONE, graphics.BLEND_FACTOR_ZERO)
	render.set_view(IDENTITY_MATRIX)
	render.set_projection(IDENTITY_MATRIX)

	render.set_render_target(self.dof_prefilter_rt)
	render.set_viewport(0, 0, self.dof_half_width, self.dof_half_height)
	render.clear({
		[graphics.BUFFER_TYPE_COLOR0_BIT] = vmath.vector4(0.0, 0.0, 0.0, 0.0),
	})
	render.enable_texture(0, self.dof_scene_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_texture(1, self.dof_depth_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_material("dof_prefilter")
	render.draw(self.dof_predicate, { constants = self.dof_prefilter_cb })
	render.disable_material()
	render.disable_texture(1)
	render.disable_texture(0)

	render.set_render_target(self.dof_blur_rt)
	render.set_viewport(0, 0, self.dof_half_width, self.dof_half_height)
	render.clear({
		[graphics.BUFFER_TYPE_COLOR0_BIT] = vmath.vector4(0.0, 0.0, 0.0, 0.0),
	})
	render.enable_texture(0, self.dof_prefilter_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_material("dof_blur_circular4")
	render.draw(self.dof_predicate, { constants = self.dof_blur_cb })
	render.disable_material()
	render.disable_texture(0)

	render.set_render_target(output_target or render.RENDER_TARGET_DEFAULT)
	render.set_viewport(0, 0, width, height)
	render.enable_texture(0, self.dof_scene_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_texture(1, self.dof_blur_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_texture(2, self.dof_depth_rt, graphics.BUFFER_TYPE_COLOR0_BIT)
	render.enable_material("dof_composite")
	render.draw(self.dof_predicate, { constants = self.dof_composite_cb })
	render.disable_material()
	render.disable_texture(2)
	render.disable_texture(1)
	render.disable_texture(0)

	render.set_blend_func(graphics.BLEND_FACTOR_SRC_ALPHA, graphics.BLEND_FACTOR_ONE_MINUS_SRC_ALPHA)
end

function M.final(self)
	delete_target(self.dof_scene_rt)
	delete_target(self.dof_depth_rt)
	delete_target(self.dof_prefilter_rt)
	delete_target(self.dof_blur_rt)
end

return M
