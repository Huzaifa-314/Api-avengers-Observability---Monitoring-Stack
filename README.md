# Observability Demo Setup

A lightweight observability stack using Prometheus, Node Exporter, and Grafana to monitor a local web service running in Docker.

## Architecture

- **Demo App**: Flask application exposing `/metrics` endpoint with Prometheus metrics
- **Prometheus**: Metrics collection and alerting engine
- **Node Exporter**: System metrics (CPU, memory, disk, etc.)
- **Grafana**: Visualization and dashboards
- **Alert Dispatcher**: Bash script to fetch and log alerts from Prometheus API

## Prerequisites

- Docker and Docker Compose installed
- Bash (for alert dispatcher script)
- `curl` (for health checks and alert dispatcher)
- `jq` (optional, for better JSON parsing in alert dispatcher)

## Quick Start

1. **Clone or navigate to this repository**

2. **Start all services:**
   ```bash
   docker compose up -d
   ```
   (Note: Use `docker compose` for v2, or `docker-compose` for v1)

3. **Verify services are running:**
   ```bash
   docker-compose ps
   ```

4. **Access the services:**
   - **Demo App**: http://localhost:8000
   - **Prometheus**: http://localhost:9090
   - **Grafana**: http://localhost:3000 (admin/admin)
   - **Node Exporter**: http://localhost:9100/metrics

5. **View Grafana Dashboard:**
   - Login to Grafana (admin/admin)
   - Navigate to Dashboards → Observability Demo Dashboard
   - Or go directly to: http://localhost:3000/dashboard/new

## Services Overview

### Demo Application
- **Port**: 8000
- **Endpoints**:
  - `/` - Root endpoint with API information
  - `/health` - Health check endpoint
  - `/metrics` - Prometheus metrics endpoint
  - `/simulate-load` - Simulate high CPU load for testing alerts

### Prometheus
- **Port**: 9090
- **Configuration**: `prometheus.yml`
- **Alert Rules**: `alert.rules.yml`
- **Scrape Targets**:
  - Prometheus itself
  - Demo application (app:8000)
  - Node Exporter (node-exporter:9100)

### Grafana
- **Port**: 3000
- **Default Credentials**: admin/admin
- **Dashboard**: Pre-configured dashboard showing:
  - Application health status
  - HTTP request metrics
  - Response time
  - CPU usage (app and system)
  - Memory usage
  - Active alerts

### Node Exporter
- **Port**: 9100
- **Purpose**: Exports system metrics (CPU, memory, disk, network)

## Alert Rules

The following alerts are configured in `alert.rules.yml`:

1. **AppDown**: Triggers when the demo app is down for more than 30 seconds
2. **AppUnhealthy**: Triggers when the app health check fails for more than 30 seconds
3. **HighCPUUsage**: Triggers when CPU usage exceeds 70% for more than 2 minutes
4. **HighMemoryUsage**: Triggers when memory usage exceeds 80% for more than 2 minutes
5. **HighResponseTime**: Triggers when response time exceeds 1 second for more than 1 minute

View alerts in Prometheus: http://localhost:9090/alerts

## Alert Dispatcher Script

The `alert_dispatcher.sh` script fetches active alerts from Prometheus API and logs them locally.

### Usage

**One-time check:**
```bash
chmod +x alert_dispatcher.sh
./alert_dispatcher.sh --once
```

**Continuous monitoring:**
```bash
./alert_dispatcher.sh
```

**Custom configuration:**
```bash
PROMETHEUS_URL=http://localhost:9090 LOG_FILE=./custom-alerts.log CHECK_INTERVAL=60 ./alert_dispatcher.sh
```

### Environment Variables

- `PROMETHEUS_URL`: Prometheus API URL (default: http://localhost:9090)
- `LOG_FILE`: Path to alert log file (default: ./alerts.log)
- `CHECK_INTERVAL`: Check interval in seconds (default: 30)

## Testing Alerts

### Test High CPU Alert

1. Access the simulate-load endpoint:
   ```bash
   curl http://localhost:8000/simulate-load
   ```

2. Wait 2 minutes and check Prometheus alerts: http://localhost:9090/alerts

3. Or run the alert dispatcher:
   ```bash
   ./alert_dispatcher.sh --once
   ```

### Test App Down Alert

1. Stop the demo app:
   ```bash
   docker-compose stop app
   ```

2. Wait 30 seconds and check alerts

3. Restart the app:
   ```bash
   docker-compose start app
   ```

## Project Structure

```
.
├── docker-compose.yml          # Docker Compose configuration
├── prometheus.yml              # Prometheus configuration
├── alert.rules.yml             # Prometheus alert rules
├── grafana-dashboard.json      # Grafana dashboard export
├── grafana-datasource.yml      # Grafana datasource configuration
├── alert_dispatcher.sh         # Alert dispatcher script (bonus)
├── README.md                   # This file
└── app/
    ├── Dockerfile              # Demo app Dockerfile
    ├── requirements.txt        # Python dependencies
    └── app.py                  # Demo Flask application
```

## Stopping Services

```bash
docker-compose down
```

To remove volumes (clears Prometheus and Grafana data):
```bash
docker-compose down -v
```

## Troubleshooting

### Prometheus not scraping targets
- Check Prometheus targets: http://localhost:9090/targets
- Verify network connectivity between containers
- Check Prometheus logs: `docker-compose logs prometheus`

### Grafana dashboard not showing data
- Verify Prometheus datasource is configured correctly
- Check that Prometheus is accessible from Grafana container
- Verify scrape targets are up in Prometheus

### Alerts not firing
- Check alert rules syntax: `docker-compose exec prometheus promtool check rules /etc/prometheus/alert.rules.yml`
- Verify metrics exist: http://localhost:9090/graph
- Check alert evaluation: http://localhost:9090/alerts

## Screenshots

After running the setup, take a screenshot of the Grafana dashboard showing:
- Collected metrics (CPU, memory, response time)
- Sample alert trigger (e.g., High CPU Usage)

## License

MIT


