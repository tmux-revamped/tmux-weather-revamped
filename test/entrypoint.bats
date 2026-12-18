#!/usr/bin/env bats

# shellcheck source=test/server_helpers.bash
source "${BATS_TEST_DIRNAME:-.}/server_helpers.bash"

bats_require_minimum_version 1.5.0

everything() {
  local options
  options=$(tmux show-options -g)
  grep -vE '@weather_revamped_(value_|alert_)|@weather_revamped_[A-Za-z_]+_(ok_ts|pressure_prev) ' <<<"${options}"
  tmux list-keys
}

@test "entrypoint - git tracks the entry point and the tool as executable" {
  # Arrange
  local modes

  # Act
  modes=$(git -C "${ROOT}" ls-files --stage -- weather-revamped.tmux bin/weather-revamped)

  # Assert
  run awk '$1 != "100755" { bad++ } END { print NR ":" bad + 0 }' <<<"${modes}"
  [[ "${output}" == "2:0" ]]
}

@test "entrypoint - loading binds the popup on M-w and turns the placeholder into its job, which shows the weather" {
  # Arrange
  local keys
  tmux set-option -g @revamped_breakpoints off
  tmux set-option -g status-right '#{weather} end'

  # Act
  load_plugin

  # Assert
  keys=$(prefix_keys)
  run grep -c -x 'M-w' <<<"${keys}"
  [[ "${output}" == "1" ]]
  run tmux show-option -gqv status-right
  [[ "${output}" == "#('${ROOT}/bin/weather-revamped' status weather) end" ]]
  wait_for host_shows $'Partly cloudy +18\xc2\xb0C end'
}

host_walk() {
  while [[ "$#" -ge 2 ]]; do
    command tmux -S "${HOST}" resize-window -t host -x "$1"
    wait_for host_shows "$2" && printf '%s|' "$1"
    shift 2
  done
}

@test "entrypoint - a client draws the full, medium and compact forms as its width crosses the breakpoints" {
  # Arrange
  tmux set-option -g @weather_revamped_medium 'weather temp'
  tmux set-option -g @weather_revamped_compact weather
  tmux set-option -g status-right '[#{weather}][#{weather_temp}][#{weather_humidity}]'
  load_plugin

  # Act
  run host_walk 250 $'[Partly cloudy +18\xc2\xb0C][18\xc2\xb0C][65]' 150 $'[Partly cloudy +18\xc2\xb0C][18\xc2\xb0C][]' 90 $'[\xf3\xb0\x96\x90 18\xc2\xb0][][]'

  # Assert
  [[ "${output}" == "250|150|90|" ]]
}

@test "entrypoint - a client draws the full, medium and compact forms of the short placeholders" {
  # Arrange
  tmux set-option -g @weather_revamped_medium 'weather temp wind sunrise'
  tmux set-option -g @weather_revamped_compact 'weather temp wind sunrise'
  tmux set-option -g status-right '[#{weather_temp}][#{weather_wind}][#{weather_sunrise}]'
  load_plugin

  # Act
  run host_walk 250 $'[18\xc2\xb0C][11km/h NW][06:00 AM]' 150 $'[18\xc2\xb0C][11km/h NW][06:00 AM]' 90 $'[18\xc2\xb0][11][06:00 AM]'

  # Assert
  [[ "${output}" == "250|150|90|" ]]
}

@test "entrypoint - loading twice changes nothing" {
  # Arrange
  local before after
  tmux set-option -g status-right '#{weather} end'
  load_plugin
  wait_for host_shows $'Partly cloudy +18\xc2\xb0C end'
  before=$(everything)

  # Act
  load_plugin

  # Assert
  after=$(everything)
  [[ "${before}" == "${after}" ]]
}

@test "entrypoint - a condition that holds a tmux format is shown as text" {
  # Arrange
  answer_says 'Rain #S'
  tmux set-option -g status-right '#{weather} end'

  # Act
  load_plugin

  # Assert
  wait_for host_shows $'Rain #S +18\xc2\xb0C end'
}

