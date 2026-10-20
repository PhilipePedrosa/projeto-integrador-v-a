#!/usr/bin/env bash
# Runs the mutation tests of the domain layers and writes the report to build/mutation.
set -euo pipefail

cd "$(dirname "$0")/.."

readonly REPORT_DIR=${MUTATION_REPORT_DIR:-build/mutation}
readonly TEST_COMMAND=${MUTATION_TEST_COMMAND:-flutter test --exclude-tags quality}

domain_files() {
  find lib -path '*/domain/*' -name '*.dart' ! -name '*.g.dart' | sort
}

write_config() {
  local config=$1
  shift

  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<mutations version="1.1">'
    echo '  <files>'
    printf '    <file>%s</file>\n' "$@"
    echo '  </files>'
    echo '  <commands>'
    echo "    <command group=\"tests\" expected-return=\"0\" timeout=\"300\">$TEST_COMMAND</command>"
    echo '  </commands>'
    echo '</mutations>'
  } > "$config"
}

main() {
  local files
  read -r -a files <<< "${MUTATION_FILES:-$(domain_files | tr '\n' ' ')}"

  if [[ ${#files[@]} -eq 0 ]]; then
    echo 'No domain files yet.'
    exit 0
  fi

  mkdir -p "$REPORT_DIR"
  write_config "$REPORT_DIR/config.xml" "${files[@]}"

  local coverage=()
  if [[ -f coverage/lcov.info ]]; then
    coverage=(--coverage coverage/lcov.info)
  fi

  dart run mutation_test "${coverage[@]}" --format html --output "$REPORT_DIR" \
    "$REPORT_DIR/config.xml"
}

main "$@"
