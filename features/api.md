# The business API

**Where:** `src/api/` of pilot-model, and the work booking of `Booking.Ride` (`src/contexts/Booking/model/request.rr`).

Business accounts book work rides in the business portal, and the larger ones from their travel systems. Those systems need an API that does not change with every release of the model. So the work booking is **published**:

```json
{
  "version": 1,
  "publish": [
    "Booking.Ride.RequestForWork",
    "Booking.Ride.WorkQuote",
    "Booking.Ride.WorkRide",
    "Booking.Ride.WorkRideStatus",
    "Booking.Ride.WorkRides"
  ],
  "deprecate": [
    { "method": "Booking.Ride.WorkRide", "sunset": "2027-06-01" }
  ]
}
```

- **Only these methods** are on the production API; every other public method is for the apps.
- **The version 2026-12-08** is a snapshot in `api/versions/2026-12-08.json`. A travel system names it with `Reasonr-Version: 2026-12-08`.
- **A renamed parameter keeps its old name** for that version's clients:

[`request.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Booking/model/request.rr#L126-L132):

```rr from=pilot-model:src/contexts/Booking/model/request.rr#L126
command(Member) RequestForWork(
  pickupAddress string,
  dropoffAddress string,
  vehicleClass string,
  rideExtras set<Extra>?,
  pickupTime timestamp?,
  @freetext @was(note) noteForDriver string?,
```

A client of 2026-12-08 sends `note`; the model calls it `noteForDriver`.

- **`WorkRide` is deprecated** until 2027-06-01, replaced by `WorkRideStatus`: its answers carry `Deprecation` and `Sunset` headers, and after the date the model may drop it.

## Why this way

The contract is a file in the repository, so an API change is a diff a reviewer sees, and `reasonr check` compares the model with every released version on every change: a removed field or a new required parameter fails before any client notices.

## The tests

The work booking's acceptance tests are the API's tests too (`--driver api`); `reasonr api openapi --version 2026-12-08` prints the description the travel systems' developers get.
