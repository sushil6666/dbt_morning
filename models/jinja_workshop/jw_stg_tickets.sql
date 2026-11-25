{{ config(materialized='view', tags=['jinja_workshop']) }}

{# A source is external to the build DAG. This lab owns its fixture as a seed,
   so declare the seed dependency explicitly. Production ingestion belongs outside dbt. #}
-- depends_on: {{ ref('jinja_workshop_tickets') }}

{% set debug_enabled = var('jw_debug', false) | as_bool %}
{% if execute and debug_enabled %}
    {% if target.name in ['prod', 'production'] %}
        {% do log('Workshop production target; destination=' ~ this, info=true) %}
    {% else %}
        {% do log('Workshop target=' ~ target.name ~ '; destination=' ~ this, info=true) %}
    {% endif %}
{% endif %}

select
    {{ jw_staging_projection() }}
from {{ source('jinja_workshop', 'tickets') }}
