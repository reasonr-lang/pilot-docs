# Reports

**Where:** `src/contexts/Reporting/`: reports over the events of the rides and the drivers, a dashboard, and the rides report.

The legacy reports were SQL over the live tables: slow, and wrong whenever a table changed. Fareline's reports are queries over the **events** — the rides' lines and the drivers in Reporting — whose rows the engine keeps in its analytics store (PostgreSQL or ClickHouse) as the facts commit. Any period and any grouping is one query, in the user's zone; nothing is counted when a ride happens.

## Rides by day and class

[`rides.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/rides.rr#L214-L234):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L214
## The rides by day and class between two days in the user's zone, the
## last day first (the last 30 days by default): booked, completed,
## cancelled and the revenue of the completed ones
@was(RideDay.Days)
@mcp("The rides by day and class between two days in the user's zone, the last day first (the last 30 days by default)")
query(Staff, admin) Days(period Period?, pageReq PageRequest, z zone = callerZone) page<RideDayRow>
  let p = period ?? Period(from: now.dateIn(z).addDays(-30), to: now.dateIn(z))
  return [RideLine.events]
    .where(at != none && at >= p.from.at(time"00:00", z) && at < p.to.addDays(1).at(time"00:00", z))
    .group(day: at.dateIn(z), classCode: inClass ?? "")
    .sort(desc(day), desc(classCode))
    .page(pageReq)
    .select(RideDayRow(
      day: day,
      classCode: classCode,
      booked: count(if: event == "booked"),
      completed: count(if: event == "completed"),
      cancelled: count(if: event == "cancelled"),
      revenue: sum(amount, if: event == "completed"),
    ))

```

- **`[RideLine.events]`**: a row per event of every ride's line — booked, completed, cancelled — with the event's fields. The class is on each of them, so the report groups by it.
- **The day is the user's**: `at.dateIn(z)` with `z = callerZone`, the zone of the office's browser.
- **`@was(RideDay.Days)`**: the report used to be a counter's; the roles that held its permission keep the new one.
- `Export` is the same report as a `stream`, every day of a year, downloaded as XLSX from the screen.

## The booking funnel

[`rides.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/rides.rr#L252-L266):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L252
## The booking funnel of a period: the rides booked, given a driver and
## completed (the last 30 days by default)
@mcp("The booking funnel of a period: the rides booked, given a driver and completed (the last 30 days by default)")
query(Staff, admin) Funnel(period Period?, z zone = callerZone) list<StageRow>
  let p = period ?? Period(from: now.dateIn(z).addDays(-30), to: now.dateIn(z))
  return [RideLine.events]
    .where(committedAt >= p.from.at(time"00:00", z) && committedAt < p.to.addDays(1).at(time"00:00", z) && event in [
      "booked",
      "assigned",
      "completed",
    ])
    .group(stage: event)
    .sort(desc(countDistinct(id)))
    .limit(10)
    .select(StageRow(stage: stage, rides: countDistinct(id)))
```

`countDistinct(id)` counts each ride once per stage, whatever its events.

## The dashboard: a rollup

[`ride.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/ride.rr#L25-L30):

```rr from=pilot-model:src/contexts/Reporting/model/ride.rr#L25
## The completed rides of a day in Central Texas by class, summed as they
## come: the office's dashboard reads them at once
rollup RidesByDay from RideLine.completed
  group day at.dateIn(zone"America/Chicago"), classCode inClass
  rides count()
  revenue sum(amount)
```

The rollup's groups are kept as rides complete: `RideLine.Recent` reads the last two weeks at once, however long the history.

## The drivers

A driver's events carry what the reports read: the fare, how it was paid, the call sign, the name and the base. [`driver.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/driver.rr#L101-L111):

```rr from=pilot-model:src/contexts/Reporting/model/driver.rr#L101
event rode(
  at timestamp,
  fare decimal = 0,
  pay string = "",
  wasAhead bool = false,
  sign string = "",
  named string = "",
  atBase Base.Id? = none,
)
  rides = rides + 1
  lastRideAt = at
```

The new fields have defaults, which the rides before them read. `Driver.Days` is the legacy robot's report of a driver's day; `Utilization` sets the minutes on a job against the minutes on duty ([`driver.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/driver.rr#L221-L239)):

```rr from=pilot-model:src/contexts/Reporting/model/driver.rr#L221
## The drivers' utilization in a period (the last week by default): the
## minutes on a job over the minutes on duty, by driver
@mcp("The drivers' utilization in a period: the minutes on a job over the minutes on duty, by driver")
query(Staff, admin) Utilization(period Period?, pageReq PageRequest, z zone = callerZone) page<UtilizationRow>
  let p = period ?? Period(from: now.dateIn(z).addDays(-6), to: now.dateIn(z))
  return [Driver.events]
    .where(at != none && at >= p.from.at(time"00:00", z) && at < p.to.addDays(1).at(time"00:00", z) && event in [
      "freed",
      "dispatched",
    ])
    .group(callSign: sign ?? "", driverName: named ?? "")
    .sort(callSign)
    .page(pageReq)
    .select(UtilizationRow(
      callSign: callSign,
      driverName: driverName,
      busy: sum(minutes, if: event == "freed"),
      onDuty: sum(minutes, if: event == "dispatched"),
    ))
```

## The rides report: a projection

A row per ride with data of three contexts: the route and the rider from Booking, the driver and the base from Dispatch, the payment from Payments. Reporting keeps a `RideLine` per ride from their events, and the line writes the report's row, **whole**, whenever it changes:

[`rides.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/rides.rr#L143-L164):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L144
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

[`rides.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Reporting/model/rides.rr#L290-L314):

```rr from=pilot-model:src/contexts/Reporting/model/rides.rr#L291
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

A report over the events is a scan, which the analytics store is made for: PostgreSQL for a tenant's millions, ClickHouse for its billions. Counters kept by the facts were index lookups, but each new report was a new counter that started counting the day it was added. The price is the events: each carries what its reports will read, decided when it is designed.

## The tests

"Rides booked, completed and cancelled are counted by day and class", "Each day has its own rows", "A day is the user's: the same ride is on another day in Kiritimati than in Pago Pago", and the drivers: "A driver's day: rides by payment, fares, the commission and the earnings", "A work pass counts on the driver's day", "Minutes on duty count when the driver goes off duty", "Utilization: the minutes on a job and on duty".
