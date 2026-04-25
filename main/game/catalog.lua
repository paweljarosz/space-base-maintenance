local M = {}

M.CELL_SIZE = 2.0
M.BOARD_WIDTH = 8
M.BOARD_HEIGHT = 8
M.ORIGIN_X = -((M.BOARD_WIDTH - 1) * M.CELL_SIZE) * 0.5
M.ORIGIN_Z = -((M.BOARD_HEIGHT - 1) * M.CELL_SIZE) * 0.5
M.SURFACE_Y = 0.001

M.SIM_STEP = 1.0
M.DAY_LENGTH = 140.0
M.HOURS_PER_DAY = 24.0
M.DAY_START_HOUR = 7.0
M.DAY_END_HOUR = 19.0
M.INVITE_TIME = 8.0
M.INVITE_TRANSFER_REMAINING = 3.0
M.INVITE_COST = 24.0
M.INVITE_COST_GROWTH = 1.35
M.BUILD_COST_GROWTH = 1.60
M.STORM_DURATION = 18.0
M.STORM_CHANCE = 0.35
M.EXPORT_RATE = 2.35
M.MAX_STABILITY = 100.0
M.STARTING_CREW = 1
M.REPAIR_COST_FACTOR = 0.40
M.BUILDING_BASE_DECAY = 0.00038
M.BUILDING_WASTE_DECAY = 0.00060
M.BUILDING_STORM_DECAY = 0.00105
M.BUILDING_UNPOWERED_DECAY = 0.00034
M.INTEL_DAY_MULTIPLIER = 1.78
M.INTEL_NIGHT_MULTIPLIER = 0.30
M.INTEL_GATHER_MULTIPLIER = 1.18
M.STABILITY_LOSS_MULTIPLIER = 0.75
M.OXYGEN_DEATH_SECONDS = 42.0
M.FOOD_DEATH_SECONDS = 70.0
M.SURVIVAL_DEATH_COOLDOWN = 18.0
M.TRADE_MIN_MINERALS = 6.0
M.TRADE_MAX_MINERALS = 12.0
M.TRADE_MINERAL_VALUE = 2.8
M.MANUAL_TRADE_REQUEST_COST = 12.0
M.AUTO_TRADE_MIN_DAYS = 1
M.AUTO_TRADE_MAX_DAYS = 2
M.LANDING_PAD_MAX_COUNT = 1
M.EVENTS_UNLOCK_DAY = 4
M.EVENTS_MAX_PER_DAY = 3
M.HARD_EVENTS_UNLOCK_DAY = 15
M.HARD_EVENT_CHANCE = 0.30
M.EVENT_MIN_HOUR = 8.0
M.EVENT_MAX_HOUR = 22.0
M.EVENT_MIN_GAP_HOURS = 3.0
M.EVENT_POST_CHOICE_COOLDOWN_HOURS = 2.0
M.EVENT_EFFECT_MIN_HOURS = 2.0
M.EVENT_EFFECT_MAX_HOURS = 6.0
M.EVENT_MIN_RESOURCE_RATIO = 0.06
M.EVENT_MAX_WASTE_RATIO = 0.93
M.EVENT_CLOUDY_SOLAR_FACTOR = 0.58
M.EVENT_CALM_WIND_FACTOR = 0.55
M.EVENT_WINDY_WIND_FACTOR = 1.45

M.STARTING_RESOURCES = {
	credits = 200.0,
	power = 34.0,
	oxygen = 28.0,
	food = 30.0,
	waste = 0.0,
	minerals = 0.0,
	intelligence = 0.0,
}

M.BASE_CAPS = {
	power = 38.0,
	oxygen = 22.0,
	food = 24.0,
	waste = 22.0,
	minerals = 32.0,
}

M.CREW = {
	power_use = 0.08,
	oxygen_use = 0.13,
	food_use = 0.13,
	waste = 0.08,
	intelligence = 0.14,
}

