![](media/Squid-hero.png)

# SQUID 🦑

**Squid** is a standalone injectable system for saveable logging of user logs, errors and crashes for Defold.

License: MIT

Copyright 2024-2026 Paweł Jarosz

---

## Defold dependency:

You can add Squid as a dependency to Defold. Open your `game.project` file and add the following link as an entry in the `Dependencies` under the `Project` section. Current version is 1.3:

`https://github.com/paweljarosz/squid/archive/refs/tags/1.3.zip`

---
# Quick Reference:

If squid is initialized with init() it will handle errors and crashes automatically too:
```lua
squid.init()
```

Define new tag strings and enable/disable them:
```lua
squid.set_allowed("main", true)
```

Use static logging functions with or without optional non-string data and/or tag string:
```lua
squid.trace("My Trace Message")                             -- no data and no tag, uses default tag ("none")
squid.debug("My Debug Message  ", { my_test_data = 1 })     -- with optional non-string data (default tag used)
squid.info( "My Info Message   ", "main")                   -- single string argument is a tag only
squid.warn( "My Warning Message", { detail = "Hello World" }, "main") -- with data and an explicit tag
squid.error("My Error Message  ", vmath.vector3(1), "main") -- with non-string data and tag
squid.log("My Other Message", squid.DEBUG)                  -- generic logging function with a chosen level
```

It is ok to print directly numbers or other data too if they can be concatenated to string:
```lua
squid.warn(1.0)
squid.warn(vmath.vector3(1))
squid.warn(msg.url())
squid.warn(type(1))
squid.warn(hash "test")
```

When `is_saving = 1`, Squid automatically saves buffered logs as soon as their count exceeds `unsaved_logs_buffer` (default: `30`, so saving starts at 31 buffered entries). This autosave is based on the number of entries, with no timer or periodic interval. Squid also saves when handling a Lua error after `squid.init()`, and when `squid.final()` is called.

You can explicitly save the remaining buffered logs at any time (still, when `is_saving` is enabled only):
```lua
squid.save_logs()
```

If `squid.final()` is called (in `final()` preferably) it checks for crash dumps and saves all unsaved buffered logs:
```lua
squid.final()
```

## Logs

Logs are printed in console (if configured) and saved to a log file (if configured).

Each log is structured like this:

```lua
LOG_LEVEL: [tag]: [timestamp] code/address:line: Message
 Data: -- if provided
```
For example (tables are always pretty printed):

```lua
TRACE:  [none]: [16:05:06] main/main.script:13: My Trace Message
DEBUG:  [none]: [16:05:06] main/main.script:14: My Debug Message
INFO:   [main]: [16:05:06] main/main.script:15: My Info Message
WARNING:[main]: [16:05:06] main/main.script:16: My Warning Message
ERROR:  [main]: [16:05:06] main/main.script:17: My Error Message
 Data: vmath.vector3(1, 1, 1)
DEBUG:  [none]: [16:05:06] main/main.script:19: My Other Message
 Data:
  {
	my_test_data = 1,
  }
```

Additionally, the different log level messages are **colored** in Defold console:

![](media/console.png)

## Tags

Tags make logs easier to search and filter. When allowlist filtering is enabled, only messages with an allowed tag are logged. Use `squid.set_allowed(tag, is_allowed)` to enable or disable a tag, or change an entry in `squid.ALLOWLIST` directly:

```lua
squid.set_allowed("player", true)
squid.ALLOWLIST.player = false
```

Modify entries in the existing `squid.ALLOWLIST` table. Do not replace the table itself, because Squid's implementation holds a reference to the original table.

A string in `data_or_tag` supplies the tag unless an explicit `tag` is provided. Strings in this argument are never appended as `Data:`, including when the explicit tag takes priority. Put string payloads in the message or a table, such as `{ detail = "Hello World" }`. Tables are pretty-printed. Other non-nil, non-string data (including `false`) use `tostring()`.

The following tags are allowed by default. You can disable them, but Squid continues to use their names:

- `none`: the default when no tag is provided.
- `squid`: Squid's own informational and warning messages.
- `error`: error logs.
- `crash`: crash logs.

## Instantiating

Squid can be conveniently used as internal logger module for various other Defold modules, e.g.:
* [Pigeon](https://github.com/paweljarosz/pigeon) by Paweł Jarosz
* [Defold Saver](https://github.com/Insality/defold-saver) by Insality
* [Defold Event](https://github.com/Insality/defold-event) by Insality

Create new instance with optional tag assigned (`none` by default) initially allowed or not:
```lua
local is_allowed = true
self.player_logger = squid.new("player", is_allowed)
```

Use colon-style logging methods with the created instance:
```lua
self.player_logger:info("Logger with 'player' tag")
```

Existing `squid.new()` call shapes remain supported. Omitting `is_allowed` preserves the tag's current allowlist entry, and `instance:log(message)` defaults to `squid.INFO`.

## Library adapters: get_logger

`squid.get_logger(tag, is_allowed, stack_level)` creates a small logger table with `trace`, `debug`, `info`, `warn`, and `error`. Every method accepts both dot and colon calls with `message[, data]`, including detached callbacks:

```lua
local logger = squid.get_logger("pigeon", true)
logger:info("Pigeon initialized")
logger.debug("Message dispatched", { id = "player_ready" })
local warn = logger.warn
warn("No subscriber")

-- Pass the adapter to Pigeon:
pigeon.set_dependency_module_log(logger, "pigeon")
```

The first argument is treated as `self` when it is a table. Use a string or number for the message, and pass tables as the optional data argument. The tag defaults to `"none"`. The setting `is_allowed` defaults to `false` and updates the shared allowlist. Pass `true` to enable the tag when allowlist filtering is active.

For libraries accepting a logger such as Saver or Event:

```lua
saver.set_logger(squid.get_logger("saver", true))
event.set_logger(squid.get_logger("event", true))
```

## Source locations and stack levels

In debug builds, static logging methods and `squid.new()` methods default to `squid.STACK_DEFAULT` (`3`), which reports their direct caller. Pass an optional trailing `stack_level` to select a higher caller when using a wrapper. Keep `nil` placeholders for omitted arguments:

```lua
local function log_event(message, data)
    squid.info(message, data, "main", squid.STACK_WRAPPER)
end
log_event("Player ready", { id = 42 }) -- reports this line, outside log_event

squid.log("Direct call", squid.INFO, nil, "main", squid.STACK_DEFAULT)
```

The library adapter defaults to `squid.STACK_WRAPPER` (`4`), matching the Witchcrafter fork: it skips one consumer/helper frame above the adapter. If calling its methods directly, choose `STACK_DEFAULT` when creating it:

```lua
local logger = squid.get_logger("main", true, squid.STACK_DEFAULT)
logger:info("Direct adapter call") -- reports this line
```

Each additional wrapper requires one more level. The configured level is passed to `debug.getinfo`. If you need predictable stack frames, prefer to use ordinary calls rather than calls from a logger , since Lua may remove tail-call frames. Stack levels affect source locations only.

---

# Configuration

Squid configuration can be set with user's custom one with `squid.set_config(your_config)`.
It has to be compatible with SquidConfig (you can use Lua Language Server to check it too).
You can get current configuration using `squid.get_config()`.

Get current configuration:
```lua
local my_config = squid.get_config()
```

Set new configuration:
```lua
my_config.is_printing = false
squid.set_config(my_config)
```

Squid uses `squid_config.lua` file for configuration with default values taken from `game.project`, if configured:
Add squid configuration at the end of the `game.project` file manually in any text editor:

```lua
[squid]
app_catalog = squid_app_catalog
log_file_name = squid_log_file
log_file_extension = log
is_enabled = 1
is_enabled_in_release = 1
is_printing = 1
is_saving = 1
is_adding_timestamp = 1
is_using_allowlist = 1
days_to_delete_logs = 7
min_log_level = 1
unsaved_logs_buffer = 30
max_data_length = 1000
max_data_depth = 5
```

It can be then defined in `game.project` editor in Defold.

### Configuration

| Entry | Default | Type | Description |
|-|-|-|-|
| **app_catalog** | `squid_app_catalog` | *[string]* | Name of the catalog where logs are saved. Native platforms, including Linux, pass this name unchanged to Defold's `sys.get_save_file()`. Squid does not add a `config/` prefix. For HTML5 it is only used as a filename prefix. |
| **log_file_name** | `squid_log_file` | *[string]* | Name of the file where logs are saved. Full file name is `<log_file_name>_<optional_timestamp>.<log_file_extension>`. |
| **log_file_extension** | `log` | *[string]* | Extension for the file where logs are saved. |
| **is_enabled** | 1 | *[0/1]* | Logging is disabled/enabled |
| **is_enabled_in_release** | 1 | *[0/1]* | Logging is disabled/enabled in release |
| **is_printing** | 1 | *[0/1]* | Logs printing to console is disabled/enabled |
| **is_saving** | 1 | *[0/1]* | Logs saving to file is disabled/enabled |
| **is_adding_timestamp** | 1 | *[0/1]* | Will/won't add a timestamp as a suffix to log file name in format `_YYYY-MM-DD_hh_mm`. If timestamps are not added to file names, squid will appends logs to the very same file (until name is the same) and will not delete old files (because it is based on file name timestamp). |
| **is_using_allowlist** | 1 | *[0/1]* | Will/won't check tags against their state in allowlist |
| **days_to_delete_logs** | 7 | *[integer]* | Amount of days after which old logs are deleted from app_catalog, e.g if set to 7, logs older than 7 days will be deleted on next `squid.init()` call, 0 means previous logs will be always deleted |
| **min_log_level** | 1 | *[integer]* | Minimum logging level, where: 1 = TRACE, 2 = DEBUG, 3 = INFO, 4 = WARNING, 5 = ERROR |
| **unsaved_logs_buffer** | 30 | *[integer]* | Automatically save when the number of buffered entries exceeds this threshold and `is_saving` is enabled. A value of 30 triggers saving at 31 buffered entries. The buffer includes internal Squid messages and is cleared after a successful save. This is a count threshold, not a time interval. |
| **max_data_length** | 1000 | *[integer]* | Maximum length of a data string |
| **max_data_depth** | 5 | *[integer]* | Maximum depth of a data table |

Note:

*[0/1]* might be replaced with boolean checkboxes when [it will be possible in Defold with this issue solved](https://github.com/defold/defold/issues/9981).

---

# API

| Public Member | Type | Description | Purpose |
|-|-|-|-|
| Squid.TRACE | integer | (1) trace logging level constant | Read-only |
| Squid.DEBUG | integer | (2) debug logging level constant | Read-only |
| Squid.INFO | integer | (3) info logging level constant | Read-only |
| Squid.WARN | integer | (4) warn logging level constant | Read-only |
| Squid.ERROR | integer | (5) error logging level constant | Read-only |
| Squid.STACK_DEFAULT | integer | (3) source stack level for direct logging calls | Read-only |
| Squid.STACK_WRAPPER | integer | (4) source stack level for one wrapper. Default value for `get_logger` | Read-only |
| Squid.ALLOWLIST | table | Shared list of allowed tags (pairs tag[string] - is_allowed[boolean]) | Modify entries directly or via .set_allowed(). Do not replace the table! |

## Static Functions

Sign ? after name marks optional parameters:

---
### Squid.init()
Initialize Squid for error and crash handling and logging

---
### Squid.set_allowed(tag, is_allowed)
Enable or disable logging for a tag when allowlist filtering is active
|  | name | type | description |
|-|-|-|-|
| param | tag | string | Tag to change
| param | is_allowed | boolean | True if tag should be logged, false otherwise

---
### Squid.trace(message, data_or_tag, tag, stack_level)
Log TRACE level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.debug(message, data_or_tag, tag, stack_level)
Log DEBUG level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.info(message, data_or_tag, tag, stack_level)
Log INFO level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.warn(message, data_or_tag, tag, stack_level)
Log WARN level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.error(message, data_or_tag, tag, stack_level)
Log ERROR level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.log(message, level, data_or_tag, tag, stack_level)
---Log message with provided level, message, data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string\|number | Message to log
| param | level? | integer | Log level (if not provided, using Squid.INFO by default)
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority
| param | stack_level? | integer | Source stack level in debug builds. Defaults to `Squid.STACK_DEFAULT` (3)

---
### Squid.save_logs()
Explicitly save buffer of unsaved logs to a file
|  | name | type | description |
|-|-|-|-|
| return | | boolean | True if saved logs succesfully, false otherwise

---
### Squid.set_error_callback(callback)
Set a callback invoked after Squid logs and saves a Lua error. Missing error fields are logged as empty strings and the callback receives the original values.
|  | name | type | description |
|-|-|-|-|
| param | callback | fun(source: string?, message: string?, traceback: string?) | Error callback function

---
### Squid.final()
Finalize Squid logging - check for crashes and saved all unsaved buffered logs

---
### Squid.get_config()
Get Squid configuration
|  | name | type | description |
|-|-|-|-|
| return | | SquidConfig | User configuration table compatible with SquidConfig

---
### Squid.set_config(config)
Set and use user configuration
|  | name | type | description |
|-|-|-|-|
| param | config | SquidConfig | User configuration table compatible with SquidConfig

---
### Squid.new(tag, is_allowed)
Create a new instance of the Squid logger
|  | name | type | description |
|-|-|-|-|
| param | tag? | string | Optional tag used for all logs when invoked within this instance
| param | is_allowed? | boolean | Optional initial allowlist state. When omitted, it preserves the tag's current entry

Instance logging signatures are `instance:trace/debug/info/warn/error(message, data?, stack_level?)` and `instance:log(message, level?, data?, stack_level?)`. The default level for `log` is `Squid.INFO`. The default stack level is `Squid.STACK_DEFAULT`. Existing lifecycle methods (`init`, `save_logs`, `final`) and `set_allowed` remain available.

---
### Squid.get_logger(tag, is_allowed, stack_level)
Create an adapter for external libraries with dot/colon-compatible `trace`, `debug`, `info`, `warn`, and `error` methods.

|  | name | type | description |
|-|-|-|-|
| param | tag? | string | Tag used by all methods. Defaults to `"none"` |
| param | is_allowed? | boolean | Initial shared allowlist state. Defaults to `false` |
| param | stack_level? | integer | Defaults to `Squid.STACK_WRAPPER` (4). Use `Squid.STACK_DEFAULT` (3) for direct adapter calls |
| return | | SquidLogger | Logger with `logger.info(message, data?)` / `logger:info(message, data?)` call shapes, likewise for the other four levels |

Use the module-level `squid.init()`, `squid.save_logs()` and `squid.final()` for lifecycle management when using this adapter.

---

# Thanks

Squid is heavily inspired by [Log](https://github.com/subsoap/log) and [Err](https://github.com/subsoap/err) by Subsoap and [Defold Log](https://github.com/Insality/defold-log) by Insality and uses and iterates over some of their solutions. Squid tries to be compatible with both APIs for easier replacements.

If you like this module, you can show appreciation by supporting them. Insality is running [Github Sponsors](https://github.com/sponsors/insality), Ko-Fi, etc and [Subsoap create awesome games](https://www.subsoap.com/).

You can also support me here via [Github Sponsors](https://github.com/sponsors/paweljarosz), [Ko-Fi](https://ko-fi.com/witchcrafter) or [Patreon](https://www.patreon.com/witchcrafter_rpg) ^^

# Changelog

### 1.0
* First public version release.

### 1.1
* Removed Immutable dependency.
* Changed final message about no crashes to more friendly:
(e.g. ```INFO:   [squid]: [14:47:48] squid/squid.lua:122: No crashes, no dump found.```)
* Added functions to get and set new squid configuration.
* Improved documentation.

### 1.2
* Fixed code address nesting level when using instantiated squid logger.
* Improved documentation and example script, added API documentation.
* Added message when saving logs and crashes with location of the saved file:
(e.g. ```INFO:   [squid]: [14:47:48] squid/squid.lua:122: Succesfully saved at: 
 Data: /home/pawel/snap/steam/common/.config/squid_app_catalog/squid_log_file_2025-01-20_22_32.txt```)
* Added default level to plain squid.log() function set as squid.INFO when no level is provided by user.
* Fixed Lua annotations when using instantiated squid logger.
* Fixed printing condition not working issue.

### 1.3

**Upgrading from 1.2:** Existing logging calls should remain valid, because the new parameters `stack_level` are optional and added as trailing-parameters, so without specifying them, you will stick with the default behaviour (`3`, as in 1.2.)

But some behavior changes can affect existing projects:

* `squid.new(tag)` no longer sets the tag's allowlist entry to `false` when `is_allowed` is omitted. It preserves the current entry. This includes the default `"none"` tag used by `squid.new()`. Pass `false` explicitly to keep the previous behavior.
* A string passed as `data_or_tag` is no longer included in `Data:`. If an explicit tag is also passed, the string is not logged at all. If you want to pass text as data, move it into the message or a table.
* On Linux, Squid no longer prefixes `app_catalog` with `config/` before calling `sys.get_save_file()`. New logs can therefore be written in a different location. Existing logs will not be migrated.
* Log text has changed: string tags are no longer duplicated as `Data:`, `false` data is now included, and save paths and errors appear in the message. Update any tools that was parsing the old format.

Additionally:

* Added `get_logger(tag, is_allowed?, stack_level?)` with dot/colon-compatible methods for Pigeon, Saver and other libraries.
* Added `STACK_DEFAULT = 3`, `STACK_WRAPPER = 4`, and optional trailing `stack_level` arguments for source locations in static and instance logging methods. (mentioned above)
* Fixed string tags appearing as `Data:`. Tables and non-string values (including `false`) will still be loggable data.
* Made error-handler fields `nil`-safe and embedded save paths and save-failure details in the message text.
* The shared public allowlist and existing call shapes are kept, with `new()` preserving a tag's state when `is_allowed` is omitted and `instance:log()` defaulting to INFO.
* Updated API documentation and the example, and added a standalone Lua regression suite.

# License

MIT

Copyright 2024-2026 Paweł Jarosz

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
