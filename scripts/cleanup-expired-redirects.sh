#!/bin/bash

# Script to identify and optionally remove expired redirects
# Usage: ./scripts/cleanup-expired-redirects.sh [--remove]

set -euo pipefail

REDIRECTS_DIR="data/redirects"
TODAY=$(date +%Y-%m-%d)
REMOVE=false

# Check if yq is available
if ! command -v yq &> /dev/null; then
    echo "Error: yq is required but not found. Please install yq:"
    echo "  https://github.com/mikefarah/yq#install"
    exit 1
fi

if [[ "${1:-}" == "--remove" ]]; then
    REMOVE=true
fi

if [[ ! -d "$REDIRECTS_DIR" ]]; then
    echo "Error: Redirects directory not found: $REDIRECTS_DIR"
    exit 1
fi

echo "Checking for expired redirects (today: $TODAY)..."
echo ""

EXPIRED_FILES=()

# Check each YAML file in the redirects directory
for file in "$REDIRECTS_DIR"/*.yml; do
    # Skip if no files match the pattern
    [[ -f "$file" ]] || continue
    
    filename=$(basename "$file")
    
    # Skip non-YAML files
    if [[ ! "$filename" =~ \.yml$ ]]; then
        continue
    fi
    
    # Validate YAML
    if ! yq eval '.' "$file" > /dev/null 2>&1; then
        echo "⚠️  Warning: $filename is not valid YAML, skipping"
        continue
    fi
    
    # Extract expiry date from YAML file
    expires=$(yq eval -r '.expires // ""' "$file" || echo "")
    
    if [[ -z "$expires" ]]; then
        echo "⚠️  Warning: $filename has no expiry date"
        continue
    fi
    
    # Compare dates (YYYY-MM-DD format)
    # Compare dates (YYYY-MM-DD format) - validate first
    if ! date -d "$expires" >/dev/null 2>&1; then
        echo "⚠️  Warning: $filename has invalid date format: $expires"
        continue
    fi
    if [[ "$expires" < "$TODAY" ]]; then
        EXPIRED_FILES+=("$file")
        
        # Extract description if available
        description=$(yq eval -r '.description // ""' "$file" || echo "No description")
        redirect_count=$(yq eval '.redirects | length' "$file" 2>/dev/null || echo "0")
        
        echo "❌ Expired: $filename"
        echo "   Expires: $expires"
        echo "   Description: $description"
        echo "   Redirects: $redirect_count"
        echo ""
    fi
done

if [[ ${#EXPIRED_FILES[@]} -eq 0 ]]; then
    echo "✅ No expired redirects found"
    exit 0
fi

echo "Found ${#EXPIRED_FILES[@]} expired redirect file(s)"
echo ""

if [[ "$REMOVE" == "true" ]]; then
    echo "Removing expired redirect files..."
    for file in "${EXPIRED_FILES[@]}"; do
        echo "  Removing: $(basename "$file")"
        rm "$file"
    done
    echo ""
    echo "✅ Removed ${#EXPIRED_FILES[@]} expired redirect file(s)"
else
    echo "To remove these files automatically, run:"
    echo "  $0 --remove"
    echo ""
    echo "Or manually remove the files listed above."
fi
