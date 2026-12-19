#!/bin/sh
set -eu

repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
helper=$repo/scripts/dwm-wallpaper-cycle
work=$(mktemp -d "${TMPDIR:-/tmp}/dwm-wallpaper-cycle-test.XXXXXX")
trap 'rm -rf -- "$work"' EXIT INT TERM

mkdir -p "$work/config/dwm-titus" "$work/state" "$work/home/Pictures/backgrounds" "$work/bin"

run_cycle() {
	env \
		HOME="$work/home" \
		XDG_CONFIG_HOME="$work/config" \
		XDG_STATE_HOME="$work/state" \
		DWM_APPEARANCE_WALLPAPER_DIR="$work/home/Pictures/backgrounds" \
		DWM_WALLPAPER_FEH="$work/bin/feh" \
		DISPLAY=":99" \
		"$helper" "$@"
}

# Fake feh records every invocation
cat >"$work/bin/feh" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$FEH_LOG"
exit 0
EOF
chmod +x "$work/bin/feh"
export FEH_LOG="$work/feh.log"

# Default status when config is missing
out=$(run_cycle status)
printf '%s\n' "$out" | grep -Fx 'wallpaper-cycle-protocol	1	0' >/dev/null
printf '%s\n' "$out" | grep -Fx 'enabled	false' >/dev/null
printf '%s\n' "$out" | grep -Fx 'interval_seconds	300' >/dev/null

# Set valid config
out=$(run_cycle set true 120)
printf '%s\n' "$out" | grep -Fx 'enabled	true' >/dev/null
printf '%s\n' "$out" | grep -Fx 'interval_seconds	120' >/dev/null

# Reject invalid inputs
if run_cycle set maybe 120 2>/dev/null; then
	printf 'Expected invalid boolean to fail\n' >&2
	exit 1
fi
if run_cycle set true 5 2>/dev/null; then
	printf 'Expected interval below 10s to fail\n' >&2
	exit 1
fi
if run_cycle set true 99999 2>/dev/null; then
	printf 'Expected interval above 86400s to fail\n' >&2
	exit 1
fi

# Reject symlink config
rm -f "$work/config/dwm-titus/wallpaper-cycle.conf"
ln -s /dev/null "$work/config/dwm-titus/wallpaper-cycle.conf"
if run_cycle status 2>/dev/null; then
	printf 'Expected symlink config to be rejected\n' >&2
	exit 1
fi
rm -f "$work/config/dwm-titus/wallpaper-cycle.conf"
run_cycle set true 60 >/dev/null

# Empty directory fails clearly
if run_cycle next 2>/dev/null; then
	printf 'Expected empty wallpaper dir to fail\n' >&2
	exit 1
fi

# Two wallpapers: consecutive next calls must alternate (never repeat last)
: >"$work/home/Pictures/backgrounds/a.png"
: >"$work/home/Pictures/backgrounds/b.jpg"
printf 'fit=max\n' >"$work/config/dwm-titus/wallpaper.conf"

first=$(run_cycle next | awk -F '\t' '$1 == "result" && $2 == "next" { print $3 }')
second=$(run_cycle next | awk -F '\t' '$1 == "result" && $2 == "next" { print $3 }')
test -n "$first"
test -n "$second"
test "$first" != "$second"
grep -Fq -- '--no-fehbg --bg-max --' "$FEH_LOG"

# Explicit fit override works
third=$(run_cycle next tile | awk -F '\t' '$1 == "result" && $2 == "next" { print $4 }')
test "$third" = tile

# Status reports last_path
status_last=$(run_cycle status | awk -F '\t' '$1 == "last_path" { print $2 }')
test -n "$status_last"

printf 'Wallpaper cycle helper tests: PASS\n'
