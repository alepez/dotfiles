# Script reviews

## bin/.common.sh

**Description:** Sourced bash helper library (not a runnable script) defining six small utilities: stderr error printing, command existence check, detached background launch with optional delay, and new-terminal launchers for Alacritty.

**Features:**

- `print_error` — prints all arguments to stderr.
- `command_exists` — checks whether a command is available via `which`.
- `start_bg` — runs a command detached in the background (`nohup`, output discarded) only if the command exists; prints an error otherwise.
- `start_bg_with_delay` — in a detached subshell, sleeps a given number of seconds, then delegates to `start_bg`.
- `run_on_new_terminal` — runs arguments in a new Alacritty window via `alacritty -e bash -c`.
- `run_on_new_floating_terminal` — same, launched with `--class floating-terminal`.

**Illustrative example** (illustrative — not copied from a real invocation in this repo):

```bash
#!/usr/bin/env bash
source "$( dirname "${BASH_SOURCE[0]}" )/.common.sh"

command_exists wpaperd || print_error "wpaperd is not installed"
start_bg_with_delay 5 waybar
run_on_new_floating_terminal "htop"
```

**Deprecation assessment: mostly unused inside the repo; the terminal helpers have no in-repo callers.**

Evidence:

- Current in-repo consumers (grep for `\.common\.sh`): `bin/dmenu-pass:3` and `bin/dmenu-actions:5` source the file. `dmenu-pass` only runs `passmumbler select`, so its `source` line appears unused in-repo; `dmenu-actions` defines its own functions but sources private action files from `~/.dotfiles-private/actions` into the same shell, so its `source` line may be load-bearing (see caveat below) and should not be assumed dead.
- Historical consumers: `start_bg` / `start_bg_with_delay` were used heavily by `bin/i3-startup` (X11-era), which was deleted in commit `518a351` ("Clean up"); `run_on_new_floating_terminal` was added in `482fe11` ("Add floating terminal") for `bin/scratchpad-terminal`, also deleted in `518a351`. `git grep` at HEAD finds the function names only inside `bin/.common.sh` itself.
- No references in `tracked`, `TODO.md`, `docs/`, or `README.md`.
- Caveat: `bin/dmenu-actions` sources private action files from `~/.dotfiles-private/actions` into its shell; those out-of-repo files could rely on these helpers. This cannot be verified from the repository.
- History note: commit `672cc3d` added a `PATH` export here; it was removed again in `95ffa94` ("Remove PATH override from all scripts"), so the file is now purely function definitions.

**Issues and improvements:**

1. `command_exists` relies on `which` and leaves `$1` unquoted. `command -v "$1" >/dev/null 2>&1` is a shell builtin, POSIX-portable, and avoids `which`'s varying exit-code/behavior across distributions.
2. `run_on_new_terminal` / `run_on_new_floating_terminal` pass `"${@}"` into `bash -c`. Quoted `"${@}"` expands to separate words (one per positional parameter), not one space-joined string; `bash -c` then takes the first word as its command string and every remaining word becomes a positional parameter (`$0`, `$1`, …) of that script, so normal argv is not executed as a caller would expect (e.g. `run_on_new_terminal echo hello` runs the command string `echo` with `$0=hello`, printing a blank line). It only behaves as intended when the caller passes a single compound command string. Where the intent is to run a command with arguments, pass them through directly instead: `alacritty -e "$@"`. If shell-string semantics are intended, document that contract.
3. `start_bg` and `start_bg_with_delay` discard all stdout/stderr (`&>/dev/null`) and keep no PID, so background failures are silent and untraceable. At minimum, redirect to a log file or expose the PID.
4. `start_bg` returns success (exit status 0) even when the command does not exist — it prints an error and `return`s with no failure status, so callers cannot react.
5. `bin/dmenu-pass`'s `source` line appears unused (the script only runs `passmumbler select`); either remove it or actually use the helpers (e.g. guard with `command_exists`). Do not treat `bin/dmenu-actions`' source line as definitely dead weight: private action files under `~/.dotfiles-private/actions` are sourced into its shell and may call these helpers; verify against that directory before removing.
6. The file has no shebang and is only meaningful when sourced; that is fine for a library, but a one-line header comment stating "source me; do not execute" would prevent accidental direct execution.
7. Compliant with the repo's Wayland-only policy (no X11 tooling used). The terminal helpers hardcode `alacritty`, which matches repo convention (`bin/nvim-alacritty`, `bin/ssh-terminal` do the same); parameterizing the terminal is optional and not required.

## bin/C

**Description:** Opens the Cursor editor on the current directory: shows a detached rsplash "Loading…" notice, then launches `cursor .` in the background with output discarded.

**Features:**

- Starts a detached `rsplash --text 'Loading...'` notice before launching Cursor; the duration is controlled externally.
- Launches `cursor .` (Cursor editor) on the caller's current working directory via `nohup`, discarding stdout/stderr.
- Exposed on `PATH` through the `home/.local/bin/C` symlink (listed in `tracked:67`); zsh alias `C="C ; exit"` (`more/zsh/aliases:114`) runs it and closes the shell.

**Illustrative example** (illustrative — not copied from a real invocation in this repo):

```bash
cd ~/code/my-project
C   # rsplash "Loading…" flashes; Cursor opens on ~/code/my-project
```

**Deprecation assessment: no clear evidence of deprecation; tracked for interactive use.**

Evidence:

- Added as `home/.local/bin/C` in `6970e26` ("Add rsplash", 2026-02-05) with identical content; re-created as `bin/C` in `696bd86` ("clean up. monitor profile selector.", 2026-09-17), moving it into the `bin/` source-of-truth layout while keeping the `home/.local/bin/C` symlink (present and pointing at `../../../bin/C`).
- Listed in [`tracked`](tracked) line 67 (`.local/bin/C`), i.e. part of the official PATH export list.
- The alias in `more/zsh/aliases:114` invokes `C`; actual use of that alias or the command cannot be established from the repository.
- The same cleanup commit deleted `bin/CL` (a CLion launcher with the same "open IDE in current directory" semantics). `bin/C` is its Cursor counterpart; the deletion of `CL` does not indicate `C` is going away.
- Depends on two external tools not present in this repo: `cursor` (Cursor editor; also used by `bin/vsdiff`) and `rsplash`. Actual usage cannot be verified from the repository alone.

**Issues and improvements:**

1. No header comment; the name `C` is only decipherable via `tracked` and the zsh alias. A one-line comment ("Open Cursor on the current directory") would aid discoverability.
2. Fails silently if `cursor` is not installed: `nohup` discards all output and there is no guard. The deleted `bin/CL` at least had a fallback path, and `bin/spotify` guards for its snap binary. An optional `command -v cursor` check (or reuse of `.common.sh`'s `command_exists`) would match those patterns.
3. No `</dev/null` redirect; the old `bin/CL` used `&>/dev/null </dev/null &`. When run from a terminal, `cursor` inherits the shell's stdin; adding `</dev/null` would fully detach it.
4. The cwd-dependent behavior (opens the editor wherever you run it) is an implicit contract — fine as-is and consistent with the old `CL` launcher, but worth a comment given issue 1.
5. Compliant with the Wayland-only policy; the rsplash usage is consistent with `bin/obsidian` and `bin/spotify`. No X11 tooling involved.

## bin/Pass

**Description:** Fuzzy-finds a password in the `pass` store (`~/.password-store`) with `fzf-tmux` and displays the selected entry with a title banner and an edit hint.

**Features:**

- Lists entries tracked in the `pass` password store (`cd ~/.password-store && git ls-files`), skips top-level dotfiles, and strips the `.gpg` suffix for the display name.
- Interactive fuzzy selection via `fzf-tmux`.
- Prints the decrypted entry with `pass "${passpath}"` after clearing the screen; a green 80-column banner (`title`) shows the selected path.
- Prints an edit hint (`pass edit '<entry>'`) after display (`more`).
- Exposed on `PATH` through the `home/.local/bin/Pass` symlink (tracked symlink, listed in `tracked:20`).
- History: previously copied entries to the X11 clipboard via `xclip`/`gpaste`; that code was deleted in `23ef384` ("Remove xclip from Pass. Improve style", 2024-01-17) as part of the Wayland-only migration, so the script currently has no clipboard integration at all.

**Illustrative example** (illustrative — not copied from a real invocation in this repo):

```bash
Pass   # run by name from any terminal (~/.local/bin is on PATH via env.sh)
# fzf-tmux lists store entries; select email/work
# screen clears, the entry is printed, then:
#     Edit with:
#         pass edit 'email/work'
```

**Deprecation assessment: no evidence of deprecation; tracked and symlinked, with no in-repo caller found. Actual use is unknown.**

Evidence:

- Active history: added in `80364bd` (2022-01-17), improved in `8bf1594` (2022-03-10), restyled in `2f1793c` (2024-01-08), and modified as recently as `23ef384` (2024-01-17). The last change deliberately aligned it with the Wayland-only policy rather than abandoning it.
- Part of the official PATH export list: `tracked:20` (`.local/bin/Pass`), and `home/.local/bin/Pass` is a tracked symlink (git mode 120000) pointing at `../../../bin/Pass`; verified present in the working tree.
- No in-repo automation references it: the Hyprland binding `mainMod + SHIFT + p` (`home/.config/hypr/hyprland.lua:216`) runs `bin/dmenu-pass` — a *different* pass picker built on `passmumbler` + rofi — not `Pass`. No references in `TODO.md`, `README.md`, or `docs/`.
- The `pass` zsh plugin is enabled (`home/.zshrc:57`), indicating the `pass` store is part of the shell workflow, but it does not invoke this script.
- Overlap note: `bin/dmenu-pass` and `bin/genpassword` form adjacent parts of the same password tooling; which picker the user actually reaches for interactively cannot be established from the repository.

**Issues and improvements:**

1. Dead capture: `local txt=$( pass "${passpath}" )` is assigned but never used, and `pass` is then run a second time after `clear` — two `pass` invocations and potentially two decryptions per successful selection. Display once.
2. No cancel handling: if `fzf-tmux` is aborted, `passpath` is empty and `pass` is invoked with an empty argument, potentially showing the store rather than the selected entry. Guard before invoking `pass` or clearing the screen.
3. `main $@` is unquoted and the arguments are unused — the call site accepts argv but `main` ignores it. Either drop `$@` or wire it up.
4. No dependency guards: missing `pass`, `fzf-tmux`, or an uninitialized `~/.password-store` produces raw errors (`cd` failure, empty `git ls-files`). Check required commands and the store directory explicitly before proceeding.
5. Clipboard removal left a functional gap: the old version copied entries for pasting; today there is no copy path at all. A `wl-copy`-based copy (e.g. copying just the password line) would restore that convenience while staying Wayland-only — deliberately out of scope for the `23ef384` cleanup, but worth considering.
6. Cosmetic: in `title`, a path longer than 80 chars makes `padding_length` negative, turning `printf "%${padding_length}s"` into a left-aligned format; clamp with a max(0, …) if long entry names matter.
7. Two parallel pickers for the same store exist (`Pass` via fzf-tmux, `bin/dmenu-pass` via passmumbler/rofi). Not a defect, but consolidating or documenting when to use each would reduce confusion.
8. Compliant with the Wayland-only policy as it stands (the X11 clipboard code was already removed); future clipboard work should use `wl-copy`/cliphist per `AGENTS.md`.

## bin/add-timestamps

**Description:** Reads stdin line by line and prepends a local-time timestamp (`%Y-%m-%d %H:%M:%S`) to each line, writing the result to stdout.

**Features:**

- Reads stdin one line at a time with `IFS= read -r` (preserves backslashes and leading/trailing whitespace).
- Prefixes each line with `date +"%Y-%m-%d %H:%M:%S"` (local timezone, second precision), recomputed per line.
- No arguments or options: argv is ignored; input is always stdin.
- Exposed on `PATH` through the `home/.local/bin/add-timestamps` symlink (tracked, git mode 120000 → `../../../bin/add-timestamps`; listed in `tracked:39`).

**Illustrative example** (illustrative — not copied from a real invocation in this repo):

```bash
printf 'alpha\nbeta\n' | add-timestamps
# 2026-12-23 11:08:27 alpha
# 2026-12-23 11:08:27 beta
```

**Deprecation assessment: no evidence of deprecation; tracked for interactive use. Functionally duplicated by a zsh alias, so one of the two may be redundant — cannot be determined from the repo.**

Evidence:

- Added in `1d1006d` (2024-02-06, "Add bin/add-timestamps tool") together with the `home/.local/bin/add-timestamps` symlink and the `tracked` entry; never modified since.
- Listed in [`tracked`](tracked) line 39 (`.local/bin/add-timestamps`), i.e. part of the official PATH export list; the symlink is present in the working tree and `env.sh` puts `~/.local/bin` on `PATH`.
- No in-repo callers: a repository-wide search for `add-timestamps` finds only `tracked:39`; no references in `home/.config/hypr`, `more/`, `actions/`, `TODO.md`, `README.md`, or `docs/`.
- Functional overlap: the zsh alias `add_timestamp` (`more/zsh/aliases:33`) implements the same stdin→timestamped-lines job with a different format (UTC, millisecond precision, `T` separator — verified by invoking it: `2026-12-23T11:08:27.495 ...`) versus the script's local time, second precision, space separator. Which of the two the user actually reaches for cannot be established from the repository; do not delete either without confirming.
- Wayland-only compliant: no X11 tooling involved.

**Issues and improvements:**

1. Duplication with the zsh alias `add_timestamp` (`more/zsh/aliases:33`) with divergent timestamp formats invites drift. Consolidate on one implementation (e.g. give the script a format/UTC option and drop the alias, or vice versa) after confirming which is actually used.
2. In the alias definition (`more/zsh/aliases:33`, not this script), the sed script's single quotes are nested inside the outer single-quoted alias body and get consumed: the defined alias ends up with `sed s/......$//` unquoted. Verified it still works in practice (that sed script contains no glob or whitespace characters), but it is fragile — any space or glob character in the sed script would break it.
3. A final line without a trailing newline is dropped: `while IFS= read -r line` exits at EOF without processing an unterminated last line (`printf 'x' | add-timestamps` prints nothing). If that matters, handle it (e.g. process `$line` again on non-zero read status).
4. One `date` fork per input line. That is correct behaviour for live streams (each line gets its arrival time) but wasteful for a static batch; if batch use matters, document the intent or compute the timestamp once per run.
5. No header comment; a one-line description ("prepend timestamps to stdin") would aid discoverability, matching the suggestion made for `bin/.common.sh` above.

## bin/again

**Description:** Repeatedly runs a command on each Enter press, clearing tmux scrollback and the terminal between iterations; Ctrl+C exits.

**Features:**

- Infinite loop: re-runs the command via `time eval "${@}"` (bash `time` keyword prints elapsed time) until interrupted.
- Clears tmux scrollback (`tmux clear-history`) and the terminal (`clear`) every iteration — designed for use inside tmux.
- Draws a green three-line title bar showing the command (sized via `tput cols`) before and after each run.
- Prompts "Press Enter to run again, Ctrl+C to exit"; the default SIGINT ends the loop.
- Exposed on `PATH` through the `home/.local/bin/again` symlink (git mode 120000 → `../../../bin/again`; listed in `tracked:40`; `env.sh` prepends `~/.local/bin`).

**Illustrative example** (illustrative — matches the header comment's usage, not copied from a real invocation):

```bash
again cargo test
```

**Deprecation assessment: no evidence of deprecation; tracked for interactive use, though actual use is unknown.**

Evidence:

- History: added in `88d0b9b` ("Add again command"), improved three times since; last touched in `ab3c787` (2025-11-01, "improve again script").
- Listed in [`tracked`](tracked) line 40 (`.local/bin/again`), i.e. part of the official PATH export list; the symlink is present in the working tree.
- No in-repo callers: repository searches for `again` find only its own header example and unrelated occurrences (e.g. REVIEW.md prose); nothing in `home/.config/hypr`, `docs/`, `TODO.md`, or `more/`.
- Wayland-only compliant: no X11 tooling involved. It uses tmux as well as terminal utilities such as `tput` and `clear`.

**Issues and improvements:**

1. Quoting is lost: `eval "${@}"` concatenates all arguments into one string, so quotes inside the command disappear (`again echo "hello world"` runs `echo hello world`) and unquoted globs in arguments expand against the current directory. Document the limitation ("pass the command as one quoted string") or rework argument handling.
2. Hard tmux dependency: outside tmux, `tmux clear-history` prints an error on every loop iteration. Guard with a `command -v tmux` / tmux-server check.
3. Commands that read stdin themselves contend with the loop's `read` prompt; worth a one-line note that `again` is for non-interactive commands.
4. The command's exit status is not surfaced (only `time` output); printing `$?` after the run would help when iterating on failing tests.
5. If stdin reaches EOF, `read` fails but the loop continues, potentially rerunning the command repeatedly. Exit on failed `read`.
6. Cosmetic: `title` computes `padding_length` as `cols - ${#txt}`; a title wider than the terminal makes the printf format negative (left-aligned). Also `echo -e` interprets backslash escapes inside user-supplied command text.

## bin/alacritty-mod

**Description:** Bash helper that edits the Alacritty config's font `size` line in place via a sed marker, invoked by the `terminal_font_*` dmenu actions.

**Features:**

- Single subcommand `font-size N`: rewrites the line marked `FONT_SIZE_HERE_FOR_AUTOMATIC_EDITING` in `~/.dotfiles/home/.alacritty.toml` to `size = N # FONT_SIZE_HERE_FOR_AUTOMATIC_EDITING`.
- Marker-preserving: the sentinel comment is re-inserted so the script can run repeatedly.
- Called by absolute path from `actions/terminal_font_small|medium|big` (sizes 13/18/23), which are wired into Hyprland via `hl.bind(mainMod + " + a", ... dmenu-actions)`.
- Not on `PATH`: no `home/.local/bin` symlink and not in `tracked` — consistent with the `bin/`-only convention for session helpers.

**Illustrative example** (illustrative — from the actions, not run here):

```bash
~/.dotfiles/bin/alacritty-mod font-size 18   # what actions/terminal_font_medium does
```

**Deprecation assessment: active, not deprecated.**

Evidence:

- In-repo callers exist: `actions/terminal_font_small:4`, `actions/terminal_font_medium:4`, `actions/terminal_font_big:4` all invoke it; those actions are reachable from the `mainMod + a` dmenu binding in `home/.config/hypr/hyprland.lua`.
- Its sed target is live: the marker line exists at `home/.alacritty.toml:40` (`size = 13 # FONT_SIZE_HERE_FOR_AUTOMATIC_EDITING`).
- History: added in `4665f21`, fixed in `ffd470c` (2024-01-08); actions last moved in `4665f21`-era "Move actions" (2024-01-10). No deprecation markers, no TODO entries.
- Wayland-only compliant (sed on a TOML file; no X11 tooling).

**Issues and improvements:**

1. Help/usage text says `font_size 13` but the actual subcommand is `font-size`; `help()` is defined yet never called, so unknown/missing subcommands exit silently with no feedback.
2. No argument validation: `font-size` with no value (or garbage) writes `size = # FONT_SIZE...` into the TOML, silently breaking the config. Validate `$2` is numeric.
3. Hardcoded `~/.dotfiles/home/.alacritty.toml` assumes the clone path (matches the documented `~/.dotfiles` convention, but breaks if relocated; other scripts share this pattern).
4. `main $@` is unquoted; minor quoting hardening (`"$@"`) would be safer.
5. No check that the TOML exists / marker is present before `sed -i`; a clearer error (or fallback to `help`) would aid debugging.

## bin/audio-control

**Description:** Bash dispatcher that raises/lowers/mutes output volume via `pactl` and switches between PulseAudio and JACK modes for pro-audio work.

**Features:**

- Volume subcommands: `out_volume_up`/`out_volume_down` (±5% with unmute, notification), `out_mute_toggle`, `out_mute`, `out_unmute`, `out_get_volume`; volume/mute state shown via `dunstify`.
- JACK control: `jack_start`/`jack_stop` via `jack_control` (hardcoded `hw:USB`, 48 kHz, 2×128 periods — deliberate per comment).
- Mode switches: `normal_mode` (stop JACK, start `pulseaudio.socket`) / `pro_mode` (stop PulseAudio socket, start JACK), exposed through `actions/audio_normal` and `actions/audio_pro`.
- Wired from Hyprland volume keys (`XF86AudioRaise/Lower/Mute` in `home/.config/hypr/hyprland.lua:237-239`) and waybar tray mute on-click in 8 monitor profiles.
- Not on `PATH`: no `home/.local/bin` symlink, not in `tracked` — consistent with `bin/`-only convention for session helpers invoked by absolute path.

**Illustrative example** (illustrative — from callers, not run here):

```bash
~/.dotfiles/bin/audio-control out_mute_toggle        # waybar pulseaudio profile on-click
~/.dotfiles/bin/audio-control pro_mode               # actions/audio_pro
```

**Deprecation assessment: active, not deprecated.**

Evidence:

- Live callers: `actions/audio_normal:4`, `actions/audio_pro:4`, three Hyprland keybinds (`hyprland.lua:237-239`), and `on-click` in eight waybar profiles.
- No TODO entries, no deprecation markers; last touched 2024-04-24 (`5c44ec4` "Show audio control notifications").
- Wayland-era stack (`pactl`, `dunstify`, `jack_control`, systemd user units); no X11 tooling.

**Issues and improvements:**

1. Duplicate notifications: `out_volume_up` already calls `show_volume`, and `main` calls it again (masked only by dunstify `--replace=1000`). Also `out_volume_down` doesn't notify on its own, so the up/down paths are asymmetric.
2. `out_get_volume` takes `head -n 1` of all channels' percentages; fine for left-channel reporting but worth a note for multi-channel sinks. `grep -Po` also assumes GNU grep.
3. `pulse_start`/`pulse_stop` manage `pulseaudio.socket` specifically; on a PipeWire system (`pipewire-pulse`) these are no-ops/errors — worth a note or `pipewire` fallback.
4. Cosmetic: inconsistent `pactl --` usage (present on setters, absent on getters); unknown subcommands silently do nothing (no usage/help, matching sibling scripts); header comment says "pulseaudio" only.

## bin/bat2clip

**Name:** bat2clip

**Description:** Syntax-highlights a file with `bat`, converts the ANSI output to HTML with `aha`, and copies it to the Wayland clipboard as rich text.

**Features:**

- One-liner pipeline: `bat --theme=OneHalfLight --color=always` → `aha` → `wl-copy -t text/html`; gives rich-text code paste (e.g. into editors/chat) preserving colors.
- Exposed on `PATH`: symlink `home/.local/bin/bat2clip -> ../../../bin/bat2clip`, listed in `tracked` (line 29). Follows the bin/ + symlink convention.
- Wayland-only stack (`wl-copy`); no X11 tooling.
- No in-repo callers found; actual usage is unknown.

**Illustrative example** (illustrative — not executed):

```bash
bat2clip ~/.dotfiles/home/.config/hypr/hyprland.lua   # rich-text, colored snippet on clipboard
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- The `tracked` entry exposes the script on PATH; a git-log commit records its migration from xclip to wl-copy.
- No TODO entries, no deprecation markers; symlink live in `home/.local/bin`.
- Uses current Wayland clipboard tooling (`wl-copy`), aligned with repo policy.

**Issues and improvements:**

1. No error handling: a failing `bat` can still leave downstream `aha` and `wl-copy` running, potentially replacing clipboard contents. Generate and validate the output before copying; `pipefail` alone would only report failure after pipeline stages have run.
2. Hardcoded `--theme=OneHalfLight`: light-theme colors only; pasted HTML carries a fixed light background. Could honor `$BAT_THEME` or accept an override, matching how users already configure bat.
3. No argument check: `bat2clip` with no args passes an empty filename to bat; later arguments are ignored. A `[[ $# -eq 1 ]]`-style usage guard would match sibling scripts better.
4. `main "${@}"` wrapper adds nothing over `"$@"`; cosmetic only.

## bin/browser-default

**Description:** Three-line bash shim that forwards every argument to `~/.dotfiles/bin/browser-profile default "$@"`, launching the browser bound to the machine-local `default` slot.

**Features:**

- `exec`s `browser-profile` with the fixed slot name `default`, passing through all arguments (URLs etc.) untouched; `exec` means the script process is replaced, so exit status is `browser-profile`'s.
- Slot binding is machine-local (`~/.config/browser/profiles/`), resolved by `bin/browser-profile` (`SLOTS = ("default", "private")`), not by this file.
- Exposed on `PATH` via the `home/.local/bin/browser-default` symlink (`tracked:73`); also invoked by absolute path from Hyprland (`home/.config/hypr/hyprland.lua:27`) and `browser.desktop`.

**Illustrative example** (illustrative — not copied from a real invocation in this repo):

```bash
browser-default https://example.com   # opens the profile bound to the 'default' slot
```

**Deprecation assessment: active and load-bearing; not deprecated.**

Evidence:

- In-repo callers: `home/.config/hypr/hyprland.lua:27` (Hyprland keybinds use it as `$browser`), `home/.local/share/applications/browser.desktop:4` (`Exec=`), listed in `tracked:73`, and cited in `README.md:26` / `AGENTS.md` as an example of a `bin/`-only absolute-path helper.
- Depends on `bin/browser-profile`, which implements the slot machinery (usage text at `bin/browser-profile:26-29`, unbound-slot errors at lines 145/156/171); `docs/browser.md:74` documents `browser-profile default [url…]`.
- The sibling `bin/browser-private-default` uses the identical pattern for the `private` slot; both are tracked and symlinked.

**Issues and improvements:**

1. Hardcoded `${HOME}/.dotfiles/bin/browser-profile` absolute path. This matches the repo-wide convention (`AGENTS.md`: clone path is `~/.dotfiles`; `browser-private-default` does the same), so it is not a defect here, but it silently breaks if the clone is relocated. Nothing to change unless the clone-path policy changes.
2. No argument or dependency guard; if the clone path is wrong the failure is a raw bash "No such file or directory". Acceptable for a 3-line shim — `browser-profile` itself produces good usage/die messages for the common failure modes (unbound slot, missing profile).
3. No issues found with the shebang, quoting (`"$@"` is correctly quoted), or Wayland-only policy compliance (no X11 tooling).

## bin/browser-private-default

**Name:** `bin/browser-private-default` (3-line bash shim).

**Description:** Convenience shim that forwards all arguments to the repo's `browser-profile private` slot, giving a dedicated private-browsing launcher.

**Features:**
- `exec`s `${HOME}/.dotfiles/bin/browser-profile private "$@"`; all args (URLs etc.) pass through untouched.
- Zero logic of its own: slot validation, missing-profile errors, and the old-bind nudge all come from `browser-profile` (`bin/browser-profile:run_slot`, `maybe_hint_old_bind`).
- Exposed on `PATH` via symlink `home/.local/bin/browser-private-default` (`tracked:74`); used by Hyprland (`home/.config/hypr/hyprland.lua:28`, Super+Shift+b per `docs/browser.md:81`).

**Illustrative example** (illustrative, not copied from a real invocation):

```bash
browser-private-default https://example.com   # opens the profile bound to the 'private' slot
```

**Deprecation assessment: active and load-bearing; not deprecated.**

Evidence:

- Called by `home/.config/hypr/hyprland.lua:28` as `private_browser`; documented in `docs/browser.md:77,81,90`; tracked as a PATH symlink at `tracked:74` with a live symlink in `home/.local/bin/`.
- Depends on `bin/browser-profile`, whose `SLOTS` tuple (`bin/browser-profile:15`) defines `private` as a first-class slot; `docs/browser.md` instructs users to bind it with `browser-profile set private NAME`.
- No TODO/migration entry in `TODO.md` touches it; it is the `private` mirror of the already-reviewed `bin/browser-default`.

**Issues and improvements:**

1. Same as `browser-default`: hardcoded `${HOME}/.dotfiles/bin/browser-profile` path, consistent with the repo-wide clone-path convention (`AGENTS.md`), so not a defect here.
2. No additional guards needed — all failure modes (unbound slot, missing profile) are handled with good messages in `browser-profile`.
3. Correct shebang, quoted `"$@"`, no X11 tooling (Wayland-only policy satisfied). No changes recommended.

## bin/browser-profile

**Name:** `bin/browser-profile` (Python 3 CLI, `#!/usr/bin/env python3`).

**Description:** Machine-local launcher/binder for browser profiles: binds reserved slots (`default`, `private`) to profiles under `~/.config/browser/profiles/` and execs them.

**Features:**
- Slot model: `browser-profile set SLOT NAME` creates a relative symlink `~/.config/browser/SLOT → profiles/NAME`; slots are the only two names in `SLOTS`.
- Launch paths: `browser-profile SLOT [args…]` resolves the slot symlink; `browser-profile NAME [args…]` launches `profiles/NAME` directly; both verify existence and `os.access(path, os.X_OK)` before `os.execv`.
- Interactive no-arg mode: numbered menu, `N` opens profile N, `dN` sets the `default` slot to profile N; hides dotfiles, shows which slots are bound.
- Name validation in `bind_slot` rejects `/`, leading `-`, and the reserved names (`set`, `default`, `private`).
- `maybe_hint_old_bind` nudges users who run `browser-profile SLOT NAME` (one bare profile-name arg) toward the current `set` syntax.
- Exposed on `PATH` via `home/.local/bin/browser-profile` (`tracked:72`); documented in `docs/browser.md:70-75`.

**Illustrative example** (illustrative, not copied from a real invocation):

```bash
browser-profile set private PROFILE      # binds to an existing launcher named PROFILE
browser-profile private https://example.com   # passes the URL to that launcher
```

**Deprecation assessment: active and load-bearing; not deprecated.**

Evidence:

- Core of the documented slot system (`docs/browser.md:70-75,88`); both shims `bin/browser-default` and `bin/browser-private-default` `exec` it, and those are used by Hyprland keybinds and `browser.desktop`.
- Tracked as a PATH symlink (`tracked:72`) with a live link in `home/.local/bin/`; no TODO/migration entry touches it.

**Issues and improvements:**

1. `bind_slot` does not reject the name `..`: `browser-profile set default ..` passes validation (`".."` has no `/`, doesn't start with `-`), `PROFILES_DIR/".."` exists, and the slot symlink points to the browser configuration directory rather than a profile launcher. Reject `.` and `..` and validate that the target is an appropriate executable profile.
2. Interactive mode accepts `D` prefix but usage/menu only document `d` (`usage()` line ~29, menu prints `dN`). Cosmetic inconsistency; harmless.
3. `maybe_hint_old_bind` prints its note even when the slot is already bound to that profile, which is mildly noisy but harmless.
4. Interactive launch always passes no args (`launch(PROFILES_DIR / name, [])`), so URLs can't be supplied interactively; acceptable by design since non-interactive forms exist.
5. `launch` does not catch errors from `os.execv`; for example, attempting to execute a directory or a launcher with an invalid interpreter can produce a traceback instead of a concise error.

## bin/camguard

**Description:** Python/pyinotify watchdog that monitors a webcam device node for opens and re-applies V4L2 settings via an external `v4l2-ctl-manual` script whenever access is detected.

**Features:**

- Resolves the camera by name from `v4l2-ctl --list-devices`, picking the first `/dev/video*` whose `--list-formats-ext` advertises MJPG.
- Watches the device node with `pyinotify` `IN_OPEN`; applies a 10-second debounce based on the previous handler's start time.
- On access: `notify-send` notification (timestamped `date +%H:%M:%S --utc`, deliberately consistent with `bin/ding`), then sleeps 3 s and runs `v4l2-ctl-manual`, three times total.
- CLI: `camguard "<device name>"`; run as a user systemd service.

**Illustrative example** (real invocation, from `home/.config/systemd/user/camguard.service:6`):

```
ExecStart=%h/.dotfiles/bin/camguard "Logitech Webcam C925e"
```

**Deprecation assessment: active; not deprecated.**

Evidence:

- Wired into the session via tracked unit `home/.config/systemd/user/camguard.service` (`Restart=on-failure`), invoked by absolute path per the AGENTS.md `bin/`-only pattern; no PATH symlink, none needed.
- `.config/systemd` is tracked (`tracked:43`); no `TODO.md`/`docs/` migration entry mentions it.
- Git history shows ongoing maintenance (`667e15a` add, `1e14d00` update, `4991501` improve; unit added in `48bcbd7`).

**Issues and improvements:**

1. Undeclared, unguarded dependencies crash the script: `subprocess.run` raises `FileNotFoundError` when an executable is missing regardless of `check=False`, and nothing catches it. `v4l2-ctl-manual` exists nowhere in the repo (grep: only this script references it), and `pyinotify` has no requirements file anywhere. If the dependency is absent, the service fails at import or on first webcam access; the unit then restarts it. Wrap subprocess calls and notify on missing tools; document deps.
2. Self-trigger feedback risk: if the external `v4l2-ctl-manual` opens the watched device, it may generate `IN_OPEN` events that queue during the blocking handler; its behavior is not available in this repository. Debounce uses the pre-block timestamp and is timing-only, so if the block exceeds 10 s (slow v4l2 calls) queued events can immediately re-trigger reconfiguration. Consider setting `last_run` after the work completes and/or ignoring events caused by own subprocesses.
3. "Retries" are unconditional: the loop runs `v4l2-ctl-manual` 3× with 3 s sleeps between and never inspects exit status (`check=False`), so it is not retry-on-failure; the first notification ("after 3 second delay") understates the ~9 s block. Run once, or gate retries on non-zero exit.
4. The handler blocks `notifier.loop()` synchronously (sleeps + subprocesses), stalling all event processing during reconfiguration.
5. Minor: `exit(1)` instead of `sys.exit`; device-name matching is substring (`name in lines[0]`), so a short name can match an unintended device; `DEBOUNCE_INTERVAL` is a local in `main()` while other tunables are module constants; `-u low` urgency may silently discard a privacy-relevant alert.

## bin/cargo-allow

**Description:** Runs Cargo checks and Clippy, extracts warning attributes from diagnostics, and prints deduplicated crate-level allow attributes.

**Features:**

- Runs `cargo check` then `cargo clippy --no-deps`, merging both streams into one (`2>&1`).
- `grep -o '#\[warn.*\]'` pulls the first `#[warn(...)]` attribute per diagnostic line; `sort -u` dedupes across both tools.
- `sed 's/#\[warn/#![allow/'` converts outer warn attributes to the crate-root inner-attribute form for pasting into `lib.rs`/`main.rs`.

**Illustrative example** (illustrative, not a recorded invocation):

```bash
cargo-allow          # in a cargo project dir; prints e.g.
                     # #![allow(clippy::needless_return)]
                     # #![allow(dead_code)]
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- Tracked as a PATH symlink (`tracked:14`) with a live link at `home/.local/bin/cargo-allow` → `../../../bin/cargo-allow`, per the AGENTS.md `bin/` + `home/.local/bin/` pattern.
- Single commit in history (`667e15a`); no `TODO.md` entry and no other script references it.

**Issues and improvements:**

1. Exit status is always `sed`'s (0): pipeline masks `cargo check`/`clippy` failures and the no-match case (`grep -o` exits 1, overwritten by `sed`). Running it outside a cargo project silently prints nothing. Acceptable for an interactive helper, but propagating cargo's status (e.g. `set -o pipefail` or checking `PIPESTATUS`) would make misuse detectable.
2. `grep -o '#\[warn.*\]'` is greedy (`.*\]` grabs to the last `]` on the line); with a diagnostic line containing multiple bracketed segments it over-captures. Use a more precise expression matching the intended warning attribute syntax.
3. Trailing whitespace after `;` on the second command line; purely cosmetic.
4. Only converts the outer `#[warn(...)]` form; if a lint is reported with different wording (e.g. future rustc/clippy formats), it silently drops — no fallback or warning when the attribute set is empty despite errors present.

## bin/cargo-target-clean

**Description:** Finds `target/` directories containing `CACHEDIR.TAG`, then either lists their sizes or removes them.

**Features:**

- `find -name target -type d` locates candidate directories from CWD; each is gated on `CACHEDIR.TAG` presence.
- `print` mode lists matches via `du -hs` piped to `sort -h` (human-readable sizes).
- `rm` mode deletes every gated directory with `rm -vrf`.
- Usage text for unknown/missing subcommand; exits 0.

**Illustrative example** (illustrative, not a recorded invocation):

```bash
cargo-target-clean print   # e.g.  4.2G ./proj-a/target
cargo-target-clean rm      # rm -vrf each gated target/ dir
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- Tracked at `tracked:13` with a live symlink at `home/.local/bin/cargo-target-clean` → `../../../bin/cargo-target-clean`.
- Commit history exists (last touched in `7d1c7bd`); no `TODO.md` entry, no references from other scripts.

**Issues and improvements:**

1. Deletion relies only on the directory name and existence of `CACHEDIR.TAG`; it does not verify the tag's contents or confirm the directory belongs to a Cargo project. Add a dry-run or confirmation before removing files.
2. `print_with_size` is defined twice (the second `du -hs` definition shadows the first `du -s`) — dead code; remove one.
3. `find -name target -type d` scans the whole CWD tree with no depth limit or exclusion of `CARGO_HOME`; running from `~` could traverse very large trees and match unrelated `target` dirs. Consider `-maxdepth`, pruning, or accepting explicit paths as arguments.
4. Filename handling is newline/whitespace-unsafe: `while read l` splits on newlines and mangles backslashes; `find` should use `-print0` with `read -r -d ''`.
5. Usage error exits 0; exit non-zero (e.g. 2) on invalid arguments so callers can detect misuse.
6. `find_target_dirs`/`remove_everything` duplicate the search pipeline; factor the gated walk into one helper.

## bin/chromium-clean

**Description:** Starts Chromium with a throwaway profile in a per-uuid directory under `~/tmp/chromium-tmp-dir`, then prunes profile directories older than 2 days.

**Features:**

- Generates a fresh `uuidgen` id per run and uses it as `--user-data-dir`, giving a clean-session browser (no bookmarks/logins persist).
- Backgrounds Chromium with all streams (`2>/dev/null 1>/dev/null </dev/null`) detached, so the script exits immediately.
- `cleanup_old` recursively removes directories selected by `find -ctime +2`; this includes nested directories and potentially the search root, not just profile roots.

**Illustrative example** (illustrative, not a recorded invocation):

```bash
chromium-clean   # opens a fresh Chromium session; profile lives at
                 # ~/tmp/chromium-tmp-dir/<uuid>; cleanup runs at launch
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- Tracked at `tracked:15` with a live symlink at `home/.local/bin/chromium-clean` → `../../../bin/chromium-clean`, per the AGENTS.md `bin/` + `home/.local/bin/` pattern.
- Touched in commits `d246a2a` and `f260678` ("Auto clean chromium-clean old profiles"); no `TODO.md` entry and no references from other scripts or docs.

**Issues and improvements:**

1. Unquoted expansion: `--user-data-dir=${user_data_dir}` is unquoted, unlike the sibling `bin/chromium-profile` which quotes it. A home directory containing whitespace or glob characters can split or expand the argument; quote the full assignment.
2. No dependency checks: it calls `uuidgen` and `chromium` unguarded, while `bin/chromium-profile` checks `command -v chromium`; a missing binary fails silently with all output discarded.
3. No argument passthrough (`"$@"`), so URLs/flags cannot be forwarded; `bin/chromium-profile` does pass `"$@"` through. Add it for consistency.
4. `cleanup_old` examines every directory recursively, including the root and nested profile directories. It can remove parts of active profiles or the root when their directory metadata is old; `ctime` does not establish that a profile is unused. Restrict selection to direct profile directories and explicitly protect active sessions.
5. `-exec rm -rf {} \;` spawns one `rm` per directory; `-exec rm -rf {} +` or `-delete` would be cheaper. Cosmetic at these volumes.
6. Diverges from `bin/chromium-profile`'s Hyprland Wayland workaround (`--disable-features=WaylandWpColorManagerV1`, per the cited Hyprland discussion); decide whether the clean variant should carry the same flag.

## bin/chromium-profile

**Description:** Starts Chromium with a named persistent profile directory (`~/tmp/chromium-profile-dir/<name>`), selected via the `argv[0]` prefix of a `chromium-<name>` symlink.

**Features:**

- Derives `profile_name` from `${0#*-}`, so a symlink named `chromium-personal` opens a "personal" profile; passes `"$@"` through.
- Checks `command -v chromium` before launch and exits 1 if absent.
- Includes the Hyprland Wayland color workaround `--disable-features=WaylandWpColorManagerV1` (cites hyprwm/Hyprland discussion #11961).
- Backgrounds Chromium detached with all streams discarded (`2>/dev/null 1>/dev/null </dev/null &`).

**Illustrative example** (illustrative, not a recorded invocation):

```bash
ln -s ../../../bin/chromium-profile ~/.local/bin/chromium-NAME
chromium-NAME https://example.com   # opens the named profile
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- Tracked at `tracked:16` with a live symlink `home/.local/bin/chromium-profile` → `../../../bin/chromium-profile`, per the AGENTS.md `bin/` + `home/.local/bin/` pattern.
- Documented in `docs/browser.md:38` as the helper for `chromium-<name>` profile links; referenced in `bin/teams` comments via the same `~/tmp/chromium-profile-dir` convention. No `TODO.md` entry.

**Issues and improvements:**

1. Profile-name parsing `${0#*-}` truncates at the first dash: a a `chromium-NAME-EXTRA` symlink yields `NAME-EXTRA`, while a dash in an absolute invocation's parent directory can corrupt the name. Also, invoking it as bare `chromium-profile` silently creates a profile literally named "profile". Consider `basename` + explicit prefix check, or an argument-based name.
2. The `[ -z "${profile_name}" ]` guard is effectively unreachable: `${0#*-}` can be empty, for example when invoked under the name `chromium-`, but the guard does not catch the common misuse cases above.
3. All Chromium streams are discarded and it is backgrounded after `exec`, so launch failures (e.g. a second instance hitting the profile's singleton lock) fail silently with no exit status. At minimum log a hint when the profile dir already has a running session.
4. Consistency nit vs. sibling `bin/chromium-clean`: this script quotes `--user-data-dir` and passes `"$@"`, but lacks cleanup of stale profile dirs; acceptable, since named profiles are meant to persist.

## bin/clean-tmp

**Description:** Moves direct children of `~/tmp` and `~/Downloads` older than 30 days into a sibling `.trash` directory — reversible aging instead of deletion.

**Features:**

- `clean()` creates `<dir>/.trash`, lists direct children older than 30 days (`find -mindepth 1 -maxdepth 1 -mtime +30`), prunes the `.trash` dir itself via `-path`/`-prune`, then `mv`s each hit into `.trash`, echoing each path first.
- Runs against two hardcoded roots: `${HOME}/tmp` and `${HOME}/Downloads`.
- No deletion, no recursion — only top-level entries are aged; contents of aged directories move with the directory.

**Illustrative example** (illustrative, not a recorded invocation):

```bash
clean-tmp   # moves ~/tmp/foo (mtime > 30d) to ~/tmp/.trash/foo
            # same for ~/Downloads; prints each moved path
```

**Deprecation assessment: no evidence of deprecation; tracked for PATH use.**

Evidence:

- Tracked at `tracked:17` (`.local/bin/clean-tmp`) with a live symlink at `home/.local/bin/clean-tmp` → `../../../bin/clean-tmp`, per the AGENTS.md `bin/` + `home/.local/bin/` pattern.
- No `TODO.md` entry and no references from other scripts, configs, or docs (repo-wide search finds only the `tracked` line).

**Issues and improvements:**

1. Dead argument passthrough: `main "${@}"` forwards arguments, but `main` never uses `$@` and the search roots are hardcoded. Either honor `"$@"` as optional override directories or drop the forwarding to avoid implying configurability.
2. Newline-unsafe: findings are captured into one variable and fed through `while IFS= read -r` over `<<<`, so filenames containing newlines split into bogus entries. Use `find -print0` with `while IFS= read -r -d ''`, or `find -exec mv -v {} "${trash_dir}" +`.
3. Missing roots are created by `mkdir -p`, even if they did not exist beforehand. If this is unintended, check that each root exists before creating its `.trash`.
4. Unconditional `mkdir -p "${trash_dir}"`: creates both `.trash` directories on every run even when nothing will move. Harmless but noisy; create it lazily on first actual move.
5. `-path "${2}"` performs glob matching, so a `.trash` path containing `*`/`?` could prune unexpected entries. Edge case; `-samefile` or an escaped pattern would be exact.
6. A destination name collision can overwrite an existing file in `.trash` without prompting. Detect collisions or use a safe unique-name policy before moving.

## bin/coolname

**Description:** Python3 generator that prints 10 random pronounceable pseudo-names of strictly alternating consonants/vowels; length is an optional argv override (default 6).

**Features:**

- `generate_pronounceable_name(length)` builds a name by strictly alternating consonant/vowel characters from fixed alphabet strings, seeded by a random first letter class.
- CLI: optional first argument sets name length; non-integer input falls back to default 6 with a warning on stdout.
- Prints 10 names per invocation; exposed on `PATH` via `home/.local/bin/coolname` symlink (listed in `tracked:59`).

**Illustrative example** (illustrative — not a real invocation from this repo):

```console
$ coolname 8
bevoxuca
kaxidavo
...
```

**Deprecation assessment: no evidence of deprecation; actively listed as a PATH tool.**

Evidence:

- Listed in [`tracked`](tracked) line 59 (`.local/bin/coolname`); symlink present in `home/.local/bin/` pointing at `../../../bin/coolname`.
- Not mentioned in `TODO.md`, `README.md`, or `docs/`; no X11-era dependencies (pure stdlib Python, no external tools).

**Issues and improvements:**

1. No length validation beyond `ValueError`: negative or zero argv length is accepted silently and prints 10 blank lines (`range(negative)` is empty). Reject `length < 1` with the same fallback message.
2. Warning goes to stdout, mixing diagnostics with generated names; use `sys.stderr` so output stays pipeable (`coolname 6 > names.txt`).
3. The strict alternation means every name is exactly `CVCV…` or `VCVC…` — acceptable for a novelty tool, but a comment would document that the "pronounceable" claim is limited to this pattern (no digraphs like `th`/`sh`).
4. Trivial script; no shebang-portability or policy concerns (Wayland-only policy unaffected). Minor: `random` is fine here since names are not secrets; no change needed.