@test "entrypoint - a key option set to nothing on a real server means its default" {
  # Arrange
  local keys
  tmux set-option -g @weather_revamped_popup_key ''

  # Act
  load_plugin

  # Assert
  keys=$(prefix_keys)
  run grep -c -x 'M-w' <<<"${keys}"
  [[ "${output}" == "1" ]]
}

@test "entrypoint - a checkout whose path holds a space, a quote, a hash and a percent sign loads, shows the weather and takes its key" {
  # Arrange
  local copy="${BATS_TEST_TMPDIR}/it's #1 50% plug in"
  tmux set-option -g @revamped_breakpoints off
  mkdir -p "${copy}"
  cp -R "${ROOT}/bin" "${ROOT}/lib" "${ROOT}/weather-revamped.tmux" "${copy}/"
  tmux set-option -g status-right '#{weather_temp} end'
  load_plugin "${copy}"
  wait_for host_shows $'18\xc2\xb0C end'

  # Act
  press C-b M-w

  # Assert
  wait_for host_shows "Press Enter to close."
  host_shows "Humidity"
}

@test "entrypoint - an answer of the size wttr.in sends is stored whole and shown" {
  # Arrange
  cp -f "${BATS_TEST_DIRNAME}/fixtures/wttr-london-full.j1.json" "${BATS_TEST_TMPDIR}/answer"
  tmux set-option -g @revamped_breakpoints off
  tmux set-option -g status-right '#{weather} #{weather_tomorrow_low} end'

  # Act
  load_plugin

  # Assert
  wait_for host_shows $'Clear +10\xc2\xb0C 7 end'
  stored_has '"mintempF":"40","uvIndex":"0"'
}

@test "entrypoint - an alert too long for one tmux command leaves the reading stored and the last alert in place" {
  # Arrange
  awk 'BEGIN { for (i = 0; i < 20000; i++) { printf "x" } printf "\n" }' >"${BATS_TEST_TMPDIR}/alert"
  stand_in curl 'case "$*" in
*wttr.in*) cat "'"${BATS_TEST_TMPDIR}"'/answer" ;;
*) cat "'"${BATS_TEST_TMPDIR}"'/alert" ;;
esac'
  setting alerts on
  setting alert_url 'https://github.com/tmux-revamped/tmux-weather-revamped/{loc}'
  setting alert_auto 'Old warning'
  tmux set-option -g status-right '#{weather} #{weather_alert} end'

  # Act
  load_plugin

  # Assert
  wait_for host_shows $'Partly cloudy +18\xc2\xb0C Old warning end'
}

@test "entrypoint - a default key someone else holds is left alone, and one the person names is bound" {
  # Arrange
  local table
  tmux bind-key -T prefix M-w display-message taken
  load_plugin
  table=$(tmux list-keys -T prefix)
  run grep -c 'M-w  *display-message taken' <<<"${table}"
  [[ "${output}" == "1" ]]
  run grep -c 'weather-revamped' <<<"${table}"
  [[ "${output}" == "0" ]]
  tmux bind-key -T prefix x display-message taken-too
  setting popup_key x

  # Act
  load_plugin

  # Assert
  table=$(tmux list-keys -T prefix)
  run grep -c 'weather-revamped. popup' <<<"${table}"
  [[ "${output}" == "1" ]]
}

@test "entrypoint - a key set to off binds nothing" {
  # Arrange
  local table
  setting popup_key off

  # Act
  load_plugin

  # Assert
  table=$(tmux list-keys -T prefix)
  run grep -c 'weather-revamped' <<<"${table}"
  [[ "${output}" == "0" ]]
}

@test "entrypoint - a value of several lines in every option the loader reads keeps apply working and turns the placeholder into its published option" {
  # Arrange
  local loaded loaded_names several=$'/ 8%\n/System/Volumes/VM 3%\n/x 1%'
  loaded_names=$(sh -c '. "$1/lib/state.sh" && printf "%s\n" "${WEATHER_REVAMPED_SETTINGS}" | cut -f 1 && printf "%s\n" ${WEATHER_REVAMPED_LIVE:-}' sh "${ROOT}")
  while IFS= read -r loaded; do
    case "${loaded}" in
    '' | *key* | render) continue ;;
    *) tmux set-option -g "@weather_revamped_${loaded}" "${several}" ;;
    esac
  done <<<"${loaded_names}"
  tmux set-option -g @revamped_breakpoints "${several}"
  tmux set-option -g @weather_revamped_render options
  tmux set-option -g status-right '#{weather} end'

  # Act
  tmux run-shell "'${ROOT}/weather-revamped.tmux' >'${BATS_TEST_TMPDIR:?}/apply.out' 2>&1; echo \$? >'${BATS_TEST_TMPDIR}/apply.code'"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/apply.code" "${BATS_TEST_TMPDIR}/apply.out"
  [[ "${output}" == "0" ]]
  run tmux show-option -gqv status-right
  [[ "${output}" == '#{?#{e|>=:#{client_width},200},#{E:@weather_revamped_out_weather},#{?#{e|>=:#{client_width},120},,}} end' ]]
}

@test "entrypoint - a stored alert of several lines leaves every stored field of its place in place" {
  # Arrange
  tmux set-option -g @weather_revamped_alert_London $'Storm\nwarning'
  tmux set-option -g @weather_revamped_value_London '"temp_C":"18"'
  tmux set-option -g @weather_revamped_value_London_ts 1000000
  local script="${BATS_TEST_TMPDIR}/recall.sh"
  printf '%s\n' "REVAMPED_LIB='${ROOT}/lib'" ". '${ROOT}/lib/weather.sh'" 'weather_revamped_place London' 'weather_revamped_recall' "printf '[%s][%s][%s]' \"\${WEATHER_REVAMPED_VALUE_TS}\" \"\${WEATHER_REVAMPED_ALERT}\" \"\${WEATHER_REVAMPED_VALUE}\"" >"${script}"

  # Act
  tmux run-shell "sh '${script}' >'${BATS_TEST_TMPDIR}/recall.out' 2>&1"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/recall.out"
  [[ "${output}" == $'[1000000][Storm\nwarning]["temp_C":"18"]' ]]
}

@test "entrypoint - a status line of several lines keeps them and has its placeholder replaced" {
  # Arrange
  tmux set-option -g status-right $'a\n#{weather} \\n\nb'

  # Act
  tmux run-shell "'${ROOT}/weather-revamped.tmux' >'${BATS_TEST_TMPDIR}/apply.out' 2>&1; echo \$? >'${BATS_TEST_TMPDIR}/apply.code'"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/apply.code" "${BATS_TEST_TMPDIR}/apply.out"
  [[ "${output}" == "0" ]]
  run tmux -u show-option -gqv status-right
  [[ "${output}" == $'a\n'*$' \\n\nb' ]]
  [[ "${output}" != *'#{weather}'* ]]
}

@test "entrypoint - a plan argument of several lines prints on one line and reaches tmux whole" {
  # Arrange
  local -a shell
  read -r -a shell <<<"${REVAMPED_TEST_SHELL:-sh}"
  local value=$'one\n"two" \\n' script="REVAMPED_LIB=\$1/lib; . \"\${REVAMPED_LIB}/weather.sh\"; WEATHER_REVAMPED_PLAN=; weather_revamped_emit set-option -g @several \"\$2\"; weather_revamped_lines; weather_revamped_json; weather_revamped_send; WEATHER_REVAMPED_PLAN=; weather_revamped_emit set-option -g @again \"\$2\"; weather_revamped_send_each"

  # Act
  TMUX="${TMUX_SOCKET},1,0" run "${shell[@]}" -c "${script}" sh "${ROOT}" "${value}"

  # Assert
  [[ "${lines[0]}" == 'set-option -g @several one\n"two" \\n' ]]
  [[ "${lines[1]}" == '{"bindings":[["set-option","-g","@several","one\n\"two\" \\n"]]}' ]]
  run tmux -u show-option -gqv @several
  [[ "${output}" == "${value}" ]]
  run tmux -u show-option -gqv @again
  [[ "${output}" == "${value}" ]]
}
