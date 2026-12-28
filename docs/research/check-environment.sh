#!/usr/bin/env bash
# Non-destructive environment check for Fred research.
# Checks tools, Java 17, Git configuration, LF fixtures, and Gradle wrapper files.
# It does not install software, edit files, or run a build unless --with-gradle is used.

set -u

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)"
FAILURES=0
WARNINGS=0
RUN_GRADLE=0

usage() {
    cat <<'EOF'
Usage: bash docs/research/check-environment.sh [--with-gradle] [--help]

Options:
  --with-gradle   Also run the Gradle wrapper --version check using JDK 17.
  --help          Show this help.

Environment:
  JAVA17_HOME        Path to JDK 17 (preferred).
  JAVA_HOME          Current shell Java; set to JDK 17 before Gradle commands.
  FRED_RESEARCH_ROOT Optional private workspace root (informational).
  GRADLE_USER_HOME   Optional shared Gradle cache override.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --with-gradle) RUN_GRADLE=1 ;;
        --help|-h) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

pass() { printf 'PASS: %s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*"; WARNINGS=$((WARNINGS + 1)); }
fail() { printf 'FAIL: %s\n' "$*"; FAILURES=$((FAILURES + 1)); }
info() { printf 'INFO: %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

normalize_path() {
    if have cygpath; then
        cygpath -u "$1" 2>/dev/null || printf '%s\n' "$1"
    else
        printf '%s\n' "$1"
    fi
}

jdk_tool_path() {
    jdk_dir="$1"
    tool="$2"
    if [ -x "$jdk_dir/bin/$tool.exe" ]; then
        printf '%s\n' "$jdk_dir/bin/$tool.exe"
    elif [ -x "$jdk_dir/bin/$tool" ]; then
        printf '%s\n' "$jdk_dir/bin/$tool"
    fi
}

java_major_version() {
    java_bin="$1"
    "$java_bin" -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\).*/\1/p' | head -n 1
}

printf 'Fred research environment check\n'
printf 'Repository: %s\n\n' "$REPO_ROOT"

# Required commands
for cmd in git gh curl jq openssl gpg unzip tar gzip rg bash; do
    if have "$cmd"; then
        pass "$cmd found: $(command -v "$cmd")"
    else
        fail "$cmd is missing"
    fi
done

# Python 3: reject the Windows Store alias when it is not a working Python 3.
PYTHON_BIN=""
for candidate in python3 python; do
    if have "$candidate"; then
        py_out="$("$candidate" --version 2>&1 || true)"
        case "$py_out" in
            Python\ 3.*)
                PYTHON_BIN="$candidate"
                pass "Python 3 found: $(command -v "$candidate") ($py_out)"
                break
                ;;
        esac
    fi
done
if [ -z "$PYTHON_BIN" ]; then
    fail "No working Python 3 found (tried python3 and python)"
fi

# SHA-256 utility
if have sha256sum; then
    pass "SHA-256 utility: $(command -v sha256sum)"
elif have shasum && shasum -a 256 /dev/null >/dev/null 2>&1; then
    pass "SHA-256 utility: $(command -v shasum) -a 256"
else
    fail "No SHA-256 utility found (need sha256sum or shasum)"
fi

# ZIP creator
if have zip; then
    pass "ZIP creator: $(command -v zip)"
elif have 7z; then
    pass "ZIP creator: $(command -v 7z) (supports ZIP archives)"
elif have 7za; then
    pass "ZIP creator: $(command -v 7za) (supports ZIP archives)"
else
    fail "No ZIP creator found (need zip, 7z, or 7za)"
fi

# Java 17 discovery
CANDIDATES=("")
if [ -n "${JAVA17_HOME:-}" ]; then
    CANDIDATES+=("$(normalize_path "$JAVA17_HOME")")
fi
if [ -n "${FRED_JAVA17_HOME:-}" ]; then
    CANDIDATES+=("$(normalize_path "$FRED_JAVA17_HOME")")
fi
if [ -n "${JAVA_HOME:-}" ]; then
    CANDIDATES+=("$(normalize_path "$JAVA_HOME")")
fi
if have java; then
    path_java="$(command -v java)"
    if [ "$(java_major_version "$path_java")" = "17" ]; then
        CANDIDATES+=("$(CDPATH= cd -- "$(dirname -- "$path_java")/.." && pwd)")
    fi