M.BUILDINGS = {
	command = {
		label = "Command Hub",
		factory = "command_factory",
		buildable = false,
		repair_base_cost = 120.0,
		footprint = {
			{ x = 0, y = 0 },
			{ x = 0, y = 1 },
		},
		description = "Starting HQ. It uplinks research to Earth at the start of each new day.",
		benefit = "Exports collected intel for credits and adds base storage.",
		tradeoff = "Fixed starting structure. You cannot place more.",
		storage = {
			power = 8.0,
			oxygen = 6.0,
			food = 6.0,
			minerals = 6.0,
		},
	},
	habitat = {
		label = "Habitat",
		buildable = true,
		cost = 24.0,
		capacity = 2,
		power_use = 0.03,
		variant_factories = {
			"habitat_a_factory",
			"habitat_b_factory",
			"habitat_c_factory",
		},
		description = "Adds living space for two astronauts.",
		benefit = "+2 crew bunks.",
		tradeoff = "-0.03 power/s habitat upkeep.",
	},
	solar = {
		label = "Solar Panel",
		factory = "solar_factory",
		buildable = true,
		cost = 20.0,
		power_solar = 1.8,
		description = "Strong daytime power, zero output at night.",
		benefit = "+1.80 power/s in daylight.",
		tradeoff = "0 output at night, reduced by dust storms.",
		storage = {
			power = 10.0,
		},
	},
	wind = {
		label = "Wind Turbine",
		buildable = true,
		cost = 28.0,
		power_wind = 0.9,
		variant_factories = {
			"wind_low_factory",
			"wind_tall_factory",
		},
		description = "Only generates power while the wind is blowing and surges in storms.",
		benefit = "+0.9 power/s while wind is active.",
		tradeoff = "0 output in calm hours, stronger in storms.",
		storage = {
			power = 12.0,
		},
	},
	oxygen = {
		label = "Oxygen Module",
		factory = "oxygen_factory",
		buildable = true,
		cost = 26.0,
		power_use = 0.25,
		oxygen = 0.45,
		description = "Produces breathable air for the base.",
		benefit = "+0.45 oxygen/s.",
		tradeoff = "-0.25 power/s.",
		storage = {
			oxygen = 8.0,
		},
	},
	farm = {
		label = "Farm",
		buildable = true,
		cost = 30.0,
		power_use = 0.30,
		food = 0.30,
		minerals_use = 0.06,
		variant_factories = {
			"farm_a_factory",
			"farm_b_factory",
			"farm_c_factory",
		},
		description = "Turns power and minerals into food.",
		benefit = "+0.30 food/s.",
		tradeoff = "-0.30 power/s and -0.04 minerals/s.",
		storage = {
			food = 10.0,
		},
	},
	recycler = {
		label = "Recycler",
		factory = "recycler_factory",
		buildable = true,
		cost = 34.0,
		power_use = 0.20,
		waste_cleanup = 0.18,
		minerals = 0.02,
		oxygen = 0.03,
		description = "Removes waste and recovers trace resources.",
		benefit = "-0.18 waste/s, +0.04 minerals/s, +0.03 oxygen/s.",
		tradeoff = "-0.20 power/s.",
		storage = {
			waste = 8.0,
		},
	},
	mine = {
		label = "Mine",
		factory = "mine_factory",
		buildable = true,
		cost = 32.0,
		power_use = 0.20,
		minerals = 0.115,
		intelligence = 0.13,
		deposit_only = true,
		description = "Extracts minerals from marked deposits.",
		benefit = "+0.18 minerals/s and +0.12 intel/s.",
		tradeoff = "-0.20 power/s. Build only on amber deposits.",
		storage = {
			minerals = 10.0,
		},
	},
	landing_pad = {
		label = "Shuttle Pad",
		buildable = true,
		cost = 300.0,
		power_use = 0.04,
		variant_factories = {
			"landing_pad_small_factory",
			"landing_pad_large_factory",
		},
		description = "Trader-only landing zone for mineral dealers.",
		benefit = "Enables automatic and manual mineral trade shuttle visits.",
		tradeoff = "Very expensive and only one can be built. -0.04 power/s beacon upkeep.",
	},
}

M.BUILD_ORDER = {
	"habitat",
	"solar",
	"wind",
	"oxygen",
	"farm",
	"recycler",
	"mine",
	"landing_pad",
}

M.STARTING_BUILDINGS = {
	{ x = 4, y = 4, key = "command" },
	{ x = 5, y = 4, key = "habitat", variant = 1 },
}
M.CREW_DOCK_CELL_X = 3
M.CREW_DOCK_CELL_Y = 4

M.DEPOSITS = {
	{ x = 4, y = 1 },
	{ x = 2, y = 2 },
	{ x = 7, y = 2 },
	{ x = 7, y = 7 },
}

