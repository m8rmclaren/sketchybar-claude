#!/bin/bash

# Self-contained theme for the Claude usage widget.
#
# Every value uses ${VAR:-default}, so if your existing sketchybar config
# already exports these (e.g. from a colors.sh / icons.sh you source in
# sketchybarrc), YOUR values win and the widget blends into your bar. If you
# export nothing, these Catppuccin-Macchiato defaults + SF Symbols glyphs make
# the widget work standalone with zero extra setup.
#
# To customize without touching this file, export the vars before you source
# claude.sh in your sketchybarrc.

# --- Colors -----------------------------------------------------------------
export MAGENTA="${MAGENTA:-0xffc6a0f6}"
export BLUE="${BLUE:-0xff8aadf4}"
export GREEN="${GREEN:-0xffa6da95}"
export ORANGE="${ORANGE:-0xfff5a97f}"
export YELLOW="${YELLOW:-0xffeed49f}"
export RED="${RED:-0xffed8796}"
export GREY="${GREY:-0xff939ab7}"

# --- Fonts ------------------------------------------------------------------
# FONT needs Bold/Semibold variants. HIST_FONT must be a monospace family that
# ships the block/sparkline glyphs (▁▂▃▄▅▆▇█ ░) — SF Pro lacks them, Menlo has
# them and keeps the history bars column-aligned.
export FONT="${FONT:-SF Pro}"
export HIST_FONT="${HIST_FONT:-Menlo}"

# --- Icons (SF Symbols code points) -----------------------------------------
export LOADING="${LOADING:-􀖇}"
export CLAUDE="${CLAUDE:-􀆿}"
export CLAUDE_TOKENS="${CLAUDE_TOKENS:-􀅴}"
export CLAUDE_COST="${CLAUDE_COST:-􀖎}"
export CLAUDE_BURN="${CLAUDE_BURN:-􀋥}"
export CLAUDE_RESET="${CLAUDE_RESET:-􀐫}"
export CLAUDE_MODELS="${CLAUDE_MODELS:-􀪬}"
export CLAUDE_HIST="${CLAUDE_HIST:-$CLAUDE_MODELS}"    # stacked-bars glyph, reused for the token history sparkline row
export CLAUDE_COST_HIST="${CLAUDE_COST_HIST:-$CLAUDE_COST}"  # dollarsign glyph, reused for the daily-cost sparkline row
export CLAUDE_DOT="${CLAUDE_DOT:-●}"                   # per-model legend swatch (recolored at runtime)
