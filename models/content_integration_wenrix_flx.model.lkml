connection: "ota"

include: "/views/**/*.view.lkml"

explore: content_integration_wenrix_flx {
  label: "Wenrix optimization (FLX NDC)"
  description: "One row per Wenrix reservation. Joined to the booking and to Wenrix notifications. Defaults to FLX NDC (gds Farelogixndc), real bookings, last 30 days."
  from: wenrix_reservations
  view_name: wenrix_reservations

  always_filter: {
    filters: [
      wenrix_reservations.created_date: "30 days",
      bookings.is_test: "no",
      bookings.gds: "Farelogixndc"
    ]
  }

  join: bookings {
    type: inner
    relationship: many_to_one
    sql_on: ${wenrix_reservations.booking_id} = ${bookings.id} ;;
  }

  join: notifications {
    type: left_outer
    relationship: one_to_many
    sql_on: ${wenrix_reservations.id} = ${notifications.wenrix_reservation_id} ;;
  }
}

explore: flx_bookings {
  label: "FLX NDC bookings and Wenrix price"
  description: "One row per booking. Shows Optifare coverage, payment method, and price before and after Wenrix. Defaults to FLX NDC, real bookings, last 30 days."

  always_filter: {
    filters: [
      flx_bookings.booking_date: "30 days",
      flx_bookings.is_test: "no",
      flx_bookings.gds: "Farelogixndc"
    ]
  }

  join: price_before {
    type: left_outer
    relationship: one_to_one
    sql_on: ${flx_bookings.id} = ${price_before.booking_id} AND ${price_before.repriced_by} = 'agency' ;;
  }

  join: price_after {
    type: left_outer
    relationship: one_to_one
    sql_on: ${flx_bookings.id} = ${price_after.booking_id} AND ${price_after.repriced_by} = 'wenrix' ;;
  }
}
