local catalog = require("main.game.catalog")
local mathx = require("main.app.mathx")

local M = {}

local function get_freeplay_goal(context)
	local counts = context.counts
	local capacity = context.capacity
	local resources = context.resources

	if counts.solar == 0 and counts.wind == 0 then
		return "Build Solar for daytime power."
	end
	if counts.oxygen == 0 then
		return "Build O2 before reserves fall."
	end
	if counts.wind == 0 then
		return "Build Wind before the first night."
	end
	if counts.farm == 0 then
		return "Build Hydro for food."
	end
	if counts.recycler == 0 then
		return "Build Recycle to control waste."
	end
	if counts.mine == 0 then
		return "Place a Mine on an amber deposit."
	end
	if counts.landing_pad <= 0 then
		return "Build a Shuttle Pad to enable trader landings."
	end
	if context.crew >= capacity then
		return "Build Habitat for more bunks."
	end
	if context.crew < capacity and not context.pending_invite then
		if resources.credits >= context.invite_cost then
			return "Invite another astronaut."
		end
		return string.format("Next: save %d credits for another astronaut.", context.invite_cost)
	end
	if resources.minerals >= catalog.TRADE_MIN_MINERALS and not context.pending_trade then
		return "Traders arrive every 1-2 days to buy minerals."
	end

	return "Keep the base alive for as many days as possible."
end

---@param context table
---@return string
function M.get_goal_line(context)
	local mission = context.mission
	if not mission then
		return "Goal: " .. get_freeplay_goal(context)
	end

	if mission.goal_type == "building" then
		local definition = catalog.BUILDINGS[mission.key]
		local current = context.counts[mission.key] or 0
		return string.format("Goal: Build %s %d/%d", definition.label, mathx.round(current), mathx.round(mission.target))
	end
	if mission.goal_type == "crew" then
		return string.format("Goal: Invite Crew %d/%d", mathx.round(context.crew), mathx.round(mission.target))
	end
	if mission.goal_type == "exported_intel" then
		return string.format("Goal: Export Intel %d/%d", mathx.round(context.total_exported), mathx.round(mission.target))
	end
	if mission.goal_type == "capacity" then
		return string.format("Goal: Capacity %d/%d", mathx.round(context.capacity), mathx.round(mission.target))
	end
	if mission.goal_type == "building_group" then
		local progress_parts = {}
		for _, goal in ipairs(mission.goals or {}) do
			local definition = catalog.BUILDINGS[goal.key]
			local current = context.counts[goal.key] or 0
			table.insert(progress_parts, string.format("%s %d/%d", definition.label, mathx.round(current), mathx.round(goal.target)))
		end
		return "Goal: Build " .. table.concat(progress_parts, ", ")
	end

	return "Goal: " .. mission.short
end

---@param context table
---@return table
function M.get_data(context)
	return {
		goal_line = M.get_goal_line(context),
	}
end

return M
