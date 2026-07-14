#!/bin/bash

# Claude Code usage widget — item definitions.
#
# Source this file from your sketchybarrc, e.g.:
#   source "$HOME/.config/sketchybar/plugins/sketchybar-claude/claude.sh"
#
# It is self-contained: it locates its own directory, pulls in theme defaults
# (which defer to any colors/icons/fonts your config already exports), and
# points the item at its own plugin script. No CONFIG_DIR/PLUGIN_DIR required.

CLAUDE_PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CLAUDE_PLUGIN_DIR/claude_theme.sh"

POPUP_CLICK_SCRIPT="sketchybar --set \$NAME popup.drawing=toggle"

claude_main=(
  padding_right=6
  update_freq=120
  icon=$CLAUDE
  icon.font="$FONT:Bold:15.0"
  icon.color=$MAGENTA
  label=$LOADING
  label.color=$MAGENTA
  label.highlight_color=$MAGENTA
  popup.align=right
  script="$CLAUDE_PLUGIN_DIR/claude_plugin.sh"
  click_script="$POPUP_CLICK_SCRIPT"
)

# Each popup row: an icon on the left, value as the label.
popup_row=(
  background.corner_radius=12
  padding_left=8
  padding_right=8
  icon.font="$FONT:Semibold:13.0"
  icon.padding_right=8
  label.font="$FONT:Semibold:13.0"
)

sketchybar --add event claude.update                          \
                                                              \
           --add item claude.main right                       \
           --set claude.main "${claude_main[@]}"              \
           --subscribe claude.main mouse.entered              \
                                   mouse.exited               \
                                   mouse.exited.global        \
                                   mouse.clicked              \
                                   system_woke                \
                                   claude.update              \
                                                              \
           --add item claude.tokens popup.claude.main         \
           --set claude.tokens "${popup_row[@]}"              \
                 icon="$CLAUDE_TOKENS" icon.color=$BLUE       \
                                                              \
           --add item claude.cost popup.claude.main           \
           --set claude.cost "${popup_row[@]}"                \
                 icon="$CLAUDE_COST" icon.color=$GREEN        \
                                                              \
           --add item claude.burn popup.claude.main           \
           --set claude.burn "${popup_row[@]}"                \
                 icon="$CLAUDE_BURN" icon.color=$ORANGE       \
                                                              \
           --add item claude.reset popup.claude.main          \
           --set claude.reset "${popup_row[@]}"               \
                 icon="$CLAUDE_RESET" icon.color=$YELLOW      \
                                                              \
           --add item claude.models popup.claude.main         \
           --set claude.models "${popup_row[@]}"              \
                 icon="$CLAUDE_MODELS" icon.color=$GREY

# History section: a sparkline of daily token totals + a per-model breakdown
# over the last N days (see claude_plugin.sh). Block/sparkline glyphs live in
# Menlo (SF Pro lacks them), so these rows override label.font to a monospace
# family — which also keeps the bars column-aligned.
hist_row=(
  "${popup_row[@]}"
  label.font="$HIST_FONT:Regular:12.0"
)

sketchybar --add item claude.hist.spark popup.claude.main        \
           --set claude.hist.spark "${hist_row[@]}"               \
                 icon="$CLAUDE_HIST" icon.color=$MAGENTA          \
                                                                  \
           --add item claude.hist.cost popup.claude.main          \
           --set claude.hist.cost "${hist_row[@]}"                \
                 icon="$CLAUDE_COST_HIST" icon.color=$GREEN       \
                                                                  \
           --add item claude.hist.m1 popup.claude.main            \
           --set claude.hist.m1 "${hist_row[@]}" icon="$CLAUDE_DOT"\
                                                                  \
           --add item claude.hist.m2 popup.claude.main            \
           --set claude.hist.m2 "${hist_row[@]}" icon="$CLAUDE_DOT"\
                                                                  \
           --add item claude.hist.m3 popup.claude.main            \
           --set claude.hist.m3 "${hist_row[@]}" icon="$CLAUDE_DOT"\
                                                                  \
           --add item claude.hist.m4 popup.claude.main            \
           --set claude.hist.m4 "${hist_row[@]}" icon="$CLAUDE_DOT"
