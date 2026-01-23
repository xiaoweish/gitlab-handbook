#!/bin/bash

# Redirect management tool
# Usage:
#   ./scripts/redirects.sh validate        Validate redirect files (for CI)
#   ./scripts/redirects.sh cleanup         List expired redirect files
#   ./scripts/redirects.sh cleanup --remove Remove expired redirect files
#
# Hugo reads redirect files directly from data/redirects/ at build time.
# This script provides validation and maintenance utilities.

set -euo pipefail

REDIRECTS_DIR="data/redirects"
TODAY=$(date +%Y-%m-%d)

# Colors for output (disabled if not a terminal)
if [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    NC='\033[0m' # No Color
else
    RED=''
    GREEN=''
    YELLOW=''
    NC=''
fi

error() {
    echo -e "${RED}❌ Error:${NC} $*"
}

warn() {
    echo -e "${YELLOW}⚠️  Warning:${NC} $*"
}

success() {
    echo -e "${GREEN}✅${NC} $*"
}

validate_date() {
    local value="$1"
    if [[ "$(uname)" == "Darwin" ]]; then
        date -j -f "%Y-%m-%d" "$value" >/dev/null 2>&1
    else
        date -d "$value" >/dev/null 2>&1
    fi
}

# Validate a single redirect file
# Returns 0 if valid, 1 if invalid
validate_file() {
    local file="$1"
    local filename
    filename=$(basename "$file")
    local errors=0

    # Check file exists and is readable
    if [[ ! -r "$file" ]]; then
        error "$filename: File not readable"
        return 1
    fi

    # Extract expires field
    local expires
    expires=$(grep '^expires:' "$file" 2>/dev/null | sed 's/^expires:[[:space:]]*//' | tr -d '"' | xargs || echo "")

    if [[ -z "$expires" ]]; then
        error "$filename: Missing required 'expires' field"
        errors=$((errors + 1))
    elif ! validate_date "$expires"; then
        error "$filename: Invalid date format for 'expires': $expires (expected YYYY-MM-DD)"
        errors=$((errors + 1))
    fi

    # Check for redirects array
    if ! grep -q '^redirects:' "$file" 2>/dev/null; then
        error "$filename: Missing required 'redirects' field"
        errors=$((errors + 1))
    else
        # Count redirect entries
        local redirect_count
        redirect_count=$(grep -c '^\s*- source:' "$file" 2>/dev/null || echo "0")

        if [[ "$redirect_count" -eq 0 ]]; then
            error "$filename: 'redirects' array is empty (no '- source:' entries found)"
            errors=$((errors + 1))
        else
            # Validate each redirect entry has source and destination
            local src_count dst_count
            src_count=$(grep -c '^\s*- source:' "$file" 2>/dev/null) || src_count=0
            dst_count=$(grep -c '^\s*destination:' "$file" 2>/dev/null) || dst_count=0

            if [[ $src_count -ne $dst_count ]]; then
                error "$filename: Mismatched source/destination count (sources: $src_count, destinations: $dst_count)"
                errors=$((errors + 1))
            fi

            # Check for empty source or destination values
            if grep -qE '^\s*- source:\s*$' "$file" 2>/dev/null; then
                error "$filename: Found redirect with empty 'source' value"
                errors=$((errors + 1))
            fi

            if grep -qE '^\s*destination:\s*$' "$file" 2>/dev/null; then
                error "$filename: Found redirect with empty 'destination' value"
                errors=$((errors + 1))
            fi
        fi
    fi

    # Validate status_code if present (should be a number)
    local status_codes
    status_codes=$(grep '^[[:space:]]*status_code:' "$file" 2>/dev/null | sed 's/^[[:space:]]*status_code:[[:space:]]*//' | tr -d '"' || true)
    if [[ -n "$status_codes" ]]; then
        while IFS= read -r code; do
            code=$(echo "$code" | xargs)  # trim whitespace
            if [[ -n "$code" ]] && ! [[ "$code" =~ ^[0-9]+$ ]]; then
                error "$filename: Invalid status_code '$code' (must be a number)"
                errors=$((errors + 1))
            fi
        done <<< "$status_codes"
    fi

    return $errors
}

validate() {
    if [[ ! -d "$REDIRECTS_DIR" ]]; then
        # Not an error if directory doesn't exist - just no redirects
        echo "No redirects directory found: $REDIRECTS_DIR"
        echo "Nothing to validate."
        exit 0
    fi

    echo "Validating redirect files in $REDIRECTS_DIR..."
    echo ""

    local total=0
    local valid=0
    local invalid=0
    local invalid_files=()

    for file in "$REDIRECTS_DIR"/*.yml; do
        [[ -f "$file" ]] || continue

        total=$((total + 1))
        local filename
        filename=$(basename "$file")

        if validate_file "$file"; then
            valid=$((valid + 1))
        else
            invalid=$((invalid + 1))
            invalid_files+=("$filename")
        fi
    done

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Validation Summary"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Total files:   $total"
    echo "  Valid:         $valid"
    echo "  Invalid:       $invalid"
    echo ""

    if [[ $invalid -gt 0 ]]; then
        echo "Invalid files:"
        for f in "${invalid_files[@]}"; do
            echo "  - $f"
        done
        echo ""
        error "Validation failed with $invalid error(s)"
        exit 1
    else
        success "All redirect files are valid"
        exit 0
    fi
}

cleanup() {
    local remove=false
    if [[ "${1:-}" == "--remove" ]]; then
        remove=true
    fi

    if [[ ! -d "$REDIRECTS_DIR" ]]; then
        echo "Error: Redirects directory not found: $REDIRECTS_DIR"
        exit 1
    fi

    echo "Checking for expired redirects (today: $TODAY)..."
    echo ""

    local expired_files=()

    for file in "$REDIRECTS_DIR"/*.yml; do
        [[ -f "$file" ]] || continue

        local filename
        filename=$(basename "$file")

        # Extract expires field using grep (no yq dependency)
        local expires
        expires=$(grep '^expires:' "$file" 2>/dev/null | sed 's/^expires:[[:space:]]*//' | tr -d '"' | xargs || echo "")

        if [[ -z "$expires" ]]; then
            warn "$filename has no expiry date"
            continue
        fi

        if ! validate_date "$expires"; then
            warn "$filename has invalid date format: $expires"
            continue
        fi

        if [[ "$expires" < "$TODAY" ]]; then
            expired_files+=("$file")

            # Extract description using grep
            local description
            description=$(grep '^description:' "$file" 2>/dev/null | sed 's/^description:[[:space:]]*//' | tr -d '"' | xargs || echo "")

            # Count redirects (simple grep count)
            local redirect_count
            redirect_count=$(grep -c '^\s*- source:' "$file" 2>/dev/null || echo "0")

            echo "❌ Expired: $filename"
            echo "   Expires: $expires"
            echo "   Description: $description"
            echo "   Redirects: $redirect_count"
            echo ""
        fi
    done

    if [[ ${#expired_files[@]} -eq 0 ]]; then
        success "No expired redirects found"
        exit 0
    fi

    echo "Found ${#expired_files[@]} expired redirect file(s)"
    echo ""

    if [[ "$remove" == "true" ]]; then
        echo "Removing expired redirect files..."
        for file in "${expired_files[@]}"; do
            echo "  Removing: $(basename "$file")"
            rm "$file"
        done
        echo ""
        success "Removed ${#expired_files[@]} expired redirect file(s)"
    else
        echo "To remove these files automatically, run:"
        echo "  $0 cleanup --remove"
        echo ""
        echo "Or manually remove the files listed above."
    fi
}

case "${1:-}" in
    validate)
        shift
        validate "$@"
        ;;
    cleanup)
        shift
        cleanup "$@"
        ;;
    *)
        echo "Usage: $0 <command> [options]"
        echo ""
        echo "Commands:"
        echo "  validate           Validate all redirect files (use in CI)"
        echo "  cleanup            List expired redirect files"
        echo "  cleanup --remove   Remove expired redirect files"
        echo ""
        echo "Examples:"
        echo "  $0 validate                 # Run in CI to catch errors"
        echo "  $0 cleanup                  # See which files have expired"
        echo "  $0 cleanup --remove         # Delete expired files"
        echo ""
        echo "Note: Hugo reads redirect files directly from data/redirects/"
        exit 1
        ;;
esac
