view: booking_optimizations_base {
  extension: required
  sql_table_name: ota.booking_optimizations ;;

  dimension: id {
    primary_key: yes
    type: number
    sql: ${TABLE}.id ;;
    hidden: yes
  }

  dimension: booking_id {
    type: number
    sql: ${TABLE}.booking_id ;;
    hidden: yes
  }

  dimension: repriced_by {
    type: string
    sql: ${TABLE}.repriced_by ;;
    hidden: yes
  }

  dimension: net {
    type: number
    sql: ${TABLE}.base ;;
    group_label: "Price"
    description: "Base fare of this price row, in the booking currency."
  }

  dimension: tax {
    type: number
    sql: ${TABLE}.tax ;;
    group_label: "Price"
    description: "Tax of this price row, in the booking currency."
  }

  dimension: price_total {
    type: number
    sql: ${net} + ${tax} ;;
    value_format_name: usd
    group_label: "Price"
    description: "Base fare plus tax of this price row."
  }
}

view: price_before {
  extends: [booking_optimizations_base]
  # Price row written by us (repriced_by = 'agency') before Wenrix optimization.
}

view: price_after {
  extends: [booking_optimizations_base]
  # Price row written after Wenrix optimization (repriced_by = 'wenrix').
}
