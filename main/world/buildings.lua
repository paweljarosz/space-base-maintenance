local catalog = require("main.game.catalog")
local grid = require("main.game.grid")
local sim = require("main.game.sim")
local mathx = require("main.app.mathx")
local messages = require("main.app.messages")

local M = {}

local MSG_SET_INTEGRITY = messages.SET_INTEGRITY

local function get_variant_factories(definition)
	return definition.variant_factories
end

local function get_build_factory_url(build_key, variant)
	local definition = catalog.BUILDINGS[build_key]
	local variant_factories = get_variant_factories(definition)
	if variant_factories and #variant_factories > 0 then
		local variant_index = math.max(1, math.min(variant or 1, #variant_factories))
		return "#" .. variant_factories[variant_index], variant_index
	end

	return "#" .. definition.factory, nil
end

local function build_properties(preview, animate_in)
	local properties = {}
	if preview then
		properties.preview = true
	end
	if animate_in ~= nil then
		properties.animate_in = animate_in
	end
	if next(properties) then
		return properties
	end
	return nil
end

local function take_variant(self, build_key, explicit_variant)
	local variant = M.peek_variant(self, build_key, explicit_variant)
	if variant then
		self.variant_counters[build_key] = variant
	end
	return variant
end

local function register_build_purchase(self, build_key)
	local current = self.build_purchase_counts[build_key] or 0
	self.build_purchase_counts[build_key] = current + 1
end

local function set_game_over_from_command_hub(self, config)
	config.play_audio_cue(config.cue_collapse)
	self.state.game_over = true
	self.state.crew = 0
	self.state.alert = "Command Hub destroyed. Mission failed."
	self.hud_dirty = true
end

local function remove_anchor(self, config, anchor_x, anchor_y, alert_text)
	local anchor_cell = grid.get_cell(self.state.grid, anchor_x, anchor_y)
	if not anchor_cell or not anchor_cell.building or not anchor_cell.building.is_anchor then
		return false
	end

	local building = anchor_cell.building
	local build_key = building.key
	local definition = catalog.BUILDINGS[build_key]
	if build_key == "command" then
		set_game_over_from_command_hub(self, config)
		return false
	end
	if building.purchased then
		local current = self.build_purchase_counts[build_key] or 0
		self.build_purchase_counts[build_key] = math.max(0, current - 1)
	end

	local selected_in_footprint = false
	grid.each_footprint_cell(self.state.grid, anchor_x, anchor_y, build_key, function(cell)
		if self.state.selected_cell and self.state.selected_cell.x == cell.x and self.state.selected_cell.y == cell.y then
			selected_in_footprint = true
		end
		cell.building = nil
	end)

	if building.url then
		pcall(go.delete, building.url)
	end
	if self.logger then
		self.logger:warn("Building removed.", {
			build_key = build_key,
			x = anchor_x,
			y = anchor_y,
			purchased = building.purchased and true or false,
		})
	end

	if selected_in_footprint then
		config.update_selection(self, nil, nil)
	end

	if build_key == "wind" then
		config.update_wind_buildings(self, true)
	end
	if build_key == "habitat" then
		config.ensure_evacuation_for_overcapacity(self)
		config.try_start_evacuation_shuttle(self)
	end

	self.state.alert = alert_text or string.format("%s collapsed.", definition.label)
	config.play_audio_cue(config.cue_collapse)
	self.hud_dirty = true
	return true
end

---@param building table|nil
---@return number
function M.get_building_integrity(building)
	if not building then
		return 1.0
	end
	if building.integrity == nil then
		building.integrity = 1.0
	end
	return building.integrity
end

---@param self table
---@param build_key string
---@param explicit_variant number|nil
---@return number|nil
function M.peek_variant(self, build_key, explicit_variant)
	local definition = catalog.BUILDINGS[build_key]
	local variant_factories = get_variant_factories(definition)
	if not variant_factories or #variant_factories <= 1 then
		return nil
	end

	if explicit_variant then
		return math.max(1, math.min(explicit_variant, #variant_factories))
	end

	local current = self.variant_counters[build_key] or 0
	return (current % #variant_factories) + 1
end

---@param self table
---@param build_key string
---@return number
function M.get_build_cost(self, build_key)
	local definition = catalog.BUILDINGS[build_key]
	if not definition or not definition.cost then
		return 0
	end

	local purchase_count = self.build_purchase_counts[build_key] or 0
	local scaled_cost = definition.cost * (catalog.BUILD_COST_GROWTH ^ purchase_count)
	return math.max(1, mathx.round(scaled_cost))
end

---@param self table
---@return number
function M.get_invite_cost(self)
	local purchase_count = math.max(0, mathx.round(self.state.invite_purchase_count or 0))
	local scaled_cost = catalog.INVITE_COST * (catalog.INVITE_COST_GROWTH ^ purchase_count)
	return math.max(1, mathx.round(scaled_cost))
end

---@param self table
---@param position any
---@param build_key string
---@param explicit_variant number|nil
---@param preview boolean
---@param animate_in boolean|nil
---@return any
---@return number|nil
function M.create_building_instance(self, position, build_key, explicit_variant, preview, animate_in)
	local variant = preview and M.peek_variant(self, build_key, explicit_variant) or take_variant(self, build_key, explicit_variant)
	local properties = build_properties(preview, animate_in)
	local factory_url, normalized_variant = get_build_factory_url(build_key, variant)
	local building_url = factory.create(factory_url, position, nil, properties)
	return building_url, normalized_variant
end

---@param self table
---@param config table
---@param x number
---@param y number
---@param build_key string
---@param explicit_variant number|nil
---@param animate_in boolean|nil
---@param purchased boolean|nil
function M.spawn(self, config, x, y, build_key, explicit_variant, animate_in, purchased)
	local building_url, used_variant = M.create_building_instance(self, grid.cell_to_world(x, y), build_key, explicit_variant, false, animate_in)
	local first = true
	local purchased_building = purchased and true or false

	grid.each_footprint_cell(self.state.grid, x, y, build_key, function(cell)
		local anchor_entry = first and true or false
		cell.building = {
			key = build_key,
			anchor_x = x,
			anchor_y = y,
			is_anchor = anchor_entry,
			url = anchor_entry and building_url or nil,
			variant = anchor_entry and used_variant or nil,
			purchased = anchor_entry and purchased_building or nil,
			integrity = anchor_entry and 1.0 or nil,
			last_integrity_visual = anchor_entry and 1.0 or nil,
		}
		first = false
	end)

	if build_key == "wind" then
		config.update_wind_buildings(self, true)
	end
	if self.logger then
		self.logger:debug("Building spawned into grid.", {
			build_key = build_key,
			x = x,
			y = y,
			purchased = purchased_building,
		})
	end
end

---@param self table
---@param config table
---@return table|nil
---@return table|nil
function M.get_selected_anchor_building(self, config)
	if not self.state.selected_cell then
		return nil, nil
	end

	local selected = self.state.selected_cell
	local building = config.get_anchor_building(self.state, selected.x, selected.y)
	if not building then
		return nil, nil
	end

	return building, selected
end

---@param self table
---@param config table
---@param x number
---@param y number
---@return boolean
function M.try_repair_selected(self, config, x, y)
	local building = config.get_anchor_building(self.state, x, y)
	if not building then
		return false
	end

	local integrity = M.get_building_integrity(building)
	if integrity >= 0.999 then
		config.set_temporary_notice(self, "Module is already at full condition.", 3.0)
		config.play_audio_cue(config.cue_ui_error)
		self.hud_dirty = true
		return true
	end
	if integrity > 0.90 then
		config.set_temporary_notice(self, "Repairs are available below 90% condition.", 3.0)
		config.play_audio_cue(config.cue_ui_error)
		self.hud_dirty = true
		return true
	end

	local repair_cost = sim.get_repair_cost(building.key, integrity)
	if repair_cost <= 0 then
		config.set_temporary_notice(self, "Repair not needed.", 3.0)
		config.play_audio_cue(config.cue_ui_error)
		self.hud_dirty = true
		return true
	end
	if self.state.resources.credits < repair_cost then
		config.set_temporary_notice(self, string.format("Need %d credits to repair.", mathx.round(repair_cost)), 3.5)
		config.play_audio_cue(config.cue_ui_error)
		self.hud_dirty = true
		return true
	end

	self.state.resources.credits = self.state.resources.credits - repair_cost
	building.integrity = 1.0
	building.last_integrity_visual = nil
	if building.url then
		messages.send_to(building.url, MSG_SET_INTEGRITY, { value = 1.0 })
	end
	config.set_temporary_notice(self, string.format("%s repaired for %d credits.", catalog.BUILDINGS[building.key].label, mathx.round(repair_cost)), 4.0)
	config.play_audio_cue(config.cue_repair)
	if self.logger then
		self.logger:info("Building repaired.", {
			build_key = building.key,
			cost = repair_cost,
			x = x,
			y = y,
		})
	end
	self.hud_dirty = true
	return true
end

---@param self table
---@param config table
function M.update_integrity_visuals(self, config)
	local to_remove = {}
	grid.each_cell(self.state.grid, function(cell)
		if not cell.building or not cell.building.is_anchor then
			return
		end

		local building = cell.building
		local integrity = M.get_building_integrity(building)
		if integrity <= 0.0 then
			if building.key == "command" then
				building.integrity = 0.0
				building.last_integrity_visual = 0.0
				if building.url then
					messages.send_to(building.url, MSG_SET_INTEGRITY, { value = 0.0 })
				end
				set_game_over_from_command_hub(self, config)
			else
				table.insert(to_remove, { x = cell.x, y = cell.y })
			end
			return
		end

		if building.url and (building.last_integrity_visual == nil or math.abs(integrity - building.last_integrity_visual) >= 0.01) then
			messages.send_to(building.url, MSG_SET_INTEGRITY, { value = integrity })
			building.last_integrity_visual = integrity
		end
	end)

	for _, target in ipairs(to_remove) do
		remove_anchor(self, config, target.x, target.y, "A damaged module collapsed.")
	end
end

---@param self table
---@param config table
---@param anchor_x number
---@param anchor_y number
---@param alert_text string|nil
---@return boolean
function M.remove_anchor(self, config, anchor_x, anchor_y, alert_text)
	return remove_anchor(self, config, anchor_x, anchor_y, alert_text)
end

---@param self table
---@param config table
---@param x number
---@param y number
---@return boolean
function M.try_place(self, config, x, y)
	local build_key = self.state.build_mode
	if not build_key then
		return false
	end

	if build_key == "landing_pad" then
		local counts = sim.get_counts(self.state)
		if counts.landing_pad >= catalog.LANDING_PAD_MAX_COUNT then
			config.set_temporary_notice(self, "Only one Shuttle Pad can be built.", 3.5)
			config.play_audio_cue(config.cue_ui_error)
			return false
		end
	end

	local definition = catalog.BUILDINGS[build_key]
	local build_cost = M.get_build_cost(self, build_key)
	if self.state.resources.credits < build_cost then
		config.set_temporary_notice(self, "Not enough credits.", 3.0)
		config.play_audio_cue(config.cue_ui_error)
		return false
	end

	local can_place, reason = grid.can_place(self.state.grid, x, y, build_key)
	if not can_place then
		config.set_temporary_notice(self, reason, 3.0)
		config.play_audio_cue(config.cue_ui_error)
		return false
	end

	self.state.resources.credits = self.state.resources.credits - build_cost
	register_build_purchase(self, build_key)
	M.spawn(self, config, x, y, build_key, nil, true, true)
	config.spawn_place_fx(x, y)
	config.ensure_evacuation_for_overcapacity(self)
	config.try_start_evacuation_shuttle(self)
	config.set_temporary_notice(self, definition.label .. " deployed.", 4.0)
	config.play_audio_cue(config.cue_build_place)
	if self.logger then
		self.logger:info("Building placed.", {
			build_key = build_key,
			cost = build_cost,
			x = x,
			y = y,
		})
	end
	config.update_missions(self)
	config.update_selection(self, x, y)
	self.hud_dirty = true
	return true
end

return M