M.CAMERA_POSITION = vmath.vector3(0.0, 15.5, 17.0)
M.CAMERA_LOOK_AT = vmath.vector3(0.0, 0.0, 0.0)
M.CURVE_Z = 0.0
M.CURVE_X = 0.0
M.CURVE_SHEAR = 0.0
M.DOF_FOCUS_DISTANCE = 16.0
M.DOF_FOCUS_RANGE = 18.0
M.DOF_MAX_BLUR = 0.34
M.DOF_NEAR_STRENGTH = 0.48
M.DOF_FAR_STRENGTH = 0.68
M.TIME_SPEED_MIN = 1.0
M.TIME_SPEED_MAX = 4.0
M.SHUTTLE_APPROACH_TIME = 2.3
M.SHUTTLE_TOUCHDOWN_TIME = 0.7
M.SHUTTLE_HOLD_TIME = 2.0
M.SHUTTLE_DEPART_TIME = 3.0
M.WIND_ACTIVE_MIN_HOURS = 4.0
M.WIND_ACTIVE_MAX_HOURS = 9.0
M.WIND_CALM_MIN_HOURS = 3.0
M.WIND_CALM_MAX_HOURS = 7.0
M.WIND_POWER_MIN = 0.75
M.WIND_POWER_MAX = 1.35
M.STORM_WIND_POWER = 1.65
M.WIND_GUST_INTERVAL_MIN = 10.0
M.WIND_GUST_INTERVAL_MAX = 18.0
M.WIND_GUST_TRAVEL_TIME_MIN = 5.4
M.WIND_GUST_TRAVEL_TIME_MAX = 8.2
M.WIND_GUST_MARGIN = 7.5
M.WIND_GUST_DRIFT = 2.4
M.WIND_GUST_HEIGHT = 0.16
M.INTELLIGENCE_PROGRESS_FLOOR = 6.0
M.TUTORIAL_MISSIONS = {
	{
		title = "Build Solar Panel",
		short = "Solar",
		detail = "Build 1 Solar panel so the base can charge through the day.",
		goal_type = "building",
		key = "solar",
		target = 1,
	},
	{
		title = "Build Oxygen Module",
		short = "Oxygen",
		detail = "Build 1 Oxygen module before reserves run dry.",
		goal_type = "building",
		key = "oxygen",
		target = 1,
	},
	{
		title = "Build Farm",
		short = "Farm",
		detail = "Build 1 Farm so the crew can eat during day shift.",
		goal_type = "building",
		key = "farm",
		target = 1,
	},
	{
		title = "Build Wind Turbine",
		short = "Wind",
		detail = "Build 1 Wind turbine to keep the base alive after sunset.",
		goal_type = "building",
		key = "wind",
		target = 1,
	},
	{
		title = "Invite More Crew",
		short = "Invite",
		detail = "Invite one additional astronaut to start expanding operations.",
		goal_type = "crew",
		target = 2,
	},
	{
		title = "Build Recycle Module",
		short = "Recycle",
		detail = "Build 1 Recycler to keep waste from rising too fast.",
		goal_type = "building",
		key = "recycler",
		target = 1,
	},
	{
		title = "Build More Solar Panels and Wind Turbines",
		short = "Power",
		detail = "Build one more Solar panel and one more Wind turbine.",
		goal_type = "building_group",
		goals = {
			{ key = "solar", target = 2 },
			{ key = "wind", target = 2 },
		},
	},
	{
		title = "Build Mine",
		short = "Mine",
		detail = "Build 1 Mine on an amber deposit to harvest minerals and field intel.",
		goal_type = "building",
		key = "mine",
		target = 1,
	},
	{
		title = "Build New Hub",
		short = "Hub",
		detail = "Build one more Habitat hub to open bunks for more crew.",
		goal_type = "building",
		key = "habitat",
		target = 2,
	},
	{
		title = "Invite New Crew",
		short = "Invite",
		detail = "Invite one more astronaut after the new hub is online.",
		goal_type = "crew",
		target = 3,
	},
	{
		title = "Build Shuttle Pad",
		short = "Pad",
		detail = "Build 1 Shuttle Pad so traders can land and buy minerals.",
		goal_type = "building",
		key = "landing_pad",
		target = 1,
	},
}

return M
