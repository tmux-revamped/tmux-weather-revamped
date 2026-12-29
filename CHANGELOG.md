# Changelog

## [3.1.0](https://github.com/tmux-revamped/tmux-weather-revamped/compare/v3.0.1...v3.1.0) (2026-12-29)

### Bug Fixes

* **ci:** keep node_modules out of coverage gate ([5d7bbbf](https://github.com/tmux-revamped/tmux-weather-revamped/commit/5d7bbbf1423fbee916f241bc1034feec58b0822d))
* offer no file after a fish option's value ([ae8d955](https://github.com/tmux-revamped/tmux-weather-revamped/commit/ae8d955ac1a24b4da1e442e428d3e6a2390a3ad2))

### Features

* draw shorter weather forms on narrow clients ([0faf4fb](https://github.com/tmux-revamped/tmux-weather-revamped/commit/0faf4fb6a05cae5b8de988f30ff1aa32c93cdd23))
* drop detail placeholders on narrow clients ([f37be98](https://github.com/tmux-revamped/tmux-weather-revamped/commit/f37be98e37daee73f2b453ef3e52821d6dbf207f))

## [3.0.1](https://github.com/tmux-revamped/tmux-weather-revamped/compare/v3.0.0...v3.0.1) (2026-12-01)

### Bug Fixes

* meet the family's lint and test rules ([094a239](https://github.com/tmux-revamped/tmux-weather-revamped/commit/094a239572471cd9847161407415282d599f5936))

## [3.0.0](https://github.com/tmux-revamped/tmux-weather-revamped/compare/v2.0.3...v3.0.0) (2026-11-19)

* feat!: rewrite the plugin in POSIX sh ([2ceb539](https://github.com/tmux-revamped/tmux-weather-revamped/commit/2ceb5397dd0173956c48233595f3768f1d72132a))

### BREAKING CHANGES

* the script moved from src/weather.sh to
bin/weather-revamped, so a status line or a binding that calls
src/weather.sh by hand must call bin/weather-revamped status NAME, or
the matching command. The options @tmux-weather-location, -locations,
-units, -hide-units, -alerts, -alert-url, -popup-key and -refresh-key
are now @weather_revamped_location, _locations,_units, _hide_units,
_alerts,_alert_url,_popup_key and_refresh_key.
@tmux-weather-interval is now @weather_revamped_fetch_minutes, still
in minutes, default 15, and zero is refused;
@weather_revamped_interval stays the tick of the options mode. The
refresh key runs in the background and prints nothing. The
doctor command prints the family's rows. bash is no longer required.
A tmux option set to nothing now means its default, where a tint or
a stale colour set to nothing used to print nothing.

## [2.0.3] - 2026-11-17

### Fixed

* `prefix + M-w` showed the forecast card for an instant and closed it: the
  popup ended with the command that printed the card. The card now stays until
  Enter.

## [2.0.2] - 2026-11-16

### Fixed

* A popup opened from a checkout path holding a `#`, or for a place
  holding one, ran the wrong command, because the popup command doubled the
  `#` and tmux 3.6 and later expand no format there. The command now writes each `#` through `printf '%b'`, so
  it reads the same on every tmux version.

## [2.0.1] - 2026-10-27

### Fixed

* On bash 5.2 and later, a location holding `&` or a backslash produced a wrong
  alert URL, because an unquoted `&` in a replacement stands for the matched
  text. The location is now inserted verbatim.
* The README documented `@weather_revamped_enable_logging`, which nothing
  reads, because the weather script never loads the error logger. The option
  is no longer listed.
* Switching from options mode back to jobs mode left the background process
  running. Jobs mode now releases it, and it exits on its next tick.

## [2.0.0] - 2026-10-17

### Added

* `@weather_revamped_umbrella_text` accepts a `{chance}` token, replaced by
  the rain chance, so the hint can read `54%` instead of a fixed glyph.
* `@weather_revamped_render 'options'` replaces the `#()` calls with tmux
  option reads, written by one background process per server every
  `@weather_revamped_interval` seconds, 60 by default, so the values change together.
* `@weather_revamped_fixed_width 'on'` pads the temperature to five characters,
  and `@weather_revamped_temp_width` sets the width directly.

### Changed

* **Breaking:** the detail popup is now bound to `prefix + M-w` by default, the
  key the family allocation gives this plugin, where it used to stay unbound
  until `@tmux-weather-popup-key` was set. Set the option to `off` to keep it
  unbound. The refresh key stays opt-in behind `@tmux-weather-refresh-key`.
* The options-mode background process reads every option it needs in one tmux
  call per tick, sends its cache writes and published values in a second, and
  keeps its functions out of the environment of the commands it runs. Options
  mode ticks every `@weather_revamped_interval` seconds, 60 by default.
* `#{weather_condition_tint}` has a default color per condition instead of
  rendering empty, and an empty option turns one off.
* The condition icons are Material Design weather glyphs, which read more
  clearly at status-bar size than the Weather Icons set.

### Fixed

* In options mode, running the entry point a second time, as two overlapping
  config reloads do, found no placeholders left in the status line and
  published nothing, which froze every value. A metric whose option read is
  already on the status line now counts as used.
* Every placeholder rendered empty. The full wttr.in JSON, about 40 KB, was
  stored in a tmux option, and tmux refuses a set command over about 15 KB, so
  the cache never filled. The fetch now keeps only the fields the plugin reads,
  in their original order, about 9 KB.
* The compacted cache kept only the first field on each line, so an hourly
  entry written on one line lost its dew point and rain chance. Every field on
  a line is now kept.
* A `#` in the wttr.in condition text or in an alert line reached the status
  line as a tmux format, so `#(...)` in a response ran a command. Every `#` in
  that text is now doubled and renders as itself.
* In options mode each published placeholder ran its own staleness check in
  a subshell, so a stale reading started one fetch per placeholder. The tick
  now checks once and renders every placeholder from the same cache.
* The detail popup put the location into its shell command unquoted, so a
  multi-word location such as `New York` opened the card for `New`, and shell
  metacharacters in a location ran. The command is now quoted.
* The README documented `@tmux-weather-format`, which nothing reads since the
  fetch moved to the wttr.in JSON reading. The option is no longer listed.
* A failed fetch overwrote the stored prior pressure with the current one, so
  `#{weather_pressure_trend}` showed steady after every outage. The prior
  pressure now moves only when a fetch succeeds.
* On bash 5.2 and later, an `&` in the plugin path was replaced by the
  placeholder text when the entry point rewrote the status line, so the
  dispatcher path was wrong. The replacement is now quoted.
* The popup and refresh keys ran the plugin path unquoted, so a plugin
  directory containing a space or `'` broke both keys. The path is now quoted.

## [1.3.0] - 2026-06-30

### Added

* One background fetch now pulls the full reading. The worker requests the
  wttr.in `j1` JSON once and the hot path derives every placeholder from the
  cached document, with no second request and no temp files. New placeholders:
  `#{weather_feels_like}`, `#{weather_wind}`, `#{weather_humidity}`,
  `#{weather_pressure}`, `#{weather_pressure_trend}`, `#{weather_precip}`,
  `#{weather_rain_chance}`, `#{weather_umbrella}`, `#{weather_uv}`,
  `#{weather_uv_color}`, `#{weather_dew_point}`, `#{weather_dew_comfort}`,
  `#{weather_moon}`, `#{weather_sunrise}`, `#{weather_sunset}`,
  `#{weather_forecast}`, `#{weather_today_high}`, `#{weather_today_low}`,
  `#{weather_tomorrow_high}`, `#{weather_tomorrow_low}`,
  `#{weather_condition_tint}`, and `#{weather_stale_color}`.
* UV index bands with per-band colors, and a dew-point comfort word, both parsed
  from the same reading.
* A barometric pressure trend mark that compares the latest reading against the
  previous fetch.
* Multiple locations via `@tmux-weather-locations`, a `;`-separated list. Each
  location runs its own background worker into its own cache option, and every
  placeholder accepts a location name as an argument.
* An opt-in severe-weather alert badge, off by default. Set
  `@tmux-weather-alerts` and `@tmux-weather-alert-url` to fetch a second endpoint
  in its own worker and surface `#{weather_alert}`.
* A detail popup built from the cached reading, bound to `@tmux-weather-popup-key`
  when set, plus a force-refresh key via `@tmux-weather-refresh-key`.
* A `doctor` subcommand that reports tooling, configuration, and which fields the
  current reading yields.

### Changed

* The single fetch now requests the `j1` JSON document instead of a one-line
  format string, which is what lets one request carry feels-like, wind,
  humidity, sun and moon times, UV, dew point, pressure, precipitation, and the
  tomorrow forecast together. `#{weather}` and `#{weather_temp}` are unchanged on
  screen, derived from the JSON.

## [1.2.0] - 2026-06-23

### Added

* `@tmux-weather-hide-units` drops the C or F unit letter from `#{weather_temp}`
  for a tighter status bar (upstream tmux-weather PR #4).

### Fixed

* A place name with spaces, like `New York`, now builds a valid request URL
  instead of breaking on the bare space (upstream tmux-weather #14).
* Temperature parsing no longer depends on the awk locale. The optional degree
  mark was matched as a multibyte literal, which failed under a byte-oriented
  awk such as mawk and dropped readings that had no degree symbol. The pattern
  now uses a portable character class.

### Changed

* Reviewed the upstream `ilya-manin/tmux-weather` issues. The leading plus on a
  positive temperature is already stripped (#13), an empty location already
  auto-detects by IP (PR #16), and the background-fetch design already avoids the
  "no server running" startup spam (#18).

## [1.1.0] - 2026-06-20

### Added

* The `#{weather_color}` and `#{weather_icon}` placeholders, which color and
  icon the reading by temperature band. Bands range from freezing through
  very_hot, each with a configurable color and icon, parsed from the cached
  value with no extra fetch.

## [1.0.0] - 2026-06-19

### Added

* The `#{weather}` placeholder, backed by wttr.in.
* Non-blocking design: `curl` runs with a hard timeout inside a background worker
  and the status line reads a cached tmux user-option, with no temp files.
* Configurable location, units, one-line format, and fetch interval.
* A failed fetch keeps the last good reading on screen.
