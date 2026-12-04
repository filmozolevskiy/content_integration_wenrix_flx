view: flx_bookings {
  sql_table_name: ota.bookings ;;

  # -------------------------
  # Keys (hidden helper lookups)
  # -------------------------

  # One Optifare reservation per FLX NDC booking (verified in SQL, 0 duplicates).
  dimension: reservation_id {
    type: number
    sql: (
           SELECT wr.id
           FROM ota.booking_wenrix_reservations wr
           WHERE wr.booking_id = ${TABLE}.id
             AND wr.optimization_type = 'optifare'
           ORDER BY wr.id
           LIMIT 1
         ) ;;
    hidden: yes
  }

  # -------------------------
  # 1. DATE
  # -------------------------

  dimension_group: booking {
    type: time
    timeframes: [raw, time, date, week, month]
    sql: ${TABLE}.booking_date ;;
    group_label: "1. DATE"
    description: "Booking date (UTC)."
  }

  # -------------------------
  # 2. BOOKING
  # -------------------------

  dimension: id {
    primary_key: yes
    type: number
    sql: ${TABLE}.id ;;
    label: "Booking ID"
    group_label: "2. BOOKING"
    description: "Booking id. Click to open the ResPro page."
    link: {
      label: "Open ResPro page"
      url: "https://reservations.voyagesalacarte.ca/booking/index/{{ value }}"
    }
  }

  dimension: gds {
    type: string
    sql: ${TABLE}.gds ;;
    label: "GDS / content source"
    suggestions: ["Farelogixndc"]
    group_label: "2. BOOKING"
    description: "Content source. FLX NDC = Farelogixndc."
  }

  dimension: status {
    type: string
    sql: ${TABLE}.status ;;
    label: "Booking status"
    suggestions: ["issued", "not_issued", "cancelled", "voided"]
    group_label: "2. BOOKING"
    description: "Final booking status: not_issued, issued, cancelled, voided."
  }

  dimension: validating_carrier {
    type: string
    sql: ${TABLE}.validating_carrier ;;
    suggestions: ["AA", "TS", "CM", "WS"]
    group_label: "2. BOOKING"
    description: "Validating airline code."
  }

  dimension: is_test {
    type: yesno
    sql: ${TABLE}.is_test = 1 ;;
    group_label: "2. BOOKING"
    description: "Yes for test bookings."
  }

  dimension: is_multiticket {
    type: yesno
    sql: ${TABLE}.is_multiticket = 1 ;;
    label: "Multi-ticket (Yes / No)"
    group_label: "2. BOOKING"
    description: "Yes when the booking is one leg of a multi-ticket pair."
  }

  dimension: multiticket_role {
    type: string
    sql: COALESCE(${TABLE}.multiticket_relationship_type, 'single') ;;
    label: "Multi-ticket role"
    suggestions: ["single", "master", "slave"]
    group_label: "2. BOOKING"
    description: "master or slave for a multi-ticket pair. single for a normal booking."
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
    suggestions: ["CC", "CK", "VCC", "other"]
    group_label: "2. BOOKING"
    description: "How we paid the supplier. CC = credit card. CK = cheque. VCC = cheque paid with a virtual card. Blank when there is no fare payment row."
  }

  # -------------------------
  # 3. WENRIX RESERVATION
  # -------------------------

  dimension: has_optifare {
    type: yesno
    sql: ${reservation_id} IS NOT NULL ;;
    group_label: "3. WENRIX"
    description: "Yes when a Wenrix Optifare reservation exists for the booking."
  }

  dimension: hours_to_departure {
    hidden: yes
    type: number
    sql: FLOOR(TIMESTAMPDIFF(MINUTE, ${TABLE}.booking_date, ${TABLE}.departure_date) / 60) ;;
    group_label: "3. WENRIX"
    description: "Whole hours from booking to departure (rounded down)."
  }

  dimension: departs_within_24h {
    hidden: yes
    type: yesno
    sql: ${hours_to_departure} < 24 ;;
    group_label: "3. WENRIX"
    description: "Yes when the first departure is less than 24 hours after booking."
  }

  dimension: has_seats {
    hidden: yes
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_statement_items i
                 WHERE i.booking_id = ${TABLE}.id AND i.type = 'seatmap_fee' AND i.status <> 'deleted') ;;
    group_label: "3. WENRIX"
    description: "Yes when the booking has a seatmap fee statement row that is not deleted."
  }

  dimension: wenrix_status {
    type: string
    sql: CASE
           WHEN ${has_optifare} THEN 'Sent to Wenrix'
           WHEN ${departs_within_24h} AND ${has_seats} THEN 'Not sent: departs within 24h + seats'
           WHEN ${departs_within_24h} THEN 'Not sent: departs within 24h'
           WHEN ${has_seats} THEN 'Not sent: has seats'
           ELSE 'Not sent: no known reason'
         END ;;
    suggestions: ["Sent to Wenrix", "Not sent: departs within 24h + seats", "Not sent: departs within 24h", "Not sent: has seats", "Not sent: no known reason"]
    group_label: "3. WENRIX"
    description: "Sent to Wenrix, or the known reason it was not: departs within 24 hours of booking, has seats (seatmap fee rows), or both. 'No known reason' covers everything else, including multi-ticket bookings."
  }

  dimension: http_status {
    type: number
    sql: (SELECT wr.status FROM ota.booking_wenrix_reservations wr WHERE wr.id = ${reservation_id}) ;;
    group_label: "3. WENRIX"
    description: "HTTP status of the Wenrix reservation call. 201 = accepted. 0 = no response. Blank when the booking has no Optifare reservation."
  }

  dimension: error_code {
    type: string
    sql: (SELECT COALESCE(wr.error_code, 'none') FROM ota.booking_wenrix_reservations wr WHERE wr.id = ${reservation_id}) ;;
    suggestions: ["none", "invalid_request_payload", "api_exception"]
    group_label: "3. WENRIX"
    description: "Error code returned by Wenrix or genesis. 'none' when the call succeeded. Blank when the booking has no Optifare reservation."
  }

  dimension: is_accepted {
    type: yesno
    sql: ${http_status} = 201 ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix accepted the reservation (HTTP 201)."
  }

  dimension: reached_optimizing {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${reservation_id} AND n.status = 'optimizing_pnr') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix reported optimizing_pnr for the Optifare reservation."
  }

  dimension: reached_ticketed {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${reservation_id} AND n.status = 'ticketed') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix reported ticketed for the Optifare reservation."
  }

  dimension: reached_rejected {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${reservation_id} AND n.status = 'rejected') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix rejected the Optifare reservation."
  }

  dimension: reached_halted {
    type: yesno
    sql: EXISTS (SELECT 1 FROM ota.booking_wenrix_reservation_notifications n
                 WHERE n.wenrix_reservation_id = ${reservation_id} AND n.status = 'optimization_halted') ;;
    group_label: "3. WENRIX"
    description: "Yes when Wenrix halted optimization for the Optifare reservation."
  }

  # -------------------------
  # 4. PRICE
  # -------------------------

  dimension: price_before_total {
    type: number
    sql: (
           SELECT bo.base + bo.tax
           FROM ota.booking_optimizations bo
           WHERE bo.booking_id = ${TABLE}.id
             AND bo.repriced_by = 'agency'
           ORDER BY bo.id
           LIMIT 1
         ) ;;
    value_format_name: usd
    group_label: "4. PRICE"
    description: "Price before Wenrix optimization (base fare plus tax), written by us (repriced_by = agency)."
  }

  dimension: price_after_total {
    type: number
    sql: (
           SELECT bo.base + bo.tax
           FROM ota.booking_optimizations bo
           WHERE bo.booking_id = ${TABLE}.id
             AND bo.repriced_by = 'wenrix'
           ORDER BY bo.id
           LIMIT 1
         ) ;;
    value_format_name: usd
    group_label: "4. PRICE"
    description: "Price after Wenrix optimization (base fare plus tax), repriced_by = wenrix."
  }

  dimension: gain {
    type: number
    sql: CASE WHEN ${price_after_total} > 0
              THEN ${price_before_total} - ${price_after_total}
         END ;;
    value_format_name: usd
    group_label: "4. PRICE"
    description: "Price before minus price after Wenrix. Blank when Wenrix did not price the booking or its price is 0."
  }

  # -------------------------
  # Measures
  # -------------------------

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

  measure: reservations_sent {
    type: count_distinct
    sql: ${reservation_id} ;;
    label: "Reservations sent to Wenrix"
    group_label: "Wenrix reservations"
    description: "Distinct Optifare reservations. FLX NDC has at most one per booking."
  }

  measure: reservations_accepted {
    type: count_distinct
    sql: ${reservation_id} ;;
    filters: [is_accepted: "yes"]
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
    sql: ${reservation_id} ;;
    filters: [reached_optimizing: "yes"]
    label: "Reservations optimizing"
    group_label: "Wenrix outcomes"
    description: "Reservations that reached optimizing_pnr."
  }

  measure: reservations_ticketed {
    type: count_distinct
    sql: ${reservation_id} ;;
    filters: [reached_ticketed: "yes"]
    label: "Reservations ticketed"
    group_label: "Wenrix outcomes"
    description: "Reservations Wenrix reported as ticketed."
  }

  measure: reservations_rejected {
    type: count_distinct
    sql: ${reservation_id} ;;
    filters: [reached_rejected: "yes"]
    label: "Reservations rejected"
    group_label: "Wenrix outcomes"
    description: "Reservations Wenrix rejected."
  }

  measure: reservations_halted {
    type: count_distinct
    sql: ${reservation_id} ;;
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

  measure: wenrix_priced_count {
    hidden: yes
    type: count_distinct
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${id} END ;;
    label: "Bookings priced by Wenrix"
    group_label: "Counts"
    description: "Distinct bookings with a usable Wenrix price (price after greater than 0)."
  }

  measure: price_before_sum {
    type: sum
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${price_before_total} END ;;
    value_format_name: usd
    label: "Price before Wenrix"
    group_label: "Price"
    description: "Sum of price before Wenrix, only for bookings priced by Wenrix."
  }

  measure: price_after_sum {
    type: sum
    sql: CASE WHEN ${gain} IS NOT NULL THEN ${price_after_total} END ;;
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
