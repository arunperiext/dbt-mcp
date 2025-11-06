{% macro filter_countries(countries, column_prefix="c", column_name="COUNTRY_CODE") %}
{% if column_prefix != "" %} {% set column_prefix = column_prefix + "." %} {% endif %}
    {{ column_prefix }}{{column_name}} IN {{ inclause(countries) }}
{% endmacro %}