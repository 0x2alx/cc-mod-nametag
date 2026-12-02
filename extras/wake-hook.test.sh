#!/bin/sh
# Tests for wake-hook.sh. Run: sh extras/wake-hook.test.sh (needs sh, sed, head, mktemp).
here=$(cd "$(dirname "$0")" && pwd)
hook="$here/wake-hook.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CLAUDE_CONFIG_DIR="$tmp"
mkdir -p "$tmp/nametag/wake"

fails=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; fails=$((fails + 1)); fi
}

sid=11111111-aaaa-4000-8000-000000000001
file="$tmp/nametag/wake/$sid"
answer='{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":"Builder"}}'

# the file the mod writes: line 1 the marked name as JSON, line 2 the answer
wake() { printf '%s\n%s\n' "$1" "$answer" > "$file"; }
# the hook's input for a prompt: the session's id and its name now (a JSON string)
prompt() { printf '{"session_id":"%s","session_title":%s,"prompt":"hi"}' "$sid" "$1"; }
promptSpaced() { printf '{"session_id":"%s","session_title": %s,"prompt":"hi"}' "$sid" "$1"; }

wake '"💤 Builder"'
check "name still the marked one: answers" "$answer" "$(prompt '"💤 Builder"' | sh "$hook")"
check "same, with a space after the colon: answers" "$answer" "$(promptSpaced '"💤 Builder"' | sh "$hook")"
check "name changed since: prints nothing" "" "$(prompt '"Another name"' | sh "$hook")"
check "name is a prefix of the marked one: prints nothing" "" "$(prompt '"💤 Build"' | sh "$hook")"

wake '"[💤] Builder"'
check "bracketed mark, same name: answers" "$answer" "$(prompt '"[💤] Builder"' | sh "$hook")"
check "bracketed mark is not a glob: another name prints nothing" "" "$(prompt '"💤 Builder"' | sh "$hook")"

wake '"💤 Build*"'
check "a * in the name is literal: prints nothing for another name" "" "$(prompt '"💤 Builder"' | sh "$hook")"

: > "$file"
check "empty file (mark off): prints nothing" "" "$(prompt '"💤 Builder"' | sh "$hook")"

rm -f "$file"
check "missing file: prints nothing" "" "$(prompt '"💤 Builder"' | sh "$hook")"

wake '"💤 Builder"'
check "no session id in the input: prints nothing" "" "$(printf '{"session_title":"💤 Builder"}' | sh "$hook")"

printf '%s' "$(prompt '"💤 Builder"')" | sh "$hook" > /dev/null
check "exit status is 0" "0" "$?"
rm -f "$file"
prompt '"x"' | sh "$hook" > /dev/null
check "exit status is 0 with no file" "0" "$?"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
