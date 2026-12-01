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
