#!/usr/bin/env bash

# Runs the complete Development test suite sequentially on the requested
# simulator matrix. It never creates or erases simulators.
#
# Examples:
#   ./Scripts/run-device-matrix.sh
#   REQUIRE_ALL_DEVICES=0 ./Scripts/run-device-matrix.sh
#   SCHEME=Staging ONLY_TESTING=merlot_tracking_appUITests ./Scripts/run-device-matrix.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
WORKSPACE="${WORKSPACE:-${PROJECT_ROOT}/merlot_tracking_app.xcworkspace}"
SCHEME="${SCHEME:-Development}"
REQUIRE_ALL_DEVICES="${REQUIRE_ALL_DEVICES:-0}"
ONLY_TESTING="${ONLY_TESTING:-}"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
RESULTS_DIR="${RESULTS_DIR:-${TMPDIR:-/tmp}/merlot-test-matrix-${TIMESTAMP}}"

readonly DEVICE_NAMES=(
  "iPad (A16)"
  "iPhone 11 Pro"
  "iPhone 17 Pro Max"
  "iPhone Duo"
)

if [[ ! -d "${WORKSPACE}" ]]; then
  echo "Workspace not found: ${WORKSPACE}" >&2
  exit 2
fi

mkdir -p "${RESULTS_DIR}"

safe_file_name() {
  local value="$1"
  echo "${value// /-}" | tr -cd '[:alnum:]-'
}

simulator_udid() {
  local device_name="$1"

  # Match the UUID's parentheses rather than the model's parentheses
  # (for example, "iPad (A16) (...UUID...)").
  xcrun simctl list devices available |
    grep -F "${device_name} (" |
    sed -E 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/' |
    head -n 1
}

passed=()
failed=()
missing=()

echo "Running ${SCHEME} tests on ${#DEVICE_NAMES[@]} requested simulators"
echo "Result bundles: ${RESULTS_DIR}"

for device_name in "${DEVICE_NAMES[@]}"; do
  udid="$(simulator_udid "${device_name}")"

  if [[ -z "${udid}" ]]; then
    printf '\nSKIP  %s — simulator is not installed or unavailable.\n' "${device_name}"
    missing+=("${device_name}")
    continue
  fi

  printf '\nTEST  %s (%s)\n' "${device_name}" "${udid}"
  xcrun simctl boot "${udid}" >/dev/null 2>&1 || true

  if ! xcrun simctl bootstatus "${udid}" -b; then
    echo "FAIL  ${device_name} — simulator did not finish booting." >&2
    failed+=("${device_name} (boot)")
    continue
  fi

  result_bundle="${RESULTS_DIR}/$(safe_file_name "${device_name}").xcresult"
  command=(
    xcodebuild
    -workspace "${WORKSPACE}"
    -scheme "${SCHEME}"
    -destination "platform=iOS Simulator,id=${udid}"
    -resultBundlePath "${result_bundle}"
    test
  )

  if [[ -n "${ONLY_TESTING}" ]]; then
    command+=("-only-testing:${ONLY_TESTING}")
  fi

  if "${command[@]}"; then
    echo "PASS  ${device_name}"
    passed+=("${device_name}")
  else
    echo "FAIL  ${device_name}" >&2
    failed+=("${device_name}")
  fi
done

printf '\n========== Device matrix summary ==========\n'
printf 'Passed (%d): %s\n' "${#passed[@]}" "${passed[*]:-none}"
printf 'Failed (%d): %s\n' "${#failed[@]}" "${failed[*]:-none}"
printf 'Missing (%d): %s\n' "${#missing[@]}" "${missing[*]:-none}"
echo "Result bundles: ${RESULTS_DIR}"

if (( ${#failed[@]} > 0 )); then
  exit 1
fi

if [[ "${REQUIRE_ALL_DEVICES}" == "1" ]] && (( ${#missing[@]} > 0 )); then
  echo "Set REQUIRE_ALL_DEVICES=0 to allow unavailable simulators to be skipped." >&2
  exit 1
fi
