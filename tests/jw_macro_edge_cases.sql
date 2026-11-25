{{ config(tags=['jinja_workshop']) }}

{# SQL harness: a data test returns failing rows. No model relation required. #}
with actual as (
    select
        {{ jw_safe_divide('5', '2') }} as fractional_result,
        {{ jw_safe_divide('5', '0') }} as zero_result,
        {{ jw_safe_divide('5', 'cast(null as integer)') }} as null_result,
        {{ jw_normalize_text("'  OnLiNe  '") }} as normalized,
        {{ jw_normalize_text("'   '") }} as blank_result,
        {{ jw_sql_literal("O'Reilly") }} as quoted_result
)
select *
from actual
where fractional_result is distinct from 2.5
   or zero_result is not null
   or null_result is not null
   or normalized is distinct from 'online'
   or blank_result is not null
   or quoted_result is distinct from 'O''Reilly'
