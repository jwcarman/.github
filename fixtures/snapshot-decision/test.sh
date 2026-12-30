#!/usr/bin/env bash
#
# Copyright © 2026 James Carman
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# Runs the step that decides whether to publish a snapshot (the script given as $1) with stand-ins
# for ./mvnw and gh, and checks its decision in each case.
set -euo pipefail

step=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir bin
cat > mvnw <<'EOF'
#!/bin/sh
echo "$VERSION"
EOF
cat > bin/gh <<'EOF'
#!/bin/sh
case "$2" in
  */commits/main) echo "$TIP" ;;
  */compare/built...newer) [ -n "$COMPARISON" ] && echo "$COMPARISON" ;;
  *) exit 1 ;;
esac
EOF
chmod +x mvnw bin/gh
export PATH="$work/bin:$PATH" GITHUB_REPOSITORY=owner/library GITHUB_SHA=built GITHUB_OUTPUT="$work/output"

# expect <publish, or "failure"> <case> <version> <main's tip> <dry run> [<comparison>]
expect() {
  : > output
  if VERSION=$3 TIP=$4 DRY_RUN=$5 COMPARISON=${6:-} bash -e "$step" > log 2>&1; then
    actual=$(sed -n 's/^publish=//p' output)
  else
    actual=failure
  fi
  echo "$2: $actual"
  [ "$actual" = "$1" ] || { cat log; echo "::error::$2: expected $1, got $actual"; exit 1; }
}

# changed <status> <file>...
changed() {
  local status=$1
  shift
  jq -nc --arg status "$status" '{$status, files: [$ARGS.positional[] | {filename: .}]}' --args "$@"
}

expect true 'the newest commit' 1.0.0-SNAPSHOT built false
expect false 'a release version' 1.0.0 built false
expect true 'a dry run of an older commit' 1.0.0-SNAPSHOT newer true
expect true 'docs since' 1.0.0-SNAPSHOT newer false \
  "$(changed ahead docs/index.md README.md core/README.md mkdocs.yml llms.txt context7.json)"
expect false 'code since' 1.0.0-SNAPSHOT newer false "$(changed ahead pom.xml)"
expect false 'docs and code since' 1.0.0-SNAPSHOT newer false "$(changed ahead README.md core/pom.xml)"
expect false 'Markdown under src since' 1.0.0-SNAPSHOT newer false \
  "$(changed ahead core/src/test/resources/page.md)"
expect false 'code renamed to docs since' 1.0.0-SNAPSHOT newer false \
  '{"status":"ahead","files":[{"filename":"docs/a.txt","previous_filename":"core/a.txt"}]}'
expect false 'a rewritten main' 1.0.0-SNAPSHOT newer false "$(changed diverged README.md)"
expect false 'more files than the API lists' 1.0.0-SNAPSHOT newer false \
  "$(changed ahead $(seq -f 'docs/%g.md' 300))"
expect failure 'no answer from GitHub' 1.0.0-SNAPSHOT newer false
