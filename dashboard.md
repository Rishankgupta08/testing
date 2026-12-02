# Internal Analytics Dashboard

## Overview

This document describes the internal analytics dashboard used by the data and product teams to monitor key business metrics, track user engagement, and identify trends in real time. The dashboard is built on top of our internal data warehouse and is accessible via the company intranet.

## Access

- **URL:** `https://analytics.internal.example.com/dashboard`
- **Authentication:** SSO required (Okta). Access is granted to employees with the `analytics-viewer` or `analytics-admin` role.
- **Permissions:**
  - `analytics-viewer`: Read-only access to all published widgets.
  - `analytics-admin`: Ability to create, edit, and delete widgets and data sources.

## Data Sources

| Source | Type | Refresh Interval | Description |
|--------|------|------------------|-------------|
| `events_prod` | Clickstream | 5 minutes | Raw user interaction events from web and mobile apps |
| `orders_prod` | Transactional | 15 minutes | Order and payment records from the commerce platform |
| `users_prod` | CRM | 1 hour | User profile and account data |
| `support_tickets` | Support | 30 minutes | Ticket volume and resolution metrics |
| `revenue_daily` | Financial | 1 day | Aggregated revenue figures from the finance system |

## Key Metrics

### 1. Active Users
- **Definition:** Unique users who performed at least one tracked action within the selected time window.
- **Time Windows:** 24h, 7d, 30d, 90d, custom range.
- **Breakdown:** By platform (web, iOS, Android), by region, by user segment.

### 2. Conversion Rate
- **Definition:** Percentage of sessions that resulted in a completed purchase.
- **Formula:** `completed_orders / total_sessions * 100`
- **Alert Threshold:** Triggers a Slack alert in `#data-alerts` if the 7-day rolling average drops below 2.5%.

### 3. Average Order Value (AOV)
- **Definition:** Total revenue divided by the number of completed orders in the selected period.
- **Breakdown:** By product category, by region, by customer tier.

### 4. Customer Lifetime Value (CLV)
- **Definition:** Predicted net profit attributed to the entire future relationship with a customer.
- **Model:** Cohort-based, updated weekly.
- **Cohort Granularity:** Monthly cohorts, 24-month lookback.

### 5. Support Ticket Volume
- **Definition:** Number of new tickets opened per day.
- **Breakdown:** By priority (P1-P4), by category, by resolution time.
- **SLA Tracking:** Percentage of P1 tickets resolved within 4 hours.

### 6. Revenue
- **Definition:** Gross revenue recognized in the selected period, net of refunds.
- **Breakdown:** By product line, by region, by sales channel.
- **Forecast:** 30-day and 90-day revenue forecast based on a linear regression model.

## Dashboard Layout

The dashboard is organized into the following sections, rendered top to bottom:

1. **KPI Summary Row** — Six cards showing the current value and delta vs. the previous period for: Active Users, Conversion Rate, AOV, CLV, Ticket Volume, and Revenue.
2. **Trend Charts** — Two side-by-side line charts:
   - Daily Active Users (last 90 days) with a 7-day moving average overlay.
   - Revenue by day (last 90 days) with a 30-day forecast band.
3. **Funnel Analysis** — A horizontal funnel showing the conversion path: Landing Page → Product View → Add to Cart → Checkout → Purchase. Each stage displays the count and drop-off percentage.
4. **Cohort Retention Heatmap** — A 12x12 grid showing monthly cohort retention rates. Cell color intensity maps to retention percentage.
5. **Regional Breakdown** — A bar chart comparing revenue and active users across the top 10 regions.
6. **Support Metrics Panel** — A stacked area chart of ticket volume by priority, alongside a table of SLA compliance rates.
7. **Anomaly Alerts** — A list of the most recent 10 anomalies detected by the statistical monitoring pipeline, with links to the affected widgets.

## Filtering and Interactivity

- **Global Time Range Selector:** Located in the top-right corner. Options: 24h, 7d, 30d, 90d, YTD, custom date range.
- **Segment Filters:** Dropdowns for platform, region, user segment, and product category. Filters apply to all widgets simultaneously.
- **Drill-Down:** Clicking any data point in a chart opens a detail panel with the underlying raw data and a link to the full query in the data explorer.
- **Export:** Each widget supports export to CSV and PNG. The full dashboard can be exported as a PDF report.

## Alerting and Notifications

| Alert Name | Condition | Channel | Severity |
|------------|-----------|---------|----------|
| Conversion Drop | 7-day avg conversion < 2.5% | Slack `#data-alerts` | High |
| Revenue Anomaly | Daily revenue deviates > 2 sigma from 30-day mean | Slack `#data-alerts`, PagerDuty | Critical |
| Ticket Spike | P1 tickets > 20 in a 4-hour window | Slack `#support-ops`, PagerDuty | Critical |
| Data Pipeline Delay | Any source table not refreshed within 2x its SLA | Slack `#data-eng` | Medium |
| CLV Decline | 30-day CLV drops > 10% vs. prior 30 days | Slack `#data-alerts` | Medium |

## Data Quality and Monitoring

- **Freshness Checks:** Automated Airflow sensors verify that each source table has been updated within its expected interval. Failures trigger the Data Pipeline Delay alert.
- **Schema Validation:** All incoming data is validated against registered schemas. Schema mismatches are quarantined and reported to `#data-eng`.
- **Row Count Anomalies:** Sudden increases or decreases (> 50%) in daily row counts trigger an anomaly alert.
- **Duplicate Detection:** A nightly job scans for duplicate event IDs and flags affected records.

## Performance and Caching

- **Query Cache:** Widget queries are cached for 5 minutes (matching the fastest refresh interval). Cache keys include the widget ID, time range, and active filters.
- **Pre-aggregated Tables:** Daily and hourly aggregates are pre-computed by scheduled Airflow DAGs to reduce query latency.
- **Target Load Time:** Full dashboard render < 3 seconds on a standard corporate laptop. Individual widget load < 1 second.

## Maintenance and Change Management

- **Widget Changes:** All changes to dashboard widgets require a pull request in the `analytics-dashboard` repository. Changes are reviewed by at least one `analytics-admin` and deployed via the CI/CD pipeline.
- **Data Source Changes:** Adding or modifying a data source requires approval from the Data Engineering team and an update to this document.
- **Access Reviews:** Access to the dashboard is reviewed quarterly by the Security team. Stale accounts are revoked.

## Contact and Support

- **Dashboard Issues:** File a ticket in Jira under the `ANALYTICS` project, component `Dashboard`.
- **Data Questions:** Post in the `#data-questions` Slack channel.
- **Urgent Outages:** Page the on-call data engineer via PagerDuty (schedule: `data-oncall`).

## Revision History

| Date | Author | Change |
|------|--------|--------|
| 2024-01-15 | Data Platform Team | Initial documentation |
| 2024-03-02 | Data Platform Team | Added CLV metric and cohort heatmap section |
| 2024-06-10 | Data Platform Team | Updated alerting thresholds and added anomaly detection section |
| 2024-09-20 | Data Platform Team | Added data quality and monitoring section |