local catalog = require("main.game.catalog")
local grid = require("main.game.grid")
local sim = require("main.game.sim")
local mathx = require("main.app.mathx")
local stringx = require("main.app.stringx")

local M = {}

local CONTROLS_HINT = "[Click: place/select, Right Click: cancel, Drag: rotate view, Wheel: zoom]"
local EMPTY_SELECTION_BODY = "Choose a module or click a structure.\n" .. CONTROLS_HINT

local function get_definition_summary(definition, cost, placement_hint)
	local lines = {}
	stringx.append_if_text(lines, definition.description)
	if cost and cost > 0 then
		stringx.append_if_text(lines, string.format("Cost %dc.", mathx.round(cost)))
	end
	stringx.append_if_text(lines, definition.benefit)
	stringx.append_if_text(lines, definition.tradeoff)
	stringx.append_if_text(lines, placement_hint)
	return stringx.join_lines(lines)
end

local function get_build_instruction(context, build_key)
	local definition = catalog.BUILDINGS[build_key]
	local build_cost = context.get_build_cost(build_key)
	if definition.deposit_only then
		return get_definition_summary(definition, build_cost, "Place only on amber deposits.\n" .. CONTROLS_HINT)
	end

	return get_definition_summary(definition, build_cost, "Place on a free tile. Tap the button again or CANCEL to exit.\n" .. CONTROLS_HINT)
end

local function get_build_selection(context, build_key)
	local definition = catalog.BUILDINGS[build_key]
	return {
		title = "Build: " .. definition.label,
		body = get_build_instruction(context, build_key),
	}
end

---@param context table
---@return table
function M.build(context)
	if context.build_mode then
		return get_build_selection(context, context.build_mode)
	end

	local selected = context.selected_cell
	if not selected then
		return {
			title = "Selection",
			body = EMPTY_SELECTION_BODY,
		}
	end

	local cell = grid.get_cell(context.state.grid, selected.x, selected.y)
	if not cell then
		return {
			title = "Selection",
			body = EMPTY_SELECTION_BODY,
		}
	end

	if cell.building then
		local anchor_building = context.get_anchor_building(context.state, selected.x, selected.y)
		if not anchor_building then
			return {
				title = "Selection",
				body = EMPTY_SELECTION_BODY,
			}
		end

		local definition = catalog.BUILDINGS[anchor_building.key]
		local integrity = context.get_building_integrity(anchor_building)
		local integrity_percent = mathx.round(integrity * 100.0)
		local repair_cost = sim.get_repair_cost(anchor_building.key, integrity)
		local lines = {}
		stringx.append_if_text(lines, definition.description)
		stringx.append_if_text(lines, definition.benefit)
		stringx.append_if_text(lines, definition.tradeoff)
		stringx.append_if_text(lines, string.format("Condition %d%%.", integrity_percent))
		if integrity <= 0.90 and repair_cost > 0 then
			stringx.append_if_text(lines, string.format("Repair %dc. Use FIX button (or click this structure) to repair.", mathx.round(repair_cost)))
		end
		if anchor_building.key == "landing_pad" then
			if context.pending_trade then
				stringx.append_if_text(lines, "Trade shuttle inbound.")
			elseif context.shuttle_active then
				stringx.append_if_text(lines, "Shuttle operation in progress.")
			else
				stringx.append_if_text(lines, "Trader-only pad. Dealers auto-land every 1-2 days.")
				stringx.append_if_text(lines, string.format("Use TRADE button to dispatch immediate trade (%d-%d minerals, %dc request fee).", mathx.round(catalog.TRADE_MIN_MINERALS), mathx.round(catalog.TRADE_MAX_MINERALS), mathx.round(catalog.MANUAL_TRADE_REQUEST_COST)))
			end
		end
		stringx.append_if_text(lines, CONTROLS_HINT)

		return {
			title = string.format("%s (%d,%d)", definition.label, selected.x, selected.y),
			body = stringx.join_lines(lines),
		}
	end

	if cell.deposit then
		return {
			title = string.format("Deposit (%d,%d)", selected.x, selected.y),
			body = "Mineable amber deposit.\nUse MINE here for minerals and intel.\n" .. CONTROLS_HINT,
		}
	end

	return {
		title = string.format("Empty Cell (%d,%d)", selected.x, selected.y),
		body = "Choose a module, then place it here.\n" .. CONTROLS_HINT,
	}
end

return M
