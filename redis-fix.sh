#!/usr/bin/env bash
#
# redis-fix.sh — safely patch the gb18030 decode bug in redis-rogue-server.py
#
# Usage:
#   ./redis-fix.sh              # backup + apply fix (default target in same dir)
#   ./redis-fix.sh patch FILE   # backup + apply fix to FILE
#   ./redis-fix.sh restore FILE # roll back to the most recent backup
#
set -euo pipefail

# ---- figure out which file we're working on --------------------------------
ACTION="${1:-patch}"
# if first arg is an action keyword, file is 2nd arg; otherwise first arg is file
case "$ACTION" in
  patch|restore) FILE="${2:-redis-rogue-server.py}" ;;
  *)             FILE="$ACTION"; ACTION="patch" ;;
esac

if [[ ! -f "$FILE" ]]; then
  echo "[!] File not found: $FILE"
  echo "    Run this from the redis-rogue-server folder, or pass the path:"
  echo "    ./redis-fix.sh patch /path/to/redis-rogue-server.py"
  exit 1
fi

BAK="${FILE}.bak"   # "golden" original, written only once and never overwritten

# ---- restore mode ----------------------------------------------------------
if [[ "$ACTION" == "restore" ]]; then
  if [[ ! -f "$BAK" ]]; then
    echo "[!] No backup found at $BAK — nothing to restore."
    exit 1
  fi
  cp -f "$BAK" "$FILE"
  echo "[+] Restored original from $BAK  ->  $FILE"
  exit 0
fi

# ---- patch mode ------------------------------------------------------------
# 1) keep ONE pristine copy (the golden backup) the first time only
if [[ ! -f "$BAK" ]]; then
  cp -p "$FILE" "$BAK"
  echo "[+] Golden backup saved: $BAK"
else
  echo "[=] Golden backup already exists: $BAK (left untouched)"
fi

# 2) also keep a timestamped snapshot so you never lose any state
TS="$(date +%Y%m%d-%H%M%S)"
cp -p "$FILE" "${FILE}.${TS}.bak"
echo "[+] Snapshot saved:     ${FILE}.${TS}.bak"

# 3) show what we're about to change
echo "[*] Lines that will be patched:"
grep -n "gb18030" "$FILE" || echo "    (no 'gb18030' found — see note at the end)"

# 4) do the replacement, tolerating bad bytes instead of crashing
#    handles both '...' and "..." quoting styles
sed -i \
  -e "s/\.decode('gb18030')/.decode('utf-8', errors='replace')/g" \
  -e "s/\.decode(\"gb18030\")/.decode('utf-8', errors='replace')/g" \
  -e "s/'gb18030'/'utf-8'/g" \
  -e "s/\"gb18030\"/\"utf-8\"/g" \
  "$FILE"

echo "[+] Patch applied to $FILE"
echo
echo "    If the shell works now  -> you're done."
echo "    If it behaves worse     -> roll back with:"
echo "        ./redis-fix.sh restore \"$FILE\""
