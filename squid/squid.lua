---SQUID
---version: 1.3
---Squid is a standalone injectable system for saveable logging of user logs, errors and crashes for Defold
---License: MIT
---Copyright Paweł Jarosz 2024-2026

---@alias SquidLoggerMethod fun(message: string|number, data?: any)|fun(self: SquidLogger, message: string|number, data?: any)

---@class SquidLogger
---@field trace SquidLoggerMethod
---@field debug SquidLoggerMethod
---@field info SquidLoggerMethod
---@field warn SquidLoggerMethod
---@field error SquidLoggerMethod

---@class Squid
---@field TRACE		integer	@(1) trace logging level constant
---@field DEBUG		integer	@(2) debug logging level constant
---@field INFO		integer	@(3) info logging level constant
---@field WARN		integer	@(4) warning logging level constant
---@field ERROR		integer	@(5) error logging level constant
---@field ALLOWLIST	table	@Public list of allowed tags (pairs tag[string] - is_allowed[boolean])
---@field STACK_DEFAULT integer @Default stack level for direct log calls (3)
---@field STACK_WRAPPER integer @Stack level for calls wrapped one level deep (4)
local Squid = {}

-- Dependencies
local SquidImpl =	require "squid.squid_impl"

---------
-- Public members
---------
Squid.TRACE =		SquidImpl.TRACE
Squid.DEBUG =		SquidImpl.DEBUG
Squid.INFO =		SquidImpl.INFO
Squid.WARN =		SquidImpl.WARN
Squid.ERROR =		SquidImpl.ERROR
Squid.ALLOWLIST =	SquidImpl.ALLOWLIST
Squid.STACK_DEFAULT = SquidImpl.STACK_DEFAULT
Squid.STACK_WRAPPER = SquidImpl.STACK_WRAPPER

---------
-- API
---------

---Initialize Squid for error and crash handling and logging
---@static
function Squid.init()
	SquidImpl.init()
end


---Enable or disable logging for a tag when the allowlist is used
---@static
---@param   tag         string  @Tag to change
---@param   is_allowed  boolean @True if tag should be logged, false otherwise
function Squid.set_allowed(tag, is_allowed)
	assert(tag, "Tag must be specified")
	SquidImpl.ALLOWLIST[tag] = is_allowed
end

---Log TRACE level message with optional data and tag
---@static
---@param message		string|number	@Message to log
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.trace(message, data_or_tag, tag, stack_level)
	SquidImpl.log(message, Squid.TRACE, data_or_tag, tag, stack_level)
end

---Log DEBUG level message with optional data and tag
---@static
---@param message		string|number	@Message to log
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.debug(message, data_or_tag, tag, stack_level)
	SquidImpl.log(message, Squid.DEBUG, data_or_tag, tag, stack_level)
end

---Log INFO level message with optional data and tag
---@static
---@param message		string|number	@Message to log
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.info(message, data_or_tag, tag, stack_level)
	SquidImpl.log(message, Squid.INFO, data_or_tag, tag, stack_level)
end

---Log WARNING level message with optional data and tag
---@static
---@param message		string|number	@Message to log
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.warn(message, data_or_tag, tag, stack_level)
	SquidImpl.log(message, Squid.WARN, data_or_tag, tag, stack_level)
end

---Log ERROR level message with optional data and tag
---@static
---@param message		string|number	@Message to log
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.error(message, data_or_tag, tag, stack_level)
	SquidImpl.log(message, Squid.ERROR, data_or_tag, tag, stack_level)
end


---Log message with provided level, message, data and tag
---@static
---@param message		string|number	@Message to log
---@param level?		integer	@Log level (if not provided, using Squid.INFO by default)
---@param data_or_tag?	any		@Optional non-string data to log or tag if string provided
---@param tag?			string	@Optional tag string, if provided, used instead of data_or_tag string as a matter of priority
---@param stack_level? integer @Stack level for the source location (default: STACK_DEFAULT)
function Squid.log(message, level, data_or_tag, tag, stack_level)
	SquidImpl.log(message, level or SquidImpl.INFO, data_or_tag, tag, stack_level)
end

---Explicitly save buffer of unsaved logs to a file
---@static
---@return boolean @True if saved logs succesfully, false otherwise
function Squid.save_logs()
	return SquidImpl.save_logs()
end

