view: wenrix_reservations {
  sql_table_name: ota.booking_wenrix_reservations ;;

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

  dimension_group: created {
    type: time
    timeframes: [raw, time, date, week, month]
    sql: ${TABLE}.created_at ;;
    group_label: "1. DATE"
    description: "When genesis sent the reservation to Wenrix (UTC)."
  }

  dimension: optimization_type {
    type: string
    sql: ${TABLE}.optimization_type ;;
    group_label: "2. RESERVATION"
    description: "optifare = price optimization before ticketing. optivoid = void when price drops."
  }

  dimension: http_status {
    type: number
    sql: ${TABLE}.status ;;
    group_label: "2. RESERVATION"
    description: "HTTP status of the Wenrix reservation call. 201 = accepted. 0 = no response."
  }

  dimension: error_code {
    type: string
    sql: COALESCE(${TABLE}.error_code, 'none') ;;
    group_label: "2. RESERVATION"
    description: "Error code returned by Wenrix or genesis. 'none' when the call succeeded."
  }

  dimension: is_accepted {
    type: yesno
    sql: ${http_status} = 201 ;;
    group_label: "2. RESERVATION"
    description: "Yes when Wenrix accepted the reservation (HTTP 201)."
  }

  measure: reservation_count {
    type: count
    label: "Reservations"
    group_label: "Counts"
    description: "Wenrix reservations sent. One per booking and optimization type."
  }

  measure: accepted_count {
    type: count
    filters: [is_accepted: "yes"]
    label: "Accepted reservations"
    group_label: "Counts"
    description: "Reservations Wenrix accepted (HTTP 201)."
  }

  measure: accept_rate {
    type: number
    sql: 1.0 * ${accepted_count} / NULLIF(${reservation_count}, 0) ;;
    value_format_name: percent_1
    label: "Accept rate"
    group_label: "Rates"
    description: "Accepted reservations divided by all reservations sent."
  }
}
