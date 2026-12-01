view: flx_bookings {
  extends: [bookings]

  dimension: has_optifare {
    type: yesno
    sql: EXISTS (
           SELECT 1
           FROM ota.booking_wenrix_reservations wr
           WHERE wr.booking_id = ${TABLE}.id
             AND wr.optimization_type = 'optifare'
         ) ;;
    group_label: "3. WENRIX"
    description: "Yes when a Wenrix Optifare reservation exists for the booking."
  }

  dimension: payment_method {
    type: string
    sql: (
           SELECT CASE
                    WHEN bsi.fop = 'credit_card' THEN 'CC'
                    WHEN bsi.fop = 'cheque' AND v.id IS NULL THEN 'CK'
                    WHEN bsi.fop = 'cheque' THEN 'VCC'
                    ELSE 'other'
                  END
           FROM ota.booking_statement_items bsi
           LEFT JOIN ota.booking_virtual_card_statement_items v ON v.statement_item_id = bsi.id
           WHERE bsi.booking_id = ${TABLE}.id
             AND bsi.type = 'fare'
             AND bsi.transaction_type = 'sale'
             AND bsi.payment_processor = 'agency'
             AND bsi.status <> 'deleted'
           ORDER BY bsi.id
           LIMIT 1
         ) ;;
    group_label: "3. WENRIX"
    description: "How we paid the supplier. CC = credit card. CK = cheque. VCC = cheque paid with a virtual card. Blank when there is no fare payment row."
  }

  dimension: gain {
    type: number
    sql: CASE WHEN ${price_after.price_total} > 0
              THEN ${price_before.price_total} - ${price_after.price_total}
         END ;;
    value_format_name: usd
    group_label: "3. WENRIX"
    description: "Price before minus price after Wenrix (base fare plus tax). Blank when Wenrix did not price the booking or its price is 0."
  }

  dimension: reached_optimizing {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${wenrix_reservations.id} AND n.status = 'optimizing_pnr') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix reported optimizing_pnr for the Optifare reservation."
  }

  dimension: reached_ticketed {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${wenrix_reservations.id} AND n.status = 'ticketed') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix reported ticketed for the Optifare reservation."
  }

  dimension: reached_rejected {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${wenrix_reservations.id} AND n.status = 'rejected') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix rejected the Optifare reservation."
  }

  dimension: reached_halted {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${wenrix_reservations.id} AND n.status = 'optimization_halted') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix halted optimization for the Optifare reservation."
  }

  measure: reservations_sent {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    label: "Reservations sent to Wenrix"
    group_label: "Wenrix reservations"
    description: "Distinct Optifare reservations. FLX NDC has at most one per booking."
  }

  measure: reservations_accepted {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    filters: [wenrix_reservations.is_accepted: "yes"]
    label: "Accepted reservations"
    group_label: "Wenrix reservations"
    description: "Optifare reservations Wenrix accepted (HTTP 201)."
  }

  measure: accept_rate {
    type: number
    sql: 1.0 * ${reservations_accepted} / NULLIF(${reservations_sent}, 0) ;;
    value_format_name: percent_1
    label: "Accept rate"
    group_label: "Rates"
    description: "Accepted reservations divided by reservations sent."
  }

  measure: reservations_optimizing {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    filters: [reached_optimizing: "yes"]
    label: "Reservations optimizing"
    group_label: "Wenrix outcomes"
    description: "Reservations that reached optimizing_pnr."
  }

  measure: reservations_ticketed {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    filters: [reached_ticketed: "yes"]
    label: "Reservations ticketed"
    group_label: "Wenrix outcomes"
    description: "Reservations Wenrix reported as ticketed."
  }

  measure: reservations_rejected {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    filters: [reached_rejected: "yes"]
    label: "Reservations rejected"
    group_label: "Wenrix outcomes"
    description: "Reservations Wenrix rejected."
  }

  measure: reservations_halted {
    type: count_distinct
    sql: ${wenrix_reservations.id} ;;
    filters: [reached_halted: "yes"]
    label: "Reservations halted"
    group_label: "Wenrix outcomes"
    description: "Reservations where Wenrix halted optimization."
  }

  measure: ticketed_rate {
    type: number
    sql: 1.0 * ${reservations_ticketed} / NULLIF(${reservations_accepted}, 0) ;;
    value_format_name: percent_1
    label: "Ticketed rate"
    group_label: "Rates"
    description: "Ticketed reservations divided by accepted reservations."
  }

  measure: booking_count {
    type: count_distinct
    sql: ${id} ;;
    label: "Bookings"
    group_label: "Counts"
    description: "Distinct bookings."
  }

  measure: optifare_booking_count {
    type: count_distinct
    sql: ${id} ;;
    filters: [has_optifare: "yes"]
    label: "Bookings with Optifare"
    group_label: "Counts"
    description: "Distinct bookings that have a Wenrix Optifare reservation."
  }

  measure: optifare_share {
    type: number
    sql: 1.0 * ${optifare_booking_count} / NULLIF(${booking_count}, 0) ;;
    value_format_name: percent_1
    label: "Optifare share"
    group_label: "Rates"
    description: "Bookings with Optifare divided by all bookings."
  }

  measure: wenrix_priced_count {
    type: count_distinct
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${id} END ;;
    label: "Bookings priced by Wenrix"
    group_label: "Counts"
    description: "Distinct bookings with a usable Wenrix price (price after greater than 0)."
  }

  measure: price_before_sum {
    type: sum
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${price_before.price_total} END ;;
    value_format_name: usd
    label: "Price before Wenrix"
    group_label: "Price"
    description: "Sum of price before Wenrix, only for bookings priced by Wenrix."
  }

  measure: price_after_sum {
    type: sum
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${price_after.price_total} END ;;
    value_format_name: usd
    label: "Price after Wenrix"
    group_label: "Price"
    description: "Sum of price after Wenrix, only for bookings priced by Wenrix."
  }

  measure: gain_sum {
    type: sum
    sql: ${gain} ;;
    value_format_name: usd
    label: "Gain"
    group_label: "Price"
    description: "Total price before minus price after Wenrix."
  }

  measure: gain_per_booking {
    type: number
    sql: 1.0 * ${gain_sum} / NULLIF(${wenrix_priced_count}, 0) ;;
    value_format_name: usd
    label: "Gain per priced booking"
    group_label: "Price"
    description: "Total gain divided by bookings priced by Wenrix."
  }
}
