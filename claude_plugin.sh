#!/bin/bash

# Claude Code usage widget — runtime / update logic.
#
# Data source: `ccusage`, which estimates token usage / cost for the *current*
# 5-hour billing window by parsing the local session logs in
# ~/.claude/projects/*.jsonl. No network and no auth — these are estimates from
# your own logs, not Anthropic's authoritative plan limits (there is no public
# API for Pro/Max subscription limits; `/usage` in the CLI is the only official
# view). The 5h window is rolling and time-based, so "resets in" is real, while
# token/cost figures are best-effort estimates.

# Locate our own directory and load theme (colors/icons/fonts). The theme
# defers to anything the host sketchybar config already exports.
CLAUDE_PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CLAUDE_PLUGIN_DIR/claude_theme.sh"

# sketchybar launches plugins with a minimal PATH, so locate a node bin dir
# (nvm-managed installs are versioned) and the usual Homebrew locations.
NODE_BIN=$(ls -d "$HOME"/.nvm/versions/node/*/bin 2>/dev/null | sort -V | tail -n1)
export PATH="$NODE_BIN:/opt/homebrew/bin:/usr/local/bin:$PATH"

if command -v ccusage >/dev/null 2>&1; then
  RUN=(ccusage)
else
  RUN=(npx -y ccusage)   # first run installs into the npx cache, then reuses it
fi

humanize() { # tokens -> 1.2K / 3.4M / 5.6B
  awk -v n="$1" 'BEGIN{
    if (n>=1e9)      printf "%.1fB", n/1e9;
    else if (n>=1e6) printf "%.1fM", n/1e6;
    else if (n>=1e3) printf "%.1fK", n/1e3;
    else             printf "%d",    n;
  }'
}

# --- Historical usage --------------------------------------------------------
# `ccusage daily` reports one row per calendar day (same offline log source as
# the live block), each with a totalTokens figure and a per-model breakdown.
# We render two views in the popup:
#   * a sparkline of daily totals over the last HIST_DAYS days, and
#   * a bar per model showing its share of that window.
# Notes on portability: macOS /bin/bash is 3.2 (no associative arrays) and the
# stock awk isn't UTF-8 aware, so awk only does the numeric bucketing and bash
# maps bucket indices to the block glyphs.
HIST_DAYS=14
HIST_BAR_W=10
SPARK_CH=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)

model_color() { # short model name -> accent color
  case "$1" in
    *opus*)   printf '%s' "$MAGENTA" ;;
    *sonnet*) printf '%s' "$BLUE"    ;;
    *haiku*)  printf '%s' "$YELLOW"  ;;
    *fable*)  printf '%s' "$GREEN"   ;;
    *)        printf '%s' "$GREY"    ;;
  esac
}

history() {
  local DJSON START DATES i AGG IDXLIST PEAK TOTAL spark
  local CAGG CIDXLIST CTOTAL cspark
  local TSV grand t m short color filled pct bar k row

  DJSON="$("${RUN[@]}" daily --offline --json 2>/dev/null)"
  if [ -z "$DJSON" ] || [ "$(echo "$DJSON" | jq -r '.daily | length' 2>/dev/null)" = "0" ]; then
    sketchybar --set claude.hist.spark drawing=off \
               --set claude.hist.cost drawing=off  \
               --set claude.hist.m1 drawing=off    \
               --set claude.hist.m2 drawing=off    \
               --set claude.hist.m3 drawing=off    \
               --set claude.hist.m4 drawing=off
    return
  fi

  START="$(date -v-$((HIST_DAYS-1))d +%F)"
  DATES=""
  for ((i=HIST_DAYS-1;i>=0;i--)); do DATES="$DATES $(date -v-${i}d +%F)"; done

  # Sparkline: awk fills gaps with zero, buckets each day to 0-7, and reports
  # the peak + window total; bash turns the buckets into block glyphs.
  AGG="$(echo "$DJSON" | jq -r --arg s "$START" '
           .daily[] | select(.period >= $s) | "\(.period)\t\(.totalTokens)"' \
        | awk -v dates="$DATES" '
            { tok[$1]=$2 }
            END{
              n=split(dates,D," "); maxv=0; total=0
              for(i=1;i<=n;i++){ v=tok[D[i]]+0; val[i]=v; if(v>maxv)maxv=v; total+=v }
              out=""
              for(i=1;i<=n;i++){
                v=val[i]
                if(maxv==0||v==0) idx=0
                else { idx=int(1+v*6/maxv); if(idx>7) idx=7 }
                out=out (i>1?" ":"") idx
              }
              printf "%s|%d|%d", out, maxv, total
            }')"
  IDXLIST="${AGG%%|*}"; AGG="${AGG#*|}"; PEAK="${AGG%%|*}"; TOTAL="${AGG#*|}"

  spark=""
  for i in $IDXLIST; do spark+="${SPARK_CH[$i]}"; done

  sketchybar --set claude.hist.spark drawing=on \
             label="$spark  $(humanize "$TOTAL") · ${HIST_DAYS}d"

  # Cost sparkline: same day-bucketing as tokens, but on per-day dollars, plus
  # the summed spend over the window. awk buckets floats fine; %.2f the total.
  CAGG="$(echo "$DJSON" | jq -r --arg s "$START" '
            .daily[] | select(.period >= $s) | "\(.period)\t\(.totalCost)"' \
         | awk -v dates="$DATES" '
             { cost[$1]=$2 }
             END{
               n=split(dates,D," "); maxv=0; total=0
               for(i=1;i<=n;i++){ v=cost[D[i]]+0; val[i]=v; if(v>maxv)maxv=v; total+=v }
               out=""
               for(i=1;i<=n;i++){
                 v=val[i]
                 if(maxv==0||v==0) idx=0
                 else { idx=int(1+v*6/maxv); if(idx>7) idx=7 }
                 out=out (i>1?" ":"") idx
               }
               printf "%s|%.2f", out, total
             }')"
  CIDXLIST="${CAGG%%|*}"; CTOTAL="${CAGG#*|}"

  cspark=""
  for i in $CIDXLIST; do cspark+="${SPARK_CH[$i]}"; done

  sketchybar --set claude.hist.cost drawing=on \
             label="$(printf '%s  $%s · %dd' "$cspark" "$CTOTAL" "$HIST_DAYS")"

  # Per-model breakdown: total tokens per model across the window, top first.
  TSV="$(echo "$DJSON" | jq -r --arg s "$START" '
           [ .daily[] | select(.period >= $s) | .modelBreakdowns[] ]
           | group_by(.modelName)
           | map({ m: .[0].modelName,
                   t: (map(.inputTokens + .outputTokens
                           + .cacheCreationTokens + .cacheReadTokens) | add) })
           | sort_by(-.t)[] | "\(.t)\t\(.m)"')"

  grand=0
  while IFS=$'\t' read -r t m; do [ -n "$t" ] && grand=$((grand+t)); done <<<"$TSV"
  [ "$grand" -eq 0 ] && grand=1

  row=0
  while IFS=$'\t' read -r t m; do
    [ -z "$t" ] && continue
    row=$((row+1)); [ "$row" -gt 4 ] && break
    short="$(echo "$m" | sed 's/^claude-//; s/-[0-9]\{6,\}$//')"
    color="$(model_color "$short")"
    filled=$(( (t*HIST_BAR_W + grand/2) / grand )); [ "$filled" -gt "$HIST_BAR_W" ] && filled=$HIST_BAR_W
    pct=$(( (t*100 + grand/2) / grand ))
    bar=""; k=0
    while [ "$k" -lt "$filled" ];    do bar+="█"; k=$((k+1)); done
    while [ "$k" -lt "$HIST_BAR_W" ]; do bar+="░"; k=$((k+1)); done
    sketchybar --set "claude.hist.m$row" drawing=on icon.color="$color" label.color="$color" \
               label="$(printf '%-13s %s %3d%%  %s' "$short" "$bar" "$pct" "$(humanize "$t")")"
  done <<<"$TSV"

  while [ "$row" -lt 4 ]; do row=$((row+1)); sketchybar --set "claude.hist.m$row" drawing=off; done
}

update() {
  # Historical view (independent of whether a 5h window is currently active).
  history

  JSON="$("${RUN[@]}" blocks --active --offline --json 2>/dev/null)"
  ACTIVE="$(echo "$JSON" | jq -r '.blocks | length' 2>/dev/null)"

  if [ -z "$ACTIVE" ] || [ "$ACTIVE" = "0" ] || [ "$ACTIVE" = "null" ]; then
    # No active 5h window -> idle.
    sketchybar --set claude.main icon.color=$GREY label.color=$GREY label="idle" \
               --set claude.tokens label="No active 5h window"                   \
               --set claude.cost   drawing=off                                   \
               --set claude.burn   drawing=off                                   \
               --set claude.reset  drawing=off                                   \
               --set claude.models drawing=off
    return
  fi

  read -r TOKENS COST IND REM MODELS <<<"$(echo "$JSON" | jq -r '
    .blocks[0] |
    [ .totalTokens,
      .costUSD,
      (.burnRate.tokensPerMinuteForIndicator // 0),
      (.projection.remainingMinutes // 0),
      ( .models | map(sub("claude-";"") | sub("-[0-9]+$";"")) | join(", ") )
    ] | @tsv' 2>/dev/null)"

  # Color cue from burn rate (ccusage's own indicator metric, cache-excluded).
  COLOR=$GREEN
  awk -v i="$IND" 'BEGIN{exit !(i>=4000)}' && COLOR=$RED
  [ "$COLOR" = "$GREEN" ] && { awk -v i="$IND" 'BEGIN{exit !(i>=1000)}' && COLOR=$YELLOW; }

  H_TOKENS="$(humanize "$TOKENS")"
  H_BURN="$(humanize "$IND")"
  RESET="$(printf '%dh %02dm' $((REM/60)) $((REM%60)))"

  # Main label: humanized tokens + whole-dollar cost.
  sketchybar --set claude.main icon.color=$COLOR label.color=$COLOR \
                   label="$(printf '%s · $%.0f' "$H_TOKENS" "$COST")" \
             --set claude.tokens drawing=on label="$(printf '%s tokens' "$H_TOKENS")" \
             --set claude.cost   drawing=on label="$(printf '$%.2f this window' "$COST")" \
             --set claude.burn   drawing=on label="$(printf '%s tok/min' "$H_BURN")" \
             --set claude.reset  drawing=on label="resets in $RESET" \
             --set claude.models drawing=on label="$MODELS"
}

popup() { sketchybar --set claude.main popup.drawing=$1; }

case "$SENDER" in
  "routine"|"forced"|"claude.update") update ;;
  "system_woke") update ;;
  "mouse.entered") popup on ;;
  "mouse.exited"|"mouse.exited.global") popup off ;;
  "mouse.clicked") popup toggle ;;
esac
