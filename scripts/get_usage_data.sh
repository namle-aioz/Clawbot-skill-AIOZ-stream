#!/bin/bash
# Get usage data from AIOZ API
# Usage: ./get_usage_data.sh PUBLIC_KEY SECRET_KEY FROM TO

PUBLIC_KEY="$1"
SECRET_KEY="$2"
FROM="$3"
TO="$4"

if [ -z "$PUBLIC_KEY" ] || [ -z "$SECRET_KEY" ] || [ -z "$FROM" ] || [ -z "$TO" ]; then
    echo "Usage: $0 PUBLIC_KEY SECRET_KEY FROM TO"
    echo "  FROM, TO: Timestamps or date formats valid for the API"
  
    exit 1
fi

# Build URL with required query parameters
URL="https://api.aiozstream.network/api/analytics/data?from=$FROM&to=$TO&interval=hour"

# Send request to get usage data
RESPONSE=$(curl -s -X GET "$URL" \
  -H "stream-public-key: $PUBLIC_KEY" \
  -H "stream-secret-key: $SECRET_KEY")

echo "$RESPONSE" | jq . || echo "$RESPONSE"
