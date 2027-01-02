# Tests for `lib/disk.sh` and `bin/disk-check`. Sourced by tests/emce-toolbox.test.sh.

# dk_assert_note <text> <pct> <gb> <label>: asserts that the note carries
# `<pct>% (<gb> GB free)` in both the agent instruction and the user-facing
# note, and includes the prompt `Run machine-cleanup.`.
dk_assert_note() {
  local text=$1 figure="$2% ($3 GB free)" label=$4 sep=$'\n\n' first second
  assert_contains "$text" "$sep" "$label" || return 1
  first=${text%%"$sep"*}
  second=${text#*"$sep"}
  assert_contains "$first" "$figure" "$label (agent instruction)"
  assert_contains "$second" "$figure" "$label (user-facing note)"
  assert_contains "$second" '`Run machine-cleanup.`' "$label (prompt)"
}

test_disk_space_reads_posix_df() {
  . "$PLUGIN/lib/disk.sh" || return 1

  assert_eq "210564244 945540940" "$(
    printf '%s\n' \
      'Filesystem   1024-blocks      Used Available Capacity  Mounted on' \
      '/dev/disk3s5   971350180 734976696 210564244    78%    /System/Volumes/Data' | disk_space
  )" "macOS df -Pk output"

  assert_eq "75000000 475000000" "$(
    printf '%s\n' \
      'Filesystem     1024-blocks      Used Available Capacity Mounted on' \
      '/dev/nvme0n1p2   500000000 400000000  75000000      85% /home' | disk_space
  )" "Linux df -Pk output with reserved blocks"

  assert_eq "0 1000" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/disk1 1000 1000 0 100% /' | disk_space
  )" "zero available blocks"

  assert_eq "0 0" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      'map auto_home 0 0 0 100% /home' | disk_space
  )" "zero used and zero available"

  assert_eq "400 1000" "$(
    printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk1 1000 600 400 60%% /' | disk_space
  )" "last line without trailing newline"
}

test_disk_space_handles_spaces_and_wrapped_lines() {
  . "$PLUGIN/lib/disk.sh" || return 1

  assert_eq "400000 1000000" "$(
    printf '%s\n' \
      'Filesystem          1024-blocks   Used Available Capacity Mounted on' \
      '//server/my share       1000000 600000    400000      60% /home' | disk_space
  )" "filesystem with spaces"

  assert_eq "400000 1000000" "$(
    printf '%s\n' \
      'Filesystem   1024-blocks   Used Available Capacity Mounted on' \
      '/dev/disk3s5     1000000 600000    400000      60% /Volumes/My Disk' | disk_space
  )" "mount point with spaces"

  : > "$TEST_TMP/50%"
  assert_eq "400000 1000000" "$(
    printf '%s\n' \
      'Filesystem   1024-blocks   Used Available Capacity Mounted on' \
      '1 2 *            1000000 600000    400000      60% /Volumes/[a] disk' | disk_space
  )" "spaces and glob characters"

  assert_eq "120000 1000000" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/mapper/very-long-volume-group-name-home' \
      '                       1000000 880000 120000 88% /home' | disk_space
  )" "wrapped onto two lines"
}

test_disk_space_prints_nothing_on_bad_output() {
  . "$PLUGIN/lib/disk.sh" || return 1

  assert_eq "" "$(printf '' | disk_space)" "empty output"

  assert_eq "" "$(
    printf '%s\n' 'Filesystem 1024-blocks Used Available Capacity Mounted on' | disk_space
  )" "header only, no data line"

  assert_eq "" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/disk1 1000 foo bar 78% /' | disk_space
  )" "text where Used and Available go"

  assert_eq "" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/disk1 1000 600 bad 78% /' | disk_space
  )" "text where Available goes"

  assert_eq "" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/disk1 1000 600 400 - /' | disk_space
  )" "no percent field"

  assert_eq "" "$(
    printf '%s\n' \
      'Filesystem 1024-blocks Used Available Capacity Mounted on' \
      '/dev/disk1 1000 600 400 % /' | disk_space
  )" "bare percent sign"
}

test_disk_note_at_and_around_threshold() {
  . "$PLUGIN/lib/disk.sh" || return 1

  assert_eq "" "$(disk_note 150 1000)" "exactly 15% (small)"
  assert_eq "" "$(disk_note 15728640 104857600)" "exactly 15% (15.0 of 100.0 GiB)"
  assert_eq "" "$(disk_note 151 1000)" "just above 15%"
  assert_eq "" "$(disk_note 210564244 945540940)" "well above 15%"

  dk_assert_note "$(disk_note 15728639 104857600)" 14 14.9 "just below 15%, both rounded down"
  dk_assert_note "$(disk_note 12582912 104857600)" 12 12.0 "exact 12% and 12.0 GB"
  dk_assert_note "$(disk_note 1048575 10000000)" 10 0.9 "1 KiB shy of 1.0 GiB rounds down to 0.9"
  dk_assert_note "$(disk_note 104857 10000000)" 1 0.0 "just shy of 0.1 GiB rounds down to 0.0"
  dk_assert_note "$(disk_note 104858 10000000)" 1 0.1 "just over 0.1 GiB rounds down to 0.1"
  dk_assert_note "$(disk_note 0 10000000)" 0 0.0 "zero free space"
}

test_disk_note_ignores_zero_total_and_bad_input() {
  . "$PLUGIN/lib/disk.sh" || return 1

  local out rc
  out=$(disk_note 0 0 2>&1)
  rc=$?
  assert_exit 0 "$rc"
  assert_eq "" "$out" "total of 0 with 0 free"

  out=$(disk_note 100 0 2>&1)
  rc=$?
  assert_exit 0 "$rc"
  assert_eq "" "$out" "total of 0 with nonzero free"

  assert_eq "" "$(disk_note 2>&1)" "no arguments"
  assert_eq "" "$(disk_note 100 2>&1)" "one argument"
  assert_eq "" "$(disk_note bad 100 2>&1)" "non-numeric free"
  assert_eq "" "$(disk_note 100 bad 2>&1)" "non-numeric total"
  assert_eq "" "$(disk_note -5 100 2>&1)" "negative free"
}

dk_run() {
  local script=$1
  DK_OUT=$("$script" 2>&1; printf 'rc=%s' "$?")
  assert_exit 0 "${DK_OUT##*rc=}"
  DK_OUT=${DK_OUT%rc=*}
}

test_disk_check_prints_note_when_low() {
  fake_df 90000000 10000000 "$TEST_TMP/df-args"

  local home="$TEST_TMP/my home"

  HOME="$home" dk_run "$PLUGIN/bin/disk-check"
  dk_assert_note "$DK_OUT" 10 9.5 "disk-check note"
  assert_eq "$(printf '%s\n' -Pk "$home")" "$(cat "$TEST_TMP/df-args")" "df arguments"

  dk_run "$ANTIGRAVITY/bin/disk-check"
  dk_assert_note "$DK_OUT" 10 9.5 "disk-check from Antigravity path with space"

  dk_run "$CODEX/bin/disk-check"
  dk_assert_note "$DK_OUT" 10 9.5 "disk-check from Codex path with space"
}

test_disk_check_prints_nothing_when_enough_space() {
  fake_df 85000000 15000000

  dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "at 15% free"
}

test_disk_check_skips_when_suppressed_by_env() {
  fake_df 90000000 10000000 "$TEST_TMP/df-args"

  EMCE_TOOLBOX_NO_DISK_CHECK=1 dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "suppressed by EMCE_TOOLBOX_NO_DISK_CHECK"
  assert_no_file "$TEST_TMP/df-args"
}

test_disk_check_fails_silent_without_df_or_on_bad_output() {
  local no_df copy="$TEST_TMP/plugin-no-lib"
  no_df=$(path_without df) || return 1
  PATH="$no_df" dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "without df"

  PATH="" dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "with empty PATH"

  cp -R "$PLUGIN" "$copy" && rm "$copy/lib/disk.sh" || return 1
  dk_run "$copy/bin/disk-check"
  assert_eq "" "$DK_OUT" "with missing lib/disk.sh"

  fake_command df "printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n'"
  dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "header-only df output"

  fake_df foo bar
  dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "unparseable df output"

  fake_command df "printf 'df: permission denied\n' >&2; exit 1"
  dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "failing df"

  fake_df 950 50
  HOME="" dk_run "$PLUGIN/bin/disk-check"
  assert_eq "" "$DK_OUT" "empty HOME"
}