---Set error callback function that will be called on error after logging it
---@static
---@param callback fun(source: string?, message: string?, traceback: string?)
function Squid.set_error_callback(callback)
	SquidImpl.set_error_callback(callback)
end

---Finalize Squid logging - check for crashes and saved all unsaved buffered logs
---@static
function Squid.final()
	SquidImpl.check_for_crashes()
	SquidImpl.save_logs()
end

---Create a new instance of the Squid logger
---@param tag?  		string	@Optional tag used for all logs when invoked within this instance
---@param is_allowed?	boolean	@Optional initial allowlist state; omitted leaves the tag unchanged
function Squid.new(tag, is_allowed)
	tag = tag or "none"
	if is_allowed ~= nil and type(is_allowed) == "boolean" then
		Squid.set_allowed(tag, is_allowed)
	end

	---@class SquidInstance
	local instance = {
		tag = tag,
		---@type fun(self: SquidInstance, message: string|number, level?: integer, data?: any, stack_level?: integer)
		log = function(self, message, level, data, stack_level) SquidImpl.log(message, level or SquidImpl.INFO, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, message: string|number, data?: any, stack_level?: integer)
		trace = function(self, message, data, stack_level) SquidImpl.log(message, SquidImpl.TRACE, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, message: string|number, data?: any, stack_level?: integer)
		debug = function(self, message, data, stack_level) SquidImpl.log(message, SquidImpl.DEBUG, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, message: string|number, data?: any, stack_level?: integer)
		info = function(self, message, data, stack_level) SquidImpl.log(message, SquidImpl.INFO, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, message: string|number, data?: any, stack_level?: integer)
		warn = function(self, message, data, stack_level) SquidImpl.log(message, SquidImpl.WARN, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, message: string|number, data?: any, stack_level?: integer)
		error = function(self, message, data, stack_level) SquidImpl.log(message, SquidImpl.ERROR, data, self.tag, stack_level) end,
		---@type fun(self: SquidInstance, this_tag?: string, this_is_allowed?: boolean)
		set_allowed = function(self, this_tag, this_is_allowed) Squid.set_allowed(this_tag, this_is_allowed) end,
		---@type fun()
		save_logs = function() SquidImpl.save_logs() end,
		---@type fun()
		init = function() SquidImpl.init() end,
		---@type fun()
		final = function() Squid.final() end,
	}
	return instance
end

---Get Squid configuration
---@return SquidConfig @User configuration table compatible with SquidConfig
function Squid.get_config()
	return SquidImpl.get_config()
end

---Set and use user configuration
---@param config SquidConfig @User configuration table compatible with SquidConfig
function Squid.set_config(config)
	SquidImpl.set_config(config)
end

-- A table in the first position is the receiver of a colon call.
local function normalize_logger_args(a, b, c)
	if type(a) == "table" then
		return b, c
	end
	return a, b
end

---Create a logger compatible with external libraries using dot or colon calls
---@param tag? string @Tag used by all methods (default: "none")
---@param is_allowed? boolean @Initial allowlist state (default: false)
---@param stack_level? integer @Source stack level (default: STACK_WRAPPER); use STACK_DEFAULT for direct calls
---@return SquidLogger
function Squid.get_logger(tag, is_allowed, stack_level)
	tag = tag or "none"
	Squid.set_allowed(tag, is_allowed or false)
	local level = stack_level or Squid.STACK_WRAPPER

	return {
		trace = function(a, b, c)
			local message, data = normalize_logger_args(a, b, c)
			SquidImpl.log(message, SquidImpl.TRACE, data, tag, level)
		end,
		debug = function(a, b, c)
			local message, data = normalize_logger_args(a, b, c)
			SquidImpl.log(message, SquidImpl.DEBUG, data, tag, level)
		end,
		info = function(a, b, c)
			local message, data = normalize_logger_args(a, b, c)
			SquidImpl.log(message, SquidImpl.INFO, data, tag, level)
		end,
		warn = function(a, b, c)
			local message, data = normalize_logger_args(a, b, c)
			SquidImpl.log(message, SquidImpl.WARN, data, tag, level)
		end,
		error = function(a, b, c)
			local message, data = normalize_logger_args(a, b, c)
			SquidImpl.log(message, SquidImpl.ERROR, data, tag, level)
		end,
	}
end

return Squid
