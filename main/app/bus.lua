local event = require("event.event")
local events = require("event.events")
local queues = require("event.queues")
local app_log = require("main.app.log")

local M = {}

M.EVENT_BOOTSTRAP_READY = "app.bootstrap_ready"
M.EVENT_PROXY_LOADED = "app.proxy_loaded"
M.EVENT_MENU_OPENED = "app.menu_opened"
M.EVENT_MENU_CLOSED = "app.menu_closed"
M.EVENT_RUN_STARTED = "app.run_started"
M.EVENT_RUN_RESTARTED = "app.run_restarted"
M.EVENT_SAVE_REQUESTED = "app.save_requested"
M.EVENT_SAVE_FINISHED = "app.save_finished"
M.EVENT_LOAD_FINISHED = "app.load_finished"

M.QUEUE_SAVE = "app.save"
M.QUEUE_WORLD = "app.world"

local initialized = false

function M.init()
	if initialized then
		return
	end

	event.set_logger(app_log.get("event"))
	initialized = true
	app_log.get("bus"):info("Shared app bus initialized.")
end

function M.emit(event_id, ...)
	if not initialized then
		M.init()
	end

	return events.trigger(event_id, ...)
end

function M.on(event_id, callback, context)
	if not initialized then
		M.init()
	end

	return events.subscribe(event_id, callback, context)
end

function M.off(event_id, callback, context)
	return events.unsubscribe(event_id, callback, context)
end

function M.get_event(event_id)
	if not initialized then
		M.init()
	end

	return events.get(event_id)
end

function M.push(queue_id, data, on_handle, context)
	if not initialized then
		M.init()
	end

	queues.push(queue_id, data, on_handle, context)
end

function M.subscribe_queue(queue_id, handler, context)
	if not initialized then
		M.init()
	end

	return queues.subscribe(queue_id, handler, context)
end

function M.unsubscribe_queue(queue_id, handler, context)
	return queues.unsubscribe(queue_id, handler, context)
end

function M.process_queue(queue_id, handler, context)
	queues.process(queue_id, handler, context)
end

function M.get_queue_events(queue_id)
	return queues.get_events(queue_id)
end

return M
