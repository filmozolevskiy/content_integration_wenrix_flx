view: bookings {
  sql_table_name: ota.bookings ;;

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

  dimension_group: booking {
    type: time
    timeframes: [raw, time, date, week, month]
    sql: ${TABLE}.booking_date ;;
    group_label: "1. DATE"
    description: "Booking date (UTC)."
  }

  dimension: gds {
    type: string
    sql: ${TABLE}.gds ;;
    label: "GDS / content source"
    group_label: "2. BOOKING"
    description: "Content source. FLX NDC = Farelogixndc."
  }

  dimension: status {
    type: string
    sql: ${TABLE}.status ;;
    label: "Booking status"
    group_label: "2. BOOKING"
    description: "Final booking status: not_issued, issued, cancelled, voided."
  }

  dimension: validating_carrier {
    type: string
    sql: ${TABLE}.validating_carrier ;;
    group_label: "2. BOOKING"
    description: "Validating airline code."
  }

  dimension: is_test {
    type: yesno
    sql: ${TABLE}.is_test = 1 ;;
    group_label: "2. BOOKING"
    description: "Yes for test bookings."
  }
}
