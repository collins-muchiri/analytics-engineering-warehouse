# Metric dictionary

| Metric | Definition | Grain | Owner |
|---|---|---|---|
| Delivery events | Count of source delivery IDs | Programme, region, month | fct_service_delivery |
| Completed events | Count where status is completed | Programme, region, month | fct_service_delivery |
| Delivered quantity | Sum of quantity | Programme, region, month | fct_service_delivery |
| Delivery value | Sum(quantity * unit_cost) | Programme, region, month | fct_service_delivery |
| Completion rate | Completed events / all delivery events | Programme, region, month | mart_programme_performance |

The SQL mart is the definition of record; the BI layer should not redefine these business rules.
