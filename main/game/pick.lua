local M = {}

local function ray_to_plane(camera_position, near_world, plane_y)
	local direction = near_world - camera_position
	if math.abs(direction.y) < 0.0001 then
		return nil
	end

	local distance = (plane_y - camera_position.y) / direction.y
	if distance < 0.0 then
		return nil
	end

	return camera_position + (direction * distance)
end

function M.screen_to_plane(camera_go_url, camera_component_url, screen_x, screen_y, plane_y)
	local near_world = camera.screen_xy_to_world(screen_x, screen_y, camera_component_url)
	local camera_position = go.get_position(camera_go_url)
	return ray_to_plane(camera_position, near_world, plane_y or 0.0)
end

return M
