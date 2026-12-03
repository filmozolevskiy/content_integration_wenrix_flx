connection: "ota"

include: "/views/**/*.view.lkml"

explore: flx_bookings {
  label: "FLX NDC Wenrix optimization"
  description: "One row per booking. Shows Optifare coverage, reservation result, Wenrix outcomes, payment method, and price before and after Wenrix. Defaults to FLX NDC, real bookings, last 30 days."

  always_filter: {
    filters: [
      flx_bookings.booking_date: "30 days",
      flx_bookings.is_test: "no",
      flx_bookings.gds: "Farelogixndc"
    ]
  }
}
