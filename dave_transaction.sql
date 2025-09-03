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
where transaction_date > dateadd(month, -5, current_date)
and (amount > 1 or amount <-1)   --ignore small adjustment transactions
-- and amount > 1                   --positive transactions only --> cash advances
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
where (ca_provider = 'Dave' and amount <= 500 and amount >= 25) 
)

select * from users_transaction