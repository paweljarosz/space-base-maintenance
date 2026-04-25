local catalog = require("main.game.catalog")
local mathx = require("main.app.mathx")

local M = {}

local DEFAULT_FOOTPRINT = {
	{ x = 0, y = 0 },
}

local function in_bounds(x, y)
	return x >= 1 and x <= catalog.BOARD_WIDTH and y >= 1 and y <= catalog.BOARD_HEIGHT
end

local function get_footprint(definition)
	return (definition and definition.footprint) or DEFAULT_FOOTPRINT
end

function M.create()
	local grid = {
		width = catalog.BOARD_WIDTH,
		height = catalog.BOARD_HEIGHT,
		cells = {},
	}

	for y = 1, grid.height do
		grid.cells[y] = {}
		for x = 1, grid.width do
			grid.cells[y][x] = {
				x = x,
				y = y,
				deposit = false,
				building = nil,
				tile = nil,
			}
		end
	end

	for _, deposit in ipairs(catalog.DEPOSITS) do
		grid.cells[deposit.y][deposit.x].deposit = true
	end

	return grid
end

function M.get_cell(grid, x, y)
	if not in_bounds(x, y) then
		return nil
	end

	return grid.cells[y][x]
end

function M.each_cell(grid, callback)
	for y = 1, grid.height do
		for x = 1, grid.width do
			callback(grid.cells[y][x])
		end
	end
end

function M.cell_to_world(x, y)
	return vmath.vector3(
		catalog.ORIGIN_X + (x - 1) * catalog.CELL_SIZE,
		catalog.SURFACE_Y,
		catalog.ORIGIN_Z + (y - 1) * catalog.CELL_SIZE
	)
end

function M.world_to_cell(world_position)
	local cell_x = mathx.round((world_position.x - catalog.ORIGIN_X) / catalog.CELL_SIZE) + 1
	local cell_y = mathx.round((world_position.z - catalog.ORIGIN_Z) / catalog.CELL_SIZE) + 1
	if not in_bounds(cell_x, cell_y) then
		return nil, nil
	end

	return cell_x, cell_y
end

function M.set_tile(grid, x, y, tile_url)
	local cell = M.get_cell(grid, x, y)
	if cell then
		cell.tile = tile_url
	end
end

function M.set_building(grid, x, y, building)
	local cell = M.get_cell(grid, x, y)
	if cell then
		cell.building = building
	end
end

function M.each_footprint_cell(grid, x, y, build_key, callback)
	local definition = catalog.BUILDINGS[build_key]
	for _, offset in ipairs(get_footprint(definition)) do
		local cell_x = x + (offset.x or 0)
		local cell_y = y + (offset.y or 0)
		local cell = M.get_cell(grid, cell_x, cell_y)
		callback(cell, cell_x, cell_y)
	end
end

function M.can_place(grid, x, y, build_key)
	local cell = M.get_cell(grid, x, y)
	local definition = catalog.BUILDINGS[build_key]
	if not cell then
		return false, "Outside the colony grid."
	end
	if not definition or not definition.buildable then
		return false, "That module cannot be placed."
	end
	if definition.deposit_only and not cell.deposit then
		return false, "Mining rigs need a mineral deposit."
	end

	local footprint = get_footprint(definition)
	for _, offset in ipairs(footprint) do
		local cell_x = x + (offset.x or 0)
		local cell_y = y + (offset.y or 0)
		local footprint_cell = M.get_cell(grid, cell_x, cell_y)
		if not footprint_cell then
			return false, "That module extends outside the colony grid."
		end
		if cell_x == catalog.CREW_DOCK_CELL_X and cell_y == catalog.CREW_DOCK_CELL_Y then
			return false, "Crew shuttle zone is reserved."
		end
		if footprint_cell.building then
			return false, "That cell is already occupied."
		end
	end

	return true
end

return M
