# Reports

**Where:** `src/contexts/Reporting/`: counters by day, a driver's day, and the rides report.

The legacy reports were SQL over the live tables: slow, and wrong whenever a table changed. Fareline's reports read rows **written as the facts happen**, by the unit of work of each fact, so a report is a page of an index, whatever the volume.

## Counters

[`ride.rr`](https://github.com/tycheg/pilot-model/blob/v0.7.3/src/contexts/Reporting/model/ride.rr#L20-L54):

```rr from=pilot-model:src/contexts/Reporting/model/ride.rr#L20
aggregate RideDay
  id DayClass
  day date
  classCode string
  booked int
  completed int
  cancelled int
  revenue decimal

  index byDay(day, classCode)

  command countBooked(onDay date, inClass string)
    bookedCounted(onDay: onDay, inClass: inClass)

  command countCompleted(onDay date, inClass string, amount decimal)
    completedCounted(onDay: onDay, inClass: inClass, amount: amount)

  command countCancelled(onDay date, inClass string)
    cancelledCounted(onDay: onDay, inClass: inClass)

  event bookedCounted(onDay date, inClass string)
    day = onDay
    classCode = inClass
    booked = booked + 1

  event completedCounted(onDay date, inClass string, amount decimal)
    day = onDay
    classCode = inClass
    completed = completed + 1
    revenue = revenue + amount

  event cancelledCounted(onDay date, inClass string)
    day = onDay
    classCode = inClass
    cancelled = cancelled + 1
```

- **A row per day and class**, its identifier a value (`DayClass`): Reporting's ACLs of Booking and Dispatch call `countBooked`, `countCompleted` and `countCancelled` on `RideDay.Id(DayClass(…))` as rides happen.
- **The events add to numbers.** On an engine that applies increments, concurrent rides do not conflict on the day's row.
- The report is `RideDay.Days`, a page of rows by `byDay`, never a scan of rides.

## The rides report: a projection

A row per ride with data of three contexts: the route and the rider from Booking, the driver and the base from Dispatch, the payment from Payments. Reporting keeps a `RideLine` per ride from their events, and the line writes the report's row, **whole**, whenever it changes:

[`rides.rr`](https://github.com/tycheg/pilot-model/blob/v0.7.3/src/contexts/Reporting/model/rides.rr#L142-L163):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L143
## The ride's row of the report, written whole
command report()
  RideReport(
    id: RideReport.Id(id),
    bookedAt: bookedAt,
    pickupAt: pickupAt,
    closedAt: closedAt,
    outcome: outcome,
    riderName: riderName,
    pickup: pickup,
    dropoff: dropoff,
    classCode: classCode,
    miles: miles,
    minutes: minutes,
    driver: driver,
    base: base,
    account: account,
    pay: pay,
    fare: fare,
    paid: paid,
    refunded: refunded,
  )
```

[`rides.rr`](https://github.com/tycheg/pilot-model/blob/v0.7.3/src/contexts/Reporting/model/rides.rr#L216-L240):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L217
projection RideReport
  id RideLine.Id
  bookedAt timestamp
  pickupAt timestamp
  closedAt timestamp?
  outcome RideOutcome
  riderName string
  pickup string
  dropoff string
  classCode string
  miles decimal
  minutes int
  driver string
  base Base.Id?
  account BusinessAccount.Id?
  pay string
  fare decimal
  paid decimal
  refunded decimal

  index byBookedAt(desc(bookedAt))
  index byOutcomeBookedAt(outcome, desc(bookedAt))
  index byBaseBookedAt(base, desc(bookedAt))
  index byAccountBookedAt(account, desc(bookedAt))
  index byOutcomeClassBaseAccountPayBookedAt(outcome, classCode, base, account, pay, desc(bookedAt))
```

- **Written whole by the record that has all the data,** so rows converge whatever the order of writes: the projection could live in another store, asynchronous, and nothing in the model would change.
- **Indexes for the office's filters**: by day, outcome, base, business account, and one for all of them.

## Why this way

A report computed at read time is a scan; a report kept by its facts is an index lookup, and its rows are as consistent as the facts' units of work. The price is writing the rows, which the model does in the same commands that make the facts.

## The tests

"Rides booked, completed and cancelled are counted by day and class", "Each day has its own counters", and the driver's day: "A driver's day: rides by payment, fares, the commission and the earnings", "A work pass counts on the driver's day", "Minutes on duty count when the driver goes off duty".
