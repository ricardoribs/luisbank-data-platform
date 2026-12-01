{{ config(materialized='table') }}

with rfm_base as (
    -- 1. Calculate raw metrics by customer.
    select 
        customer_id,
        max(transaction_at) as last_transaction_date,
        date_diff('day', max(transaction_at), current_date) as recency_days,
        count(distinct transaction_id) as frequency,
        sum(amount) as monetary
    from {{ ref('fct_transactions') }}
    group by 1
),

rfm_scores as (
    -- 2. Assign scores from 1 to 5 using quintiles.
    select 
        customer_id,
        recency_days,
        frequency,
        monetary,
        -- For recency, fewer days receive a higher score.
        ntile(5) over (order by recency_days desc) as r_score,
        -- For frequency and monetary value, higher values receive higher scores.
        ntile(5) over (order by frequency asc) as f_score,
        ntile(5) over (order by monetary asc) as m_score
    from rfm_base
)

select 
    customer_id,
    recency_days,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    -- Combine the scores into a three-digit RFM code (555 is strongest; 111 is weakest).
    cast(r_score as varchar) || cast(f_score as varchar) || cast(m_score as varchar) as rfm_code,
    
    -- 3. Map scores to business-facing customer segments.
    case 
        when r_score >= 4 and f_score >= 4 and m_score >= 4 then 'Champions'
        when r_score >= 3 and f_score >= 3 and m_score >= 3 then 'Loyal Customers'
        when r_score >= 3 and f_score >= 1 and m_score >= 2 then 'Promising'
        when r_score <= 2 and f_score >= 3 and m_score >= 3 then 'At Risk' -- Previously active customers with declining recency.
        when r_score = 1 and f_score = 1 then 'Lost/Hibernating'
        else 'Standard'
    end as customer_segment
from rfm_scores
