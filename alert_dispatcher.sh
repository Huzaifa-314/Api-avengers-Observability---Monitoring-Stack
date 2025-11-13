#!/bin/bash

# Alert Dispatcher Script
# Fetches active alerts from Prometheus API and logs them locally

PROMETHEUS_URL="${PROMETHEUS_URL:-http://localhost:9090}"
LOG_FILE="${LOG_FILE:-./alerts.log}"
CHECK_INTERVAL="${CHECK_INTERVAL:-30}"

# Colors for output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

log_alert() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local alert_name="$1"
    local severity="$2"
    local instance="$3"
    local value="$4"
    local description="$5"
    
    # Log to file
    echo "[$timestamp] ALERT: $alert_name | Severity: $severity | Instance: $instance | Value: $value | Description: $description" >> "$LOG_FILE"
    
    # Print to console with colors
    if [ "$severity" = "critical" ]; then
        echo -e "${RED}[$timestamp] CRITICAL ALERT: $alert_name${NC}"
        echo -e "${RED}  Instance: $instance | Value: $value${NC}"
        echo -e "${RED}  Description: $description${NC}"
    elif [ "$severity" = "warning" ]; then
        echo -e "${YELLOW}[$timestamp] WARNING ALERT: $alert_name${NC}"
        echo -e "${YELLOW}  Instance: $instance | Value: $value${NC}"
        echo -e "${YELLOW}  Description: $description${NC}"
    else
        echo -e "${GREEN}[$timestamp] INFO ALERT: $alert_name${NC}"
        echo -e "${GREEN}  Instance: $instance | Value: $value${NC}"
    fi
    echo ""
}

check_prometheus_connection() {
    if ! curl -s -f "$PROMETHEUS_URL/-/healthy" > /dev/null 2>&1; then
        echo "Error: Cannot connect to Prometheus at $PROMETHEUS_URL"
        echo "Make sure Prometheus is running and accessible."
        exit 1
    fi
}

fetch_alerts() {
    local response=$(curl -s "$PROMETHEUS_URL/api/v1/alerts" 2>/dev/null)
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to fetch alerts from Prometheus API"
        return 1
    fi
    
    # Parse JSON response using jq if available, otherwise use basic parsing
    if command -v jq &> /dev/null; then
        echo "$response" | jq -r '.data.alerts[] | select(.state == "firing") | "\(.labels.alertname)|\(.labels.severity)|\(.labels.instance // "N/A")|\(.annotations.summary // "N/A")|\(.annotations.description // "N/A")|\(.activeAt)"'
    else
        # Fallback: basic grep/awk parsing (less reliable)
        echo "$response" | grep -o '"state":"firing"' > /dev/null
        if [ $? -eq 0 ]; then
            echo "$response" | grep -A 20 '"state":"firing"' | head -20
        fi
    fi
}

process_alerts() {
    local alerts=$(fetch_alerts)
    local alert_count=0
    
    if [ -z "$alerts" ] || [ "$alerts" = "" ]; then
        return 0
    fi
    
    # Process each alert
    while IFS='|' read -r alert_name severity instance summary description active_at; do
        if [ -n "$alert_name" ] && [ "$alert_name" != "null" ]; then
            # Extract value from description if available
            local value=$(echo "$description" | grep -oE '[0-9]+\.?[0-9]*%?' | head -1 || echo "N/A")
            
            log_alert "$alert_name" "$severity" "$instance" "$value" "$description"
            alert_count=$((alert_count + 1))
        fi
    done <<< "$alerts"
    
    if [ $alert_count -eq 0 ]; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') - No active alerts"
    fi
}

main() {
    echo "=========================================="
    echo "Prometheus Alert Dispatcher"
    echo "=========================================="
    echo "Prometheus URL: $PROMETHEUS_URL"
    echo "Log File: $LOG_FILE"
    echo "Check Interval: ${CHECK_INTERVAL}s"
    echo "=========================================="
    echo ""
    
    # Check if Prometheus is accessible
    check_prometheus_connection
    
    # Create log file if it doesn't exist
    touch "$LOG_FILE"
    
    # Check if running in continuous mode or one-time
    if [ "$1" = "--once" ]; then
        echo "Running one-time alert check..."
        process_alerts
    else
        echo "Running in continuous mode (press Ctrl+C to stop)..."
        echo ""
        while true; do
            process_alerts
            sleep "$CHECK_INTERVAL"
        done
    fi
}

# Run main function
main "$@"


