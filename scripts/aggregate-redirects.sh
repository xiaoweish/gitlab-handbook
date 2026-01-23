#!/bin/bash

# Script to aggregate individual redirect files into a single data file for Hugo
# This script should be run before Hugo build
# Usage: ./scripts/aggregate-redirects.sh
# Requires: yq (https://github.com/mikefarah/yq)

set -euo pipefail

REDIRECTS_DIR="data/redirects"
OUTPUT_FILE="data/redirects.yml"
TODAY=$(date +%Y-%m-%d)

# Check if yq is available
if ! command -v yq &> /dev/null; then
    echo "Error: yq is required but not found. Please install yq:"
    echo "  https://github.com/mikefarah/yq#install"
    exit 1
fi

if [[ ! -d "$REDIRECTS_DIR" ]]; then
    echo "Warning: Redirects directory not found: $REDIRECTS_DIR"
    echo "Creating empty redirects file..."
    echo "redirects: []" > "$OUTPUT_FILE"
    exit 0
fi

echo "Aggregating redirects from $REDIRECTS_DIR..."
echo "Today's date: $TODAY"
echo ""

# Start the YAML array
echo "redirects:" > "$OUTPUT_FILE"

VALID_COUNT=0
EXPIRED_COUNT=0
ERROR_COUNT=0

# Process each YAML file in the redirects directory
for file in "$REDIRECTS_DIR"/*.yml; do
    # Skip if no files match the pattern
    [[ -f "$file" ]] || continue
    
    filename=$(basename "$file")
    
    # Skip non-YAML files
    if [[ ! "$filename" =~ \.yml$ ]]; then
        continue
    fi
    
    # Validate YAML structure using yq
    if ! yq '.' "$file" > /dev/null 2>&1; then
        echo "⚠️  Error: $filename is not valid YAML"
        ERROR_COUNT=$((ERROR_COUNT + 1))
        continue
    fi
    
    # Extract top-level fields
    expires=$(yq -r '.expires // ""' "$file" 2>/dev/null || echo "")
    description=$(yq '.description // ""' "$file" 2>/dev/null | tr -d '"' | tr -d "'" || echo "")
    default_status_code=$(yq '.status_code // 301' "$file" 2>/dev/null | tr -d '"' | tr -d "'" || echo "301")
    
    # Validate required fields
    if [[ -z "$expires" ]]; then
        echo "⚠️  Error: $filename is missing required 'expires' field"
        ERROR_COUNT=$((ERROR_COUNT + 1))
        continue
    fi
    
    # Check if expired
    # Check if expired (validate date format first)
    if ! date -d "$expires" >/dev/null 2>&1; then
        echo "⚠️  Error: $filename has invalid date format: $expires"
        ERROR_COUNT=$((ERROR_COUNT + 1))
        continue
    fi
    if [[ "$expires" < "$TODAY" ]]; then
        EXPIRED_COUNT=$((EXPIRED_COUNT + 1))
        continue
    fi
    
    # Get redirects array
    redirect_count=$(yq '.redirects | length' "$file" 2>/dev/null || echo "0")
    if ! [[ "$redirect_count" =~ ^[0-9]+$ ]]; then
        echo "⚠️  Error: $filename has invalid redirects array"
        ERROR_COUNT=$((ERROR_COUNT + 1))
        continue
    fi
    
    if [[ "$redirect_count" == "0" ]]; then
        echo "⚠️  Warning: $filename has no redirects in the 'redirects' array"
        ERROR_COUNT=$((ERROR_COUNT + 1))
        continue
    fi
    
    # Process each redirect in the array
    for i in $(seq 0 $((redirect_count - 1))); do
        source=$(yq -r ".redirects[$i].source // \"\"" "$file" 2>/dev/null || echo "")
        destination=$(yq -r ".redirects[$i].destination // \"\"" "$file" 2>/dev/null || echo "")
        status_code=$(yq -r ".redirects[$i].status_code // $default_status_code" "$file" 2>/dev/null || echo "$default_status_code")
        
        if [[ -z "$source" ]] || [[ -z "$destination" ]]; then
            echo "⚠️  Warning: $filename redirect[$i] is missing source or destination"
            ERROR_COUNT=$((ERROR_COUNT + 1))
            continue
        fi
        
        # Add to output file
        echo "  - source: \"$source\"" >> "$OUTPUT_FILE"
        echo "    destination: \"$destination\"" >> "$OUTPUT_FILE"
        echo "    status_code: $status_code" >> "$OUTPUT_FILE"
        echo "    expires: \"$expires\"" >> "$OUTPUT_FILE"
        if [[ -n "$description" ]]; then
            echo "    description: \"$description\"" >> "$OUTPUT_FILE"
        fi
        echo "    filename: \"$filename\"" >> "$OUTPUT_FILE"
        
        VALID_COUNT=$((VALID_COUNT + 1))
    done
done

echo ""
echo "✅ Aggregation complete:"
echo "   Valid redirects: $VALID_COUNT"
echo "   Expired (skipped): $EXPIRED_COUNT"
echo "   Errors: $ERROR_COUNT"
echo "   Output: $OUTPUT_FILE"