fi
for candidate in \
    "$HOME"/tools/jdk-17* \
    "$HOME"/.jdks/*17* \
    /usr/lib/jvm/*17* \
    /usr/lib/jvm/*-17-* \
    "/c/Program Files/Eclipse Adoptium"/jdk-17*; do
    if [ -d "$candidate" ]; then
        CANDIDATES+=("$candidate")
    fi
done

JAVA17_DIR=""
if [ "${#CANDIDATES[@]}" -gt 0 ]; then
    for candidate in "${CANDIDATES[@]}"; do
        [ -n "$candidate" ] || continue
        java_bin="$(jdk_tool_path "$candidate" java)"
        if [ -n "$java_bin" ] && [ "$(java_major_version "$java_bin")" = "17" ]; then
            JAVA17_DIR="$candidate"
            break
        fi
    done
fi

if [ -n "$JAVA17_DIR" ]; then
    java17_bin="$(jdk_tool_path "$JAVA17_DIR" java)"
    pass "JDK 17 found: $JAVA17_DIR ($("$java17_bin" -version 2>&1 | head -n 1))"
    for tool in java javac javap jar javadoc jdeps jcmd jstack jshell; do
        tool_bin="$(jdk_tool_path "$JAVA17_DIR" "$tool")"
        if [ -n "$tool_bin" ]; then
            pass "JDK 17 tool present: $tool"
        else
            fail "JDK 17 tool missing: $tool (JDK: $JAVA17_DIR)"
        fi
    done
    jfr_bin="$(jdk_tool_path "$JAVA17_DIR" jfr)"
    if [ -n "$jfr_bin" ]; then
        pass "JDK 17 optional tool present: jfr"
    else
        info "JDK 17 optional tool not found: jfr"
    fi
else
    fail "JDK 17 not found. Set JAVA17_HOME to a JDK 17 directory."
fi

# Current shell Java selection
if [ -n "${JAVA_HOME:-}" ]; then
    current_home="$(normalize_path "$JAVA_HOME")"
    current_java="$(jdk_tool_path "$current_home" java)"
    current_major=""
    if [ -n "$current_java" ]; then
        current_major="$(java_major_version "$current_java")"
    fi
    if [ "$current_major" = "17" ]; then
        pass "JAVA_HOME selects Java 17 for this shell"
    else
        warn "Current JAVA_HOME does not select Java 17 (major: ${current_major:-unknown}). Run: export JAVA_HOME=\"\$JAVA17_HOME\""
    fi
else
    if have java && [ "$(java_major_version "$(command -v java)")" = "17" ]; then
        pass "java on PATH is Java 17"
    else
        warn "JAVA_HOME is not set for this shell. Run: export JAVA_HOME=\"\$JAVA17_HOME\" before Gradle commands"
    fi
fi

# Git repository checks
if have git; then
    if git -C "$REPO_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        pass "Git work tree: $REPO_ROOT"
        origin_url="$(git -C "$REPO_ROOT" remote get-url origin 2>/dev/null || true)"
        upstream_url="$(git -C "$REPO_ROOT" remote get-url upstream 2>/dev/null || true)"
        case "$origin_url" in
            *smartyhall/fred*) pass "origin remote: $origin_url" ;;
            *) warn "origin remote is not smartyhall/fred: ${origin_url:-unset}" ;;
        esac
        case "$upstream_url" in
            *hyphanet/fred*) pass "upstream remote: $upstream_url" ;;
            *) warn "upstream remote is not hyphanet/fred: ${upstream_url:-unset}" ;;
        esac
        if git -C "$REPO_ROOT" cat-file -e \
            '0b8434c57740a13144fe1372a2dd06f1b74bbcc5^{commit}' 2>/dev/null; then
            pass "FRED-000 base revision exists locally"
        else
            warn "FRED-000 base revision not found locally: 0b8434c57740a13144fe1372a2dd06f1b74bbcc5"
        fi
        eol_config="$(git -C "$REPO_ROOT" config --get core.autocrlf 2>/dev/null || true)"
        case "$eol_config" in
            false|input) pass "repository core.autocrlf is $eol_config" ;;
            *) warn "repository core.autocrlf is ${eol_config:-unset}; set it to false to avoid CRLF fixture failures" ;;
        esac
    else
        fail "Not a Git work tree: $REPO_ROOT"
    fi
fi

# LF-sensitive test fixtures
LF_BAD=0
for fixture in \
    "$REPO_ROOT/test/freenet/client/filter/m3u/safe.m3u" \
    "$REPO_ROOT/test/freenet/clients/http/templates/pebble-utils-test-simple.html"; do
    if [ -f "$fixture" ]; then
        if LC_ALL=C grep -q $'\r' "$fixture" 2>/dev/null; then
            fail "Fixture has CRLF line endings: ${fixture#$REPO_ROOT/}"
            LF_BAD=1
        fi
    fi
done
if [ "$LF_BAD" -eq 0 ]; then
    pass "LF-sensitive test fixtures use LF line endings"
fi

# Gradle wrapper and verification metadata
for required_file in \
    gradlew \
    gradlew.bat \
    gradle/wrapper/gradle-wrapper.jar \
    gradle/wrapper/gradle-wrapper.properties \
    gradle/verification-metadata.xml; do
    if [ -f "$REPO_ROOT/$required_file" ]; then
        pass "Repository file present: $required_file"
    else
        fail "Repository file missing: $required_file"
    fi
done

if [ -f "$REPO_ROOT/gradle/wrapper/gradle-wrapper.properties" ]; then
    dist_url="$(grep '^distributionUrl=' "$REPO_ROOT/gradle/wrapper/gradle-wrapper.properties" || true)"
    case "$dist_url" in
        *gradle-8.14.5-bin.zip*) pass "Gradle wrapper distribution: 8.14.5" ;;
        *) warn "Unexpected Gradle distribution URL: ${dist_url:-missing}" ;;
    esac
fi

if [ -f "$REPO_ROOT/gradle/verification-metadata.xml" ]; then
    if grep -q '<verify-signatures>true</verify-signatures>' \
        "$REPO_ROOT/gradle/verification-metadata.xml" \
        && grep -q '<verify-metadata>true</verify-metadata>' \
        "$REPO_ROOT/gradle/verification-metadata.xml"; then
        pass "Dependency verification metadata requires signatures and metadata verification"
    else
        warn "Dependency verification metadata does not show both verify-signatures=true and verify-metadata=true"
    fi
fi

# Optional GitHub authentication check
if have gh; then
    if gh auth status >/dev/null 2>&1; then
        auth_account="$(gh auth status 2>&1 | sed -n 's/.*account \([^ ]*\).*/\1/p' | head -n 1)"
        pass "GitHub CLI authenticated${auth_account:+ as $auth_account}"
    else
        warn "GitHub CLI is not authenticated. Run: gh auth login"
    fi
