{% macro inclause(list_to_inclause) %}
    ({{ "'" + list_to_inclause|join("', '") + "'" }})
{% endmacro %}