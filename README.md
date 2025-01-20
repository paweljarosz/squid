![](media/Squid-hero.png)

# SQUID 🦑

**Squid** is a standalone injectable system for saveable logging of user logs, errors and crashes for Defold.

License: MIT

Copyright 2024-2025 Paweł Jarosz

---

## Defold dependency:

You can add Squid as a dependency to Defold. Open your `game.project` file and add the following link as an entry in the `Dependencies` under the `Project` section. Current version is 1.2: 

`https://github.com/paweljarosz/squid/archive/refs/tags/1.2.zip`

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
squid.info( "My Info Message   ", "main")                   -- with string data only (used as tag too)
squid.warn( "My Warning Message", "Hello World", "main")    -- with string data and tag ("main" tag is used as tag here)
squid.error("My Error Message  ", vmath.vector3(1), "main") -- with non-string data and tag
squid.log("My Other VIP Message", 6)                        -- Or generic logging function with own logging level
```

It is ok to print directly numbers or other data too if they can be concatenated to string:
```lua
squid.warn(1.0)
squid.warn(vmath.vector3(1))
squid.warn(msg.url())
squid.warn(type(1))
squid.warn(hash "test")
```

You can explicitly save any unsaved buffered logs to a file at any time (logs are saved automatically anyway, in batch, every X logs if configured in game.project):
```lua
squid.save_logs()
```

If squid.final() is called (in final() preferably) it checks for crash dumps and saves all unsaved buffered logs:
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

Tags are used for easier searching in logs. You can enable/disable tags using `squid.set_allowed(tag, is_allowed)`.
List of allowed tags is also publicly available as: `squid.ALLOWLIST`, so you can change it freely without API.

There are few tags used internally by squid - you can disable them, but please do not change them:

```lua
Squid.ALLOWLIST = {
	none = true,	-- custom default tag used if no tag is defined for given log
	squid = true,	-- internal tag used for some informations and warnings
	error = true,	-- tag used for error logs
	crash = true,	-- tag used for crash logs
}
```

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

Use all API function with the created instance:
```lua
self.player_logger:info("Logger with 'player' tag")
```

If you want to use Squid with Pigeon use:
```lua
pigeon.set_dependency_module_log( squid )
```

If you want to use Squid with Saver or Event use (they works with instantiated loggers):
```lua
saver.set_logger( squid.new("saver", true) )
event.set_logger( squid.new("event", true) )
```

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
| **app_catalog** | `squid_app_catalog` | *[string]* | Name of the catalog where file with logs is saved. Parent directory is the save file directory given by Defold sys API. It is operating system specific and is typically located under the user's home directory .e.g. `%appdata%` for Windows. For Linux it is aditionally prefixed with `config/`, so usually `~/config/`. For HTML5 it is only used as a prefix. |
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
| **unsaved_logs_buffer** | 30 | *[integer]* | Amount of logs that are buffered internally before saving automatically in batch to a log file, e.g. if set to 30, every 30 logs the automatic saving will be invoked and buffered logs will be cleared from memory |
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
| Squid.ALLOWLIST | table | Public list of allowed tags (pairs tag[string] - is_allowed[boolean]) | Can be modified directly of via .set_allowed() |

## Static Functions

Sign ? after name marks optional parameters:

---
### Squid.init()
Initialize Squid for error and crash handling and logging

---
### Squid.set_allowed(tag, is_allowed)
Set if logs should be saved to file
|  | name | type | description |
|-|-|-|-|
| param | tag | string | Tag to change
| param | is_allowed | boolean | True if tag should be logged, false otherwise

---
### Squid.trace(message, data_or_tag, tag)
Log TRACE level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.debug(message, data_or_tag, tag)
Log DEBUG level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.info(message, data_or_tag, tag)
Log INFO level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.warn(message, data_or_tag, tag)
Log WARN level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.error(message, data_or_tag, tag)
Log ERROR level message with optional data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.log(message, level, data_or_tag, tag)
---Log message with provided level, message, data and tag
|  | name | type | description |
|-|-|-|-|
| param | message | string|number | Message to log
| param | level? | integer | Log level (if not provided, using Squid.INFO by default)
| param | data_or_tag? | any | Optional non-string data to log or tag if string provided
| param | tag? | string | Optional tag string, if provided, used instead of `data_or_tag` string as a matter of priority

---
### Squid.save_logs()
Explicitly save buffer of unsaved logs to a file
|  | name | type | description |
|-|-|-|-|
| return | | boolean | True if saved logs succesfully, false otherwise

---
### Squid.set_error_callback(callback)
Explicitly save buffer of unsaved logs to a file
|  | name | type | description |
|-|-|-|-|
| param | callback | fun(source: string, message: string, traceback: string) | Error callback function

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
| param | is_allowed? | boolean | Optional flag to set if instance's tag is allowed to be logged initially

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

# License

MIT

Copyright 2024-2025 Paweł Jarosz

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