fi

# Optional tooling status
info "FRED_RESEARCH_ROOT=${FRED_RESEARCH_ROOT:-unset}"
info "GRADLE_USER_HOME=${GRADLE_USER_HOME:-unset (default ~/.gradle)}"
for optional in tshark wireshark dot sqlite3 xmllint xsltproc; do
    if have "$optional"; then
        info "Optional tool installed: $optional"
    else
        info "Optional tool not installed (deferred): $optional"
    fi
done

# Optional Gradle wrapper check
if [ "$RUN_GRADLE" -eq 1 ]; then
    if [ -n "$JAVA17_DIR" ]; then
        gradle_out="$(cd "$REPO_ROOT" && JAVA_HOME="$JAVA17_DIR" ./gradlew \
            --no-daemon --console=plain --version 2>&1)"
        gradle_rc=$?
        if [ "$gradle_rc" -eq 0 ]; then
            gradle_version="$(printf '%s\n' "$gradle_out" | sed -n 's/^Gradle \([0-9][^ ]*\).*/\1/p' | head -n 1)"
            pass "Gradle wrapper responded${gradle_version:+: Gradle $gradle_version}"
        else
            fail "Gradle wrapper --version failed with exit $gradle_rc"
        fi
    else
        fail "Cannot run Gradle wrapper check because JDK 17 was not found"
    fi
fi

printf '\nSummary: %d failure(s), %d warning(s)\n' "$FAILURES" "$WARNINGS"
if [ "$FAILURES" -eq 0 ]; then
    printf 'Environment check: PASS\n'
    exit 0
fi
printf 'Environment check: FAIL\n'
exit 1
