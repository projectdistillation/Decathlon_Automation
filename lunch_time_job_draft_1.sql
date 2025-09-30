-- Hardcoded assignments CTE
WITH hardcoded_assignments (staff_id,job_id)AS (
    VALUES
        (1141, 1001),   -- staff_id 1141 assigned to Arts & Crafts
        (1177, 1105),    -- staff_id 1205 assigned to Card Trading
        (1027, 1021)     -- staff_id 1027 assigned to MULTI
),
days(day_name) AS (
    SELECT * 
    FROM unnest(ARRAY['monday','tuesday','wednesday','thursday','friday']::text[])
),

jobs AS (
    SELECT id AS lunch_job_id,
           name AS job_name,
           code as job_code
    FROM camp.lunch_job
),

eligible_staff AS (
    select concat(s.first_name, ' ',s.last_name) as staff_name,
           sts.session_id,
           s.id as staff_id
    from camp.staff_to_session as sts
    inner join camp.staff as s
        on sts.staff_id = s.id
    inner join camp.role as r
        on sts.role_id = r.id
    where 1 = 1
      and sts.session_id = 1015
      and r.id in (1005,1006) -- filter down to JC's and Counselors
),
-- Rank jobs per day
jobs_per_day AS (
    SELECT
        d.day_name,
        j.lunch_job_id,
        j.job_name,
        j.job_code,
        ROW_NUMBER() OVER (
            PARTITION BY d.day_name
            ORDER BY j.job_name
        ) AS job_rn
    FROM days d
    CROSS JOIN jobs j
),
-- Rank staff per day
staff_per_day AS (
    SELECT
        d.day_name,
        es.staff_id,
        es.staff_name,
        ROW_NUMBER() OVER (
            PARTITION BY d.day_name
            ORDER BY random()
        ) AS staff_rn
    FROM days d
    CROSS JOIN eligible_staff es
), not_random_assignments AS (
select jpd.day_name as day,
       jpd.lunch_job_id,
       jpd.job_name,
       jpd.job_code,
       hc.staff_id
from jobs_per_day as jpd
inner join hardcoded_assignments as hc
    on jpd.lunch_job_id = hc.job_id
), random_assignments AS (
select jpd.day_name as day,
       jpd.lunch_job_id,
       jpd.job_name,
       jpd.job_code,
       spd.staff_id
from staff_per_day as spd
inner join jobs_per_day as jpd
    on spd.staff_rn = jpd.job_rn
    and spd.day_name = jpd.day_name
where 1 = 1
    and staff_id not in (select staff_id from hardcoded_assignments)
    and jpd.lunch_job_id not in (select job_id from hardcoded_assignments)
), combined_assignments AS (
select * from random_assignments
UNION
select * from not_random_assignments
), 
final AS (
select ca.*, es.staff_name
from combined_assignments as ca
left join eligible_staff as es
    on ca.staff_id = es.staff_id
where 1 = 1
order by ARRAY_POSITION(ARRAY['monday', 'tuesday', 'wednesday', 'thursday', 'friday'], day), job_code

)
select *
from final
;