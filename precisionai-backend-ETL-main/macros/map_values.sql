{% macro map_values(dictionary, column, column_prefix="") %}
{% if column_prefix != "" %} {% set column_prefix = column_prefix + "." %} {% endif %}
    CASE {% for dict_key in dictionary.keys() %}
        WHEN {{column_prefix}}{{column}} = '{{dict_key}}' THEN '{{ dictionary[dict_key] }}'
    {%- endfor %}
    ELSE {{ column_prefix }}{{ column }} END
{% endmacro %}