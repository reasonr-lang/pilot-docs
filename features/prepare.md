# Reading before deciding

**Where:** the bookings of `Booking.Ride` (`src/contexts/Booking/model/request.rr`), and their race tests.

A booking needs data from four other places: the addresses' points (Geo's geocoder), the route's length and time (Geo's router), the fare (Pricing), and for a work ride the member's limit and discount (Corporate). A command reads none of it in its unit of work. It reads it first, in **`prepare`**:

[`request.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Booking/model/request.rr#L126-L181):

```rr from=pilot-model:src/contexts/Booking/model/request.rr#L126
command(Member) RequestForWork(
  pickupAddress string,
  dropoffAddress string,
  vehicleClass string,
  rideExtras set<Extra>?,
  pickupTime timestamp?,
  @freetext @was(note) noteForDriver string?,
)
  prepare
    let from list<Place> = places(text: pickupAddress)
    let to list<Place> = places(text: dropoffAddress)
    let route Route = routeBetween(
      fromLat: from.first?.lat ?? 0.0,
      fromLon: from.first?.lon ?? 0.0,
      toLat: to.first?.lat ?? 0.0,
      toLon: to.first?.lon ?? 0.0,
    )
    let quote RideQuote = quoteOf(
      classCode: vehicleClass,
      meters: route.meters,
      seconds: route.seconds,
      from: from.first,
      to: to.first,
      rideExtras: rideExtras ?? [],
      at: pickupTime ?? now,
      business: true,
    )
    let terms MemberTerms = memberTerms(memberId: me)
  let accountId = terms.accountId
  if !terms.known || accountId == none
    notAMember()
    return
  checkTrip(from: from, to: to, quote: quote, vehicleClass: vehicleClass, pickupTime: pickupTime)
  if hasErrors
    return
  let fareDue = round(quote.amount * decimal(100 - terms.discount) / 100, 2)
  booked(
    name: terms.name,
    phoneNumber: terms.phone,
    from: from.first ?? Place(label: "", lat: 0.0, lon: 0.0),
    to: to.first ?? Place(label: "", lat: 0.0, lon: 0.0),
    inClass: vehicleClass,
    withExtras: rideExtras ?? [],
    length: route.meters,
    duration: route.seconds,
    price: Price(quoted: quote.amount, discount: quote.amount - fareDue, points: 0, surge: quote.surge, promo: ""),
    amount: fareDue,
    text: (noteForDriver ?? "").trim(),
    at: now,
    pickupWhen: pickupTime ?? now,
    customerId: none,
    memberId: me,
    accountId: accountId,
    pay: PayBy.account,
    paymentState: RidePayment.account,
    byStaff: none,
```

- **Every value is typed** (`let route Route = …`), and the body sees them read-only.
- **Other contexts through Booking's own ACL queries:** `places`, `routeBetween`, `quoteOf` and `memberTerms` are queries of Booking's ACLs of Geo, Pricing and Corporate, answering in Booking's types.
- **External queries** (the geocoder and the router are external systems) may be called only here and in queries, never in a command's body.
- **The decision is the body's:** a member who is not one is `notAMember`, a trip that fails its checks fails, and the unit of work records exactly the values it decided on.

## The race

`prepare`'s values are read before the unit of work and may be stale by its commit. The guard of the unit of work, a second check that only a race reaches, is tested with **`meanwhile`**: the `when` command runs its `prepare`, the `meanwhile` steps run, then its unit of work runs on what `prepare` read:

[`request.test.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Booking/tests/request.test.rr#L360-L384):

```rr from=pilot-model:src/contexts/Booking/tests/request.test.rr#L360
test "A promo code archived while a rider books is not used"
  given
    [economyFleetClass].Add(classCode: "economy", className: "Economy", inGroup: none, atPosition: 1).as(admin)
    [economyRates].Set(baseFare: 3.00, perMile: 1.50, perMinute: 0.30, minimumFare: 8.00).as(admin)
    [sophia].SignUp(riderName: "Sophia Reed", riderPhone: "+15125550140").as(sophia)
    [promotions].CreateCode(
      code: "SPRING",
      percentOff: 0,
      amountOff: 5.00,
      validFrom: today,
      validTo: today.addDays(1),
      maxUses: 0,
    ).as(admin)
  when
    [sophiaRide].Request(
      pickupAddress: "Capitol",
      dropoffAddress: "Airport",
      vehicleClass: "economy",
      paidBy: PayBy.cash,
      promoCode: "SPRING",
    ).as(sophia)
    meanwhile
      [Riders.PromoCode.Id("SPRING")].Archive().as(admin)
  then
    error(notValid())
```

The rider's booking read a valid promo code in its `prepare`; meanwhile the office archived it; the booking's unit of work, which checks again against the code's own record, refuses it.

## Why this way

A unit of work that reads nothing it was not given is short, never waits on another system, and is replayed exactly. Invariants stay with the records that own them: Riders' promo code counts its own uses, and a booking that loses the race is refused there.

## The tests

The pilot tests its races this way: the last use of a promo code, a promo code archived while a rider books, one rider booking twice at once with one code, and "A member removed while booking a work ride does not book it".
