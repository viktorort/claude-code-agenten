#!/usr/bin/env bash
# Moderne, dreizeilige Statusline fuer Claude Code: Kontext, Limits, Kosten, Projekt.
set -uo pipefail

if ! command -v jq >/dev/null 2>&1; then
  echo "Claude Code"
  exit 0
fi

input="$(cat)"
j() { printf '%s' "$input" | jq -r "$1" 2>/dev/null || true; }

model="$(j '.model.display_name // "Claude"')"
ctx_pct="$(j '.context_window.used_percentage // 0')"
ctx_used="$(j '.context_window.total_input_tokens // 0')"
ctx_size="$(j '.context_window.context_window_size // 0')"
fast="$(j '.fast_mode // false')"
thinking="$(j '.thinking.enabled // false')"
effort="$(j '.effort.level // empty')"
cost="$(j '.cost.total_cost_usd // 0')"
added="$(j '.cost.total_lines_added // 0')"
removed="$(j '.cost.total_lines_removed // 0')"
five_pct="$(j '.rate_limits.five_hour.used_percentage // empty')"
five_reset="$(j '.rate_limits.five_hour.resets_at // empty')"
week_pct="$(j '.rate_limits.seven_day.used_percentage // empty')"
week_reset="$(j '.rate_limits.seven_day.resets_at // empty')"
dir="$(j '.workspace.current_dir // empty')"
session="$(j '.session_name // empty')"

RESET='\033[0m'
BOLD='\033[1m'
MUTED='\033[38;2;130;130;130m'
TRACK='\033[38;2;55;55;55m'
SEP="${MUTED} · ${RESET}"

# Ganzzahl aus Prozentwert, leer oder fehlerhaft ergibt 0
whole() { local v="${1%.*}"; printf '%d' "${v:-0}" 2>/dev/null || printf '0'; }

# Farbe nach Auslastung: gruen, gelb, orange, rot
color_for() {
  local p; p="$(whole "$1")"
  if   (( p >= 90 )); then printf '\033[38;2;255;80;80m'
  elif (( p >= 75 )); then printf '\033[38;2;255;160;60m'
  elif (( p >= 50 )); then printf '\033[38;2;240;210;90m'
  else                     printf '\033[38;2;110;220;140m'
  fi
}

# Balken aus Blöcken: gefüllter Teil in Ampelfarbe, Rest gedämpft
bar() {
  local p; p="$(whole "$1")"
  local w=$2
  local filled=$(( p * w / 100 ))
  (( filled > w )) && filled=$w
  (( filled < 0 )) && filled=0
  local c; c="$(color_for "$p")"
  local out="" i
  for ((i = 0; i < w; i++)); do
    if (( i < filled )); then out+="${c}█"; else out+="${TRACK}░"; fi
  done
  printf '%b%b' "$out" "$RESET"
}

# Reset als Unix-Zeit, akzeptiert Epoch, ISO mit Z oder mit Offset
to_epoch() {
  local v="$1"
  [[ -z "$v" ]] && return 0
  if [[ "$v" =~ ^[0-9]+$ ]]; then
    printf '%s' "$v"
    return 0
  fi
  local clean
  clean="$(printf '%s' "$v" | sed -E 's/\.[0-9]+//; s/Z$/+0000/; s/([+-][0-9]{2}):([0-9]{2})$/\1\2/')"
  date -j -f "%Y-%m-%dT%H:%M:%S%z" "$clean" "+%s" 2>/dev/null
}

# Restzeit bis zum Reset: "2 T 5 Std", "3 Std 12 Min" oder "jetzt"
remaining() {
  local epoch; epoch="$(to_epoch "$1")"
  [[ -z "$epoch" ]] && return 0
  local diff=$(( epoch - $(date +%s) ))
  if (( diff < 60 )); then printf 'jetzt'; return 0; fi
  local d=$(( diff / 86400 )) h=$(( diff % 86400 / 3600 )) m=$(( diff % 3600 / 60 ))
  if (( d > 0 )); then printf '%d T %d Std' "$d" "$h"
  else printf '%d Std %d Min' "$h" "$m"
  fi
}

# Tokens kompakt: 68k, 1.2M
compact() {
  awk -v v="${1:-0}" 'BEGIN{
    v = v + 0
    if (v >= 1000000) printf "%.1fM", v / 1000000
    else if (v >= 1000) printf "%dk", v / 1000
    else printf "%d", v
  }'
}

# --- Zeile 1: Modell, Kontext, Modus ---------------------------------------
flags=""
[[ "$fast" == "true" ]] && flags+="🔥 "
[[ "$thinking" == "true" ]] && flags+="🧠 "

ctx_p="$(whole "$ctx_pct")"
line1="${flags}${BOLD}${model}${RESET}${SEP}$(bar "$ctx_p" 16) $(color_for "$ctx_p")${ctx_p}%${RESET}"
line1+="${SEP}${MUTED}$(compact "$ctx_used")/$(compact "$ctx_size") Tokens${RESET}"
[[ -n "$effort" ]] && line1+="${SEP}${MUTED}Aufwand ${RESET}${effort}"

# --- Zeile 2: Limits, Kosten, Zeilen ---------------------------------------
line2=""
if [[ -n "$five_pct" ]]; then
  f="$(whole "$five_pct")"
  line2+="${MUTED}5h${RESET} $(bar "$f" 10) $(color_for "$f")${f}%${RESET}"
  r="$(remaining "$five_reset")"
  [[ -n "$r" ]] && line2+=" ${MUTED}↻ in ${r}${RESET}"
fi
if [[ -n "$week_pct" ]]; then
  w="$(whole "$week_pct")"
  [[ -n "$line2" ]] && line2+="   "
  line2+="${MUTED}7d${RESET} $(bar "$w" 10) $(color_for "$w")${w}%${RESET}"
  r="$(remaining "$week_reset")"
  [[ -n "$r" ]] && line2+=" ${MUTED}↻ in ${r}${RESET}"
fi
[[ -n "$line2" ]] && line2+="${SEP}"
cost_s="$(LC_NUMERIC=C awk -v v="$cost" 'BEGIN{printf "%.2f", v+0}')"
line2+="${cost_s/./,} \$${SEP}\033[38;2;110;220;140m+$(whole "$added")${RESET} \033[38;2;255;80;80m−$(whole "$removed")${RESET}"

# --- Zeile 3: Projekt, Git, Sitzung ----------------------------------------
folder="$(basename "${dir:-.}" 2>/dev/null || echo "?")"
line3="${MUTED}📁${RESET} ${folder}"

if [[ -n "$dir" ]] && git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "?")"
  changed="$(git -C "$dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  line3+="${SEP}⎇ ${branch}"
  (( changed > 0 )) && line3+=" ${MUTED}(${changed} geändert)${RESET}"
fi
[[ -n "$session" ]] && line3+="${SEP}${session}"

printf '%b\n%b\n%b\n' "$line1" "$line2" "$line3"
