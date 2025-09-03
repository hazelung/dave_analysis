with bv_base as (
  select *, 
  --- get ca provider  
case when lower(description) like '%instacash%' then 'MoneyLion'
  when lower(description) like '%moneylion inc, deposit account%' then 'MoneyLion'
   when lower(description) like 'moneylion inc moneylio visa direct wi%' then 'MoneyLion'
  when lower(description) like '%ml-plus%' then 'MoneyLion'
 when lower(description) like '%varo advance%' then 'Varo Money' 
  when lower(description) like '%earnin%' then 'Earnin' 
when lower(description) like '%activehours%' then 'Earnin' 
  when lower(description) like '%brigit%' then 'Brigit'
  when lower(description) like '%davecom%' then 'Dave' 
  when lower(description) like '%dave.com%' then 'Dave'
  when lower(description) like '%dave inc%' then 'Dave' 
  when lower(description) like '%dave com%' then 'Dave' 
  when lower(description) like '%dave, inc%' then 'Dave'  
 when lower(description) like '%spotme%' then 'Spotme'  
when lower(description) like '%albert%' then 'Albert'  
when lower(description) like '%empower%' then 'Empower'
when lower(description) like '%klover%' then 'Klover'
when lower(description) like '%current%' then 'Current'
  else null end as ca_provider,
 --- get if its IC CA 
  case when lower(description) like '%instacash%' then true else false end as is_ic
from bvenrichment.enriched_transaction
where transaction_date > dateadd(month, -8, current_date)
and (amount > 1 or amount <-1)   --ignore small adjustment transactions
and amount > 1                   --positive transactions only --> cash advances
and ca_provider is not null
)
, IC_users as (
select distinct user_id
from bv_base 
where is_ic = true
)
, Dave_users as (
select distinct user_id
from bv_base
where ca_provider = 'Dave'
)
, IC_Dave_users as (
select a.user_id
from IC_users a inner join Dave_users b
on a.user_id = b.user_id
)
, users_transaction as (
select a.*
from bv_base a inner join IC_Dave_users b on a.user_id = b.user_id 
where (ca_provider = 'Dave' and amount < 1000) 
)
, users_eligibility as (
select date_trunc('month', (created_at)::timestamp)::date as created_date
, user_id
, max(base_eligible_amount) as base_amt
from IC_ELIGIBILITYSNAPSHOT.BASE_IC_ELIGIBILITY_SNAPSHOTS 
group by 1,2
)
, users_month_transaction as (
select date_trunc('month', (transaction_date)::timestamp)::date as month,
user_id,
ca_provider,
sum(amount) as total_funded,
from users_transaction
group by 1,2,3
)
, avg_transaction_cycle as (
select a.*
, b.PCD5_PAYFREQUENCY
, case when b.PCD5_PAYFREQUENCY in ('weekly', 'PD|weekly') then total_funded::float/4 
  when b.PCD5_PAYFREQUENCY in ('bi-weekly', 'semi-monthly') then total_funded::float/2
  else total_funded
  end as cycle_amount
from users_month_transaction a left join dbt_cashadvance.fct_user_summary b on a.user_id = b.USER_ID
)
, result as (
select a.*
, b.base_amt
, b.created_date
from avg_transaction_cycle a left join users_eligibility b on a.month >= b.created_date
and a.user_id = b.user_id
qualify row_number() over (partition by a.month, a.user_id order by b.created_date desc) = 1
)
select * from result
-- select * from users_eligibility
-- order by created_date desc
-- select 
-- [transaction_date:month] as month,
-- ca_provider,
-- count(distinct user_id) as users,
-- sum(amount) as total_funded,
-- total_funded::float / users as ca_per_user
-- from bv_base
-- where user_id in (select user_id from IC_Dave_users)
-- and ((ca_provider = 'Dave' and amount < 1000) or (ca_provider = 'MoneyLion' and is_ic = true))
-- group by 1, 2
--select * from bvenrichment.enriched_transaction
limit 5000