# The dispatch robot

**Where:** the external system `Matching` (`src/contexts/Dispatch/model/matching.rr`), its fake in `acl/matching.fake.rr`, and its implementation in `pilot-integrations`, a Go port of the legacy robot.

The robot decides which unit gets a job: the free units of the class around the pickup, with a fresh position, by the time to the pickup over the roads, not too far, in time for their next ride ahead, then the one free longest. That is an algorithm over roads and times, not a business rule, so it lives outside the model:

[`matching.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/matching.rr#L10-L20):

```rr from=pilot-model:src/contexts/Dispatch/model/matching.rr#L10
external(matching) Matching
  request findDriver(
    jobId Job.Id,
    near H3.Cell?,
    lat float,
    lon float,
    rideSeconds int,
    inClass string,
    exclude set<Unit.Id>,
  )
  request findJob(unitId Unit.Id, near H3.Cell, lat float, lon float, inClass string)
```

- **Requests, not calls.** A job sends `findDriver` after its unit of work commits and waits for nothing; the robot answers with `Job.DriverFound(unitId)` or `NoDriverFound`, public commands of the role `matching`. The job's `searching` timeout asks again every minute if no answer comes.
- **The robot reads the model through queries**, with the role `matching`, the way any client does:

[`unit.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/unit.rr#L400-L405):

```rr from=pilot-model:src/contexts/Dispatch/model/unit.rr#L400
query(matching) Candidates(around H3.Cell, rings int, inClass string) list<Candidate>
  let near = H3.ring(origin: around, k: min(rings, 20))
  return [Unit]
    .where(state == UnitState.available && vehicleClass == inClass && cell in near && locatedAt >= now - 5m)
    .limit(20)
    .select(Candidate(unitId: id, lat: lat, lon: lon, freeSince: freeSince, upcomingAt: upcomingAt))
```

A search through an index of cells (`H3.ring`, see [geometry](geometry.md)), bounded at 20 rows, with a position fresher than five minutes.

- **The model keeps the last word.** The robot proposes; `Job.DriverFound` checks the state (`@when(searching)`), and a unit no longer free or already offered another job is refused, so the robot tries the next.

## Why this way

The legacy robot was in the same process as everything else and read the database directly. As an external system it is replaceable (a better algorithm, a vendor's), testable alone against stubs, and its load is not the model's. Its fake lets every model test run without it: the fake offers the units a test sets up, in order.

## The tests

The model's tests check what the robot sees ("The robot sees the units on duty of the class around a pickup", "…does not see a unit whose position is old") and what the model does with its answers. The integration service's tests check the robot's choices on stubs of the engine and the road network, and its demo "A day of rides" lets the robot assign every one of twelve rides to six drivers.
