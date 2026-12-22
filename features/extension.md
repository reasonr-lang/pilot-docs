# A company's own rules

**Where:** `src/extensions/lonestar/`, the extension of the tenant Lone Star Cabs.

Every company runs on the same model, but some have rules of their own. Lone Star Cabs prices long rides differently and takes no cash for an expensive one. Instead of a fork or a setting for each such wish, it is an **extension**, compiled and tested with the base:

[`rates.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/extensions/lonestar/contexts/Pricing/model/rates.rr#L5-L18):

```rr from=pilot-model:src/extensions/lonestar/contexts/Pricing/model/rates.rr#L5
extend RateCard
  ## Past 15 miles a mile costs half the card's rate
  rule fareOfRoute(
    classCode string,
    baseRate decimal,
    perMileRate decimal,
    perMinuteRate decimal,
    minimumRate decimal,
    miles decimal,
    minutes decimal,
  ) decimal
    let near = min(miles, 15)
    let far = max(miles - 15, 0)
    return max(round(baseRate + perMileRate * near + perMileRate / 2 * far + perMinuteRate * minutes, 2), minimumRate)
```

[`ride.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/extensions/lonestar/contexts/Booking/model/ride.rr#L5-L12):

```rr from=pilot-model:src/extensions/lonestar/contexts/Booking/model/ride.rr#L5
extend Ride
  ## A cash ride over $100 is not booked
  on booked
    if pay == PayBy.cash && amount > 100
      cashRideTooDear(limit: 100)

  @title("A cash ride costs at most {limit}: pay by card")
  error cashRideTooDear(limit decimal)
```

- **`rule fareOfRoute`** replaces Pricing's extension point: the base declares the rule with its default body, and Lone Star's body charges half the rate past fifteen miles.
- **`on booked`** reacts to the base's event in the same unit of work and **raises an error**: a cash ride over $100 is not booked at all.
- **`engine.yaml`** maps the tenant to the extension: `lonestar: { extension: lonestar }`.

## Why this way

The base stays one program; the company's rules are a few lines a reviewer reads in one place; and the compiler checks the extension against the base on every change.

## The tests

**Every base test runs on the extension too** (`ok src [lonestar] tests: …`), with the extension's own: "A cash ride over $100 is not booked", "A cash ride up to $100 is booked", and the rates' long ride. A base test the extension changes on purpose would be excluded with a reason; the pilot needs none.
