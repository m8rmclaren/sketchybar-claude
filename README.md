# sketchybar-claude

A [SketchyBar](https://github.com/FelixKratz/SketchyBar) widget that shows your
**Claude Code** usage — live token burn and cost for the current 5-hour billing
window, plus a popup with a 14-day history sparkline and per-model breakdown.

<!-- Add a screenshot: screenshot.png -->
<!-- ![screenshot](screenshot.png) -->

## What it shows

**In the bar** — humanized token count and whole-dollar cost for the active
5-hour window. The color shifts green → yellow → red as your burn rate climbs.
When there's no active window it reads `idle`.

**In the popup** (hover or click):

- **Live window** — total tokens, exact cost, burn rate (tok/min), time until
  the window resets, and which models were used.
- **History** — a sparkline of daily token totals and daily cost over the last
  14 days, plus a per-model usage bar breakdown with percentages.

## How it works

Data comes from [`ccusage`](https://github.com/ryoppippi/ccusage), which parses
your local Claude Code session logs in `~/.claude/projects/*.jsonl`. It runs
**offline** — no network, no auth. The figures are best-effort estimates from
your own logs, not Anthropic's authoritative plan limits (there's no public API
for Pro/Max subscription limits; `/usage` in the CLI is the only official view).
The 5-hour window is rolling and time-based, so "resets in" is accurate.

## Requirements

- macOS with [SketchyBar](https://github.com/FelixKratz/SketchyBar) installed
- [`jq`](https://jqlang.github.io/jq/) — `brew install jq`
- Node.js — so `ccusage` can run. If `ccusage` isn't on your `PATH`, the widget
  falls back to `npx -y ccusage` (first run installs into the npx cache).
  Optionally install it globally: `npm i -g ccusage`.
- The [SF Symbols](https://developer.apple.com/sf-symbols/) font (`sf-symbols`
  via Homebrew) for the icons, and a monospace font with block glyphs for the
  history bars (Menlo, preinstalled on macOS, works out of the box).

`awk`, `date`, and `sed` are the macOS/BSD built-ins — no GNU coreutils needed.

## Install

Clone anywhere you like (e.g. next to your other sketchybar plugins):

```sh
git clone https://github.com/m8rmclaren/sketchybar-claude \
  "$HOME/.config/sketchybar/plugins/sketchybar-claude"
```

Then source it from your `sketchybarrc`, anywhere in your right-side item block:

```sh
source "$HOME/.config/sketchybar/plugins/sketchybar-claude/claude.sh"
```

Reload the bar:

```sh
sketchybar --reload
```

That's it. The widget locates its own directory and wires the item to its own
plugin script — no `CONFIG_DIR` / `PLUGIN_DIR` assumptions.

### One-liner install helper

If you cloned somewhere else, `install.sh` will symlink the repo into your
sketchybar plugins directory and print the `source` line to add:

```sh
./install.sh
```

## Theming

The widget ships its own [Catppuccin Macchiato](https://catppuccin.com/) palette
and SF Symbols glyphs in [`claude_theme.sh`](claude_theme.sh), so it works
standalone. But every value uses `${VAR:-default}` — **if your config already
exports these, yours win** and the widget blends into your existing bar.

To match your own theme, either export the vars before sourcing `claude.sh`, or
just keep sourcing your own `colors.sh` first (as most sketchybar setups do).
Overridable variables:

| Kind   | Variables |
|--------|-----------|
| Colors | `MAGENTA` `BLUE` `GREEN` `ORANGE` `YELLOW` `RED` `GREY` |
| Fonts  | `FONT` (needs Bold/Semibold), `HIST_FONT` (monospace w/ block glyphs) |
| Icons  | `CLAUDE` `CLAUDE_TOKENS` `CLAUDE_COST` `CLAUDE_BURN` `CLAUDE_RESET` `CLAUDE_MODELS` `CLAUDE_HIST` `CLAUDE_COST_HIST` `CLAUDE_DOT` `LOADING` |

Colors are sketchybar's `0xAARRGGBB` format.

## Configuration

A few knobs at the top of the scripts:

- **Refresh interval** — `update_freq=120` (seconds) in
  [`claude.sh`](claude.sh). It also refreshes on wake and on hover.
- **History window** — `HIST_DAYS=14` in
  [`claude_plugin.sh`](claude_plugin.sh).
- **Burn-rate thresholds** — the yellow (`>=1000`) and red (`>=4000`) tok/min
  cutoffs in `claude_plugin.sh`'s `update()`.

## Credits

Usage data via [`ccusage`](https://github.com/ryoppippi/ccusage) by ryoppippi.
Built for [SketchyBar](https://github.com/FelixKratz/SketchyBar) by FelixKratz.

## License

MIT — see [LICENSE](LICENSE).
