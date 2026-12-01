view: notifications {
  sql_table_name: ota.booking_wenrix_reservation_notifications ;;

  dimension: id {
    primary_key: yes
    type: number
    sql: ${TABLE}.id ;;
    hidden: yes
  }

  dimension: wenrix_reservation_id {
    type: number
    sql: ${TABLE}.wenrix_reservation_id ;;
    hidden: yes
  }

  dimension_group: created {
    type: time
    timeframes: [raw, time, date]
    sql: ${TABLE}.created_at ;;
    group_label: "1. DATE"
    description: "When Wenrix sent the notification (UTC)."
  }

  dimension: type {
    type: string
    sql: ${TABLE}.type ;;
    group_label: "2. NOTIFICATION"
    description: "Notification type, for example optimization_update or savings_update."
  }

  dimension: status {
    type: string
    sql: ${TABLE}.status ;;
    group_label: "2. NOTIFICATION"
    description: "Wenrix status: optimizing_pnr, ticketed, rejected, optimization_halted, pnr_changed, pnr_canceled, void_completed."
  }

  measure: notification_count {
    type: count
    label: "Notifications"
    group_label: "Counts"
    description: "Notification rows. One reservation can have several."
  }

  measure: reservations_with_notification {
    type: count_distinct
    sql: ${wenrix_reservation_id} ;;
    label: "Reservations with a notification"
    group_label: "Counts"
    description: "Distinct reservations that received at least one notification."
  }

  measure: reservations_optimizing {
    type: count_distinct
    sql: ${wenrix_reservation_id} ;;
    filters: [status: "optimizing_pnr"]
    label: "Reservations optimizing"
    group_label: "Outcomes"
    description: "Distinct reservations that reached optimizing_pnr."
  }

  measure: reservations_ticketed {
    type: count_distinct
    sql: ${wenrix_reservation_id} ;;
    filters: [status: "ticketed"]
    label: "Reservations ticketed"
    group_label: "Outcomes"
    description: "Distinct reservations Wenrix reported as ticketed."
  }

  measure: reservations_rejected {
    type: count_distinct
    sql: ${wenrix_reservation_id} ;;
    filters: [status: "rejected"]
    label: "Reservations rejected"
    group_label: "Outcomes"
    description: "Distinct reservations Wenrix rejected."
  }

  measure: reservations_halted {
    type: count_distinct
    sql: ${wenrix_reservation_id} ;;
    filters: [status: "optimization_halted"]
    label: "Reservations halted"
    group_label: "Outcomes"
    description: "Distinct reservations where Wenrix halted optimization."
  }

  measure: ticketed_rate {
    type: number
    sql: 1.0 * ${reservations_ticketed} / NULLIF(${wenrix_reservations.accepted_count}, 0) ;;
    value_format_name: percent_1
    label: "Ticketed rate"
    group_label: "Rates"
    description: "Ticketed reservations divided by accepted reservations."
  }
}
