#!/usr/bin/env bash
# Generate JaCoCo XML and HTML reports from existing execution data.
# The script never re-runs the tests and never treats missing data as zero coverage.
# Usage: bash docs/research/fred-001-build-integrity/generate-coverage-report.sh [REPO_ROOT]
set -u

ROOT="${1:-$(git rev-parse --show-toplevel)}"
cd "$ROOT" || exit 2

INIT="docs/research/fred-001-build-integrity/coverage.gradle"
EXEC_FILE="build/jacoco/test.exec"
XML_FILE="build/reports/jacoco/test/jacocoTestReport.xml"
HTML_FILE="build/reports/jacoco/test/html/index.html"
STATUS_FILE="build/coverage-status.txt"

write_status() {
    mkdir -p "$(dirname "$STATUS_FILE")"
    printf '%s\n' "$1" > "$STATUS_FILE"
    printf '%s\n' "$1"
}

if [ ! -s "$EXEC_FILE" ]; then
    write_status "COVERAGE_STATUS=NO_VALID_EXECUTION_DATA"
    echo "No valid JaCoCo execution data at $EXEC_FILE; coverage is unknown, not zero." >&2
    exit 2
fi

./gradlew --no-daemon --console=plain --dependency-verification=strict \
    -I "$INIT" jacocoTestReport -x test
rc=$?
if [ "$rc" -ne 0 ]; then
    write_status "COVERAGE_STATUS=REPORT_GENERATION_FAILED"
    exit 3
fi

if [ ! -s "$XML_FILE" ] || [ ! -s "$HTML_FILE" ]; then
    write_status "COVERAGE_STATUS=REPORT_OUTPUT_MISSING"
    exit 4
fi

write_status "COVERAGE_STATUS=REPORT_GENERATED"
echo "Coverage XML: $XML_FILE"
echo "Coverage HTML: $HTML_FILE"
exit 0
