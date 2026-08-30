#!/usr/bin/env bash
set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/bin/aged"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

failures=0

fail() {
   printf 'FAIL: %s\n' "$1" >&2
   failures=$((failures + 1))
}

assert_file() {
   local name=$1 expected=$2 path=$3 actual
   actual=$(cat "$path")
   [[ "$actual" == "$expected" ]] || \
      fail "$name: expected <$expected>, got <$actual>"
}

assert_rc() {
   local name=$1 expected=$2 actual=$3
   [[ "$actual" -eq "$expected" ]] || \
      fail "$name: expected exit $expected, got $actual"
}

run() {
   local name=$1 expected=$2 file=$3 rc
   shift 3
   "$BIN" "$file" "$@" >"$TMP/out" 2>"$TMP/err"
   rc=$?
   assert_rc "$name" "$expected" "$rc"
}

if [[ ! -x "$BIN" ]]; then
   printf 'FAIL: executable not found: %s\n' "$BIN" >&2
   exit 1
fi

"$BIN" >"$TMP/out" 2>"$TMP/err"
assert_rc 'no arguments' 1 "$?"
grep -q 'usage: aged' "$TMP/err" || fail 'no arguments: missing usage'

printf 'old\n' > "$TMP/missing-operand"
run 'missing operand' 1 "$TMP/missing-operand" old

printf 'old\n' > "$TMP/argv"
run 'argv edit' 0 "$TMP/argv" old new
assert_file 'argv content' new "$TMP/argv"
[[ -s "$TMP/out" ]] || fail 'argv: expected diff on stdout'

printf 'old\n' > "$TMP/mode"
chmod 700 "$TMP/mode"
run 'mode preservation' 0 "$TMP/mode" old new
[[ "$(stat -c '%a' "$TMP/mode")" == 700 ]] || fail 'mode preservation: mode changed'
[[ ! -s "$TMP/err" ]] || fail 'argv: unexpected stderr'

printf 'old\n' > "$TMP/extra"
run 'extra argument' 1 "$TMP/extra" old new ignored
assert_file 'extra unchanged' old "$TMP/extra"

printf 'same\n' > "$TMP/noop"
run 'no effective change' 1 "$TMP/noop" same same
grep -q 'no effective change' "$TMP/err" || fail 'no-op: missing diagnostic'

printf 'old\n' > "$TMP/delim"
printf 'old\n---\nnew\n' | "$BIN" -d --- "$TMP/delim" \
   >"$TMP/out" 2>"$TMP/err"
assert_rc 'delimiter edit' 0 "$?"
assert_file 'delimiter content' new "$TMP/delim"

printf 'old\n' > "$TMP/multiple-delim"
printf 'old\n---\nnew\n---   \n' | "$BIN" -d --- "$TMP/multiple-delim" \
   >"$TMP/out" 2>"$TMP/err"
assert_rc 'multiple delimiters' 1 "$?"
grep -q 'multiple delimiter lines' "$TMP/err" || \
   fail 'multiple delimiters: missing diagnostic'
[[ ! -s "$TMP/out" ]] || fail 'multiple delimiters: unexpected stdout'
assert_file 'multiple delimiters unchanged' old "$TMP/multiple-delim"

printf 'old\n' > "$TMP/missing-delim"
printf 'old\nnew\n' | "$BIN" -d --- "$TMP/missing-delim" \
   >"$TMP/out" 2>"$TMP/err"
assert_rc 'missing delimiter' 1 "$?"
grep -q 'before delimiter' "$TMP/err" || \
   fail 'missing delimiter: missing diagnostic'
assert_file 'missing delimiter unchanged' old "$TMP/missing-delim"

printf 'one\ntwo\nthree\n' > "$TMP/multiline"
run 'multiline argv' 0 "$TMP/multiline" $'two\nthree' $'T\nTHREE'
assert_file 'multiline content' $'one\nT\nTHREE' "$TMP/multiline"

printf 'line1  \nline2X\n' > "$TMP/fuzzy-suffix"
run 'fuzzy suffix rejection' 1 "$TMP/fuzzy-suffix" \
   $'line1\nline2' $'A\nB'
assert_file 'fuzzy suffix unchanged' $'line1  \nline2X' "$TMP/fuzzy-suffix"

printf 'prefix\nxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\n' > "$TMP/similarity"
run 'similarity edit' 0 "$TMP/similarity" \
   $'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxy' REPLACED
assert_file 'similarity line boundary' $'prefix\nREPLACED' "$TMP/similarity"
grep -q 'Similarity match' "$TMP/out" || \
   fail 'similarity: missing diagnostic note'

: > "$TMP/empty"
run 'empty file insertion' 0 "$TMP/empty" '' inserted
assert_file 'empty insertion content' inserted "$TMP/empty"

printf 'delete me\n' > "$TMP/delete"
printf 'delete me\n---\n' | "$BIN" -d --- "$TMP/delete" \
   >"$TMP/out" 2>"$TMP/err"
assert_rc 'empty replacement' 0 "$?"
[[ ! -s "$TMP/delete" ]] || fail 'empty replacement: file not emptied'

printf 'x\r\ny\r\n' > "$TMP/crlf"
run 'CRLF edit' 0 "$TMP/crlf" $'x\ny' $'a\nb'
[[ "$(od -An -tx1 "$TMP/crlf" | tr -d ' \n')" == '610d0a620d0a' ]] || \
   fail 'CRLF: line endings changed'

printf 'café\n' > "$TMP/utf8"
printf 'café\n---\nCAFÉ\n' | "$BIN" -d --- "$TMP/utf8" \
   >"$TMP/out" 2>"$TMP/err"
assert_rc 'UTF-8 delimiter' 0 "$?"
[[ "$(od -An -tx1 "$TMP/utf8" | tr -d ' \n')" == '434146c3890a' ]] || \
   fail 'UTF-8: bytes changed incorrectly'
grep -Fqx -- '-café' "$TMP/out" || \
   fail 'UTF-8: old diff line was not emitted as UTF-8'
grep -Fqx -- '+CAFÉ' "$TMP/out" || \
   fail 'UTF-8: new diff line was not emitted as UTF-8'
: > "$TMP/large"
for i in $(seq 1 2500); do printf 'filler-%s\n' "$i" >> "$TMP/large"; done
printf 'needle   \n' >> "$TMP/large"
run 'large whitespace match' 0 "$TMP/large" $'needle\n' $'changed\n'
tail -n 1 "$TMP/large" | grep -qx changed || \
   fail 'large whitespace: replacement missing'

printf 'binary\0data\n' > "$TMP/binary"
run 'binary rejection' 1 "$TMP/binary" binary changed
grep -q 'binary' "$TMP/err" || fail 'binary: missing diagnostic'

: > "$TMP/oversize"
dd if=/dev/zero of="$TMP/oversize" bs=1M count=11 status=none
run 'oversize rejection' 1 "$TMP/oversize" x y
grep -q 'too large' "$TMP/err" || fail 'oversize: missing diagnostic'

printf 'target\n' > "$TMP/target"
chmod 700 "$TMP/target"
ln -s "$TMP/target" "$TMP/link"
run 'symlink rejection' 1 "$TMP/link" target changed
[[ -L "$TMP/link" ]] || fail 'symlink: link was replaced'
[[ "$(stat -c '%a' "$TMP/target")" == 700 ]] || \
   fail 'symlink: target mode changed'

run 'missing file' 1 "$TMP/not-found" old new
grep -q 'file not found' "$TMP/err" || fail 'missing file: missing diagnostic'

if [[ "$failures" -ne 0 ]]; then
   printf '%s CLI test(s) failed\n' "$failures" >&2
   exit 1
fi

printf 'CLI acceptance tests passed\n'
