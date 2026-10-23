#!/usr/bin/env bash
# Runs every local integration check and stops at the first failure.
set -euo pipefail

cd "$(dirname "$0")/.."

readonly PG_BIN=${PG_BIN:-/opt/homebrew/opt/postgresql@18/bin}
readonly PG_PORT=54318
readonly PG_DATABASE=conecta_test
readonly PG_PROVE=${PG_PROVE:-$HOME/perl5/bin/pg_prove}
readonly PG_PROVE_LIB=${PG_PROVE_LIB:-$HOME/perl5/lib/perl5}

database_dir=''

step() {
  printf '\n==> %s\n' "$1"
}

stop_database() {
  if [[ -n $database_dir ]]; then
    "$PG_BIN/pg_ctl" -D "$database_dir/data" -m immediate stop >/dev/null 2>&1 || true
    rm -rf "$database_dir"
  fi
}

check_format() {
  step 'Format'
  find lib test -name '*.dart' ! -name '*.g.dart' -print0 |
    xargs -0 dart format --output=none --set-exit-if-changed
}

check_analysis() {
  step 'Static analysis'
  flutter analyze
}

run_app_tests() {
  step 'App tests'
  flutter test --coverage --exclude-tags quality
}

run_quality_check() {
  step "$1"
  flutter test --tags "$2"
}

start_database() {
  database_dir=$(mktemp -d)
  "$PG_BIN/initdb" -D "$database_dir/data" -U postgres --auth=trust \
    --encoding=UTF8 --no-locale >/dev/null
  "$PG_BIN/pg_ctl" -D "$database_dir/data" -l "$database_dir/server.log" -w \
    -o "-p $PG_PORT -k $database_dir -c listen_addresses=''" start >/dev/null
}

run_database_tests() {
  step 'Database tests'
  start_database
  local psql=("$PG_BIN/psql" -h "$database_dir" -p "$PG_PORT" -U postgres -v ON_ERROR_STOP=1 -q)
  "${psql[@]}" -d postgres -c "create database $PG_DATABASE"
  "${psql[@]}" -d "$PG_DATABASE" -c 'create extension pgtap'
  "${psql[@]}" -d "$PG_DATABASE" -f tool/postgres/supabase_compat.sql
  for migration in supabase/migrations/*.sql; do
    [[ -e $migration ]] || continue
    "${psql[@]}" -d "$PG_DATABASE" -f "$migration"
  done
  PERL5LIB="$PG_PROVE_LIB" "$PG_PROVE" --psql-bin "$PG_BIN/psql" \
    -h "$database_dir" -p "$PG_PORT" -U postgres -d "$PG_DATABASE" \
    --ext .sql -r supabase/tests
}

run_edge_function_tests() {
  step 'Edge Function tests'
  if [[ -d supabase/functions ]]; then
    (cd supabase/functions && deno fmt --check && deno lint && deno test --permit-no-files)
  else
    echo 'No Edge Functions yet.'
  fi
}

run_station_server_tests() {
  step 'Station server tests'
  if command -v pwsh >/dev/null; then
    pwsh -NoProfile -Command '
      $config = New-PesterConfiguration
      $config.Run.Path = "station"
      $config.Run.Exit = $true
      Invoke-Pester -Configuration $config'
  else
    echo 'Skipped: PowerShell 7 (pwsh) is not installed on this computer.'
  fi
}

main() {
  trap stop_database EXIT
  flutter pub get >/dev/null
  check_format
  check_analysis
  run_app_tests
  run_quality_check 'Architecture test' architecture
  run_quality_check 'Cyclomatic complexity' complexity
  run_quality_check 'Dependency cycles' coupling
  run_quality_check 'Class diagram conformity' conformity
  run_quality_check 'Dependency licenses' licenses
  run_quality_check 'Minimum coverage' coverage
  run_database_tests
  run_edge_function_tests
  run_station_server_tests
  step 'All checks passed'
}

main "$@"
