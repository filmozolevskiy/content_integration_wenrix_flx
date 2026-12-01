connection: "ota"

include: "/views/**/*.view.lkml"

explore: flx_bookings {
  label: "FLX NDC Wenrix optimization"
  description: "One row per booking. Shows Optifare coverage, reservation result, Wenrix outcomes, payment method, and price before and after Wenrix. Defaults to FLX NDC, real bookings, last 30 days."
  fields: [ALL_FIELDS*, -wenrix_reservations.reservation_count, -wenrix_reservations.accepted_count, -wenrix_reservations.accept_rate]

  always_filter: {
    filters: [
      flx_bookings.booking_date: "30 days",
      flx_bookings.is_test: "no",
      flx_bookings.gds: "Farelogixndc"
    ]
  }

  join: wenrix_reservations {
    type: left_outer
    relationship: one_to_one
    sql_on: ${flx_bookings.id} = ${wenrix_reservations.booking_id} AND ${wenrix_reservations.optimization_type} = 'optifare' ;;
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
