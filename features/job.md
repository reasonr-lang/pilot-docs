# The job's life cycle

**Where:** `Dispatch.Job` (`src/contexts/Dispatch/model/job.rr`) and its offers, `Dispatch.Job.Offer`.

A job is a booked ride as dispatch sees it, and its life is the heart of the system: a ride for now looks for a unit at once, one booked ahead waits until twenty minutes before the pickup; the robot offers it to units, each with 31 seconds; a dispatcher may assign a unit, whose driver must confirm; the driver arrives, the rider gets in, the ride ends. The legacy system kept this as a status column and checks scattered through its services. Fareline declares it.

## The machine

[`job.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/job.rr#L140-L158):

```rr from=pilot-model:src/contexts/Dispatch/model/job.rr#L140
machine(status, [
  scheduled: [searching, assigned, cancelled],
  searching: [offered, assigned, cancelled],
  offered: [searching, confirmed, assigned, cancelled],
  assigned: [searching, confirmed, cancelled],
  confirmed: [arrived, cancelled],
  arrived: [onBoard, cancelled],
  onBoard: [completed],
])
group(waiting, [scheduled, searching, offered, assigned])
timeout(scheduled, at: pickupAt - 20m, go: searching)
timeout(searching, every: 1m, run: match())
timeout(assigned, at: remindAt, run: remind())
timeout(assigned, at: confirmBy, run: unconfirmed())
timeout(waiting, at: expectedAt, run: late())
timeout(confirmed, at: arriveBy, run: late())

on enter(searching)
  match()
```

- **The map** is the diagram the dispatchers drew: from `offered` the job may go back to `searching` (the unit declined or let the offer lapse), on to `confirmed` (it took it) or `assigned` (a dispatcher chose another).
- **`group(waiting, …)`** names the states before a unit has the job, so one timeout covers them all.
- **The timeouts own their timers.** `timeout(scheduled, at: pickupAt - 20m, go: searching)` moves a ride ahead into the search twenty minutes before its pickup; `timeout(searching, every: 1m, run: match())` asks the robot again every minute while nobody takes it; `remindAt` and `confirmBy` remind an assigned unit and take the job back unconfirmed; `late()` marks a job overdue. Entering or leaving a state sets or cancels them, so the model keeps no timer identifiers by hand.
- **`on enter(searching)`** asks the robot as soon as a job starts searching, whichever command put it there.
- **`@when`** guards the commands: `@when(offered)` on the unit's answer, `@when(onBoard)` on completing. Called in another state, a command is the error `wrongState`, and the driver app hides its button.

## Offers as inner entities

Every unit the robot offers a job to is an offer, with its own unit, its own deadline and its own outcome:

[`job.offer.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/job.offer.rr#L17-L42):

```rr from=pilot-model:src/contexts/Dispatch/model/job.offer.rr#L17
entity Job.Offer
  id sequence
  unit Unit.Id?
  until timestamp
  ## The robot's round the offer was made in: a new round forgives a lapse
  round int
  outcome OfferOutcome

  command open(to Unit.Id, by timestamp, inRound int)
    opened(to: to, by: by, inRound: inRound)

  command close(result OfferOutcome)
    if outcome != OfferOutcome.pending
      return
    closed(result: result)

  @title("Offered to a unit until {by}")
  event opened(to Unit.Id, by timestamp, inRound int)
    unit = to
    until = by
    round = inRound
    outcome = OfferOutcome.pending

  @title("The offer is {result}")
  event closed(result OfferOutcome)
    outcome = result
```

An offer is part of the job: stored in its document, reached only by it, committed with it. So when a unit takes another job, its open offer closes in the same unit of work, and the robot never offers a job to a unit that declined it: the job reads its own offers, with no search across records.

## The tests

`reasonrd test --coverage transitions` lists every transition and timeout no test makes, and the pilot's list is empty. The tests read as the dispatchers' rules: "A ride cancelled during an offer takes the offer back", "A ride ahead is cancelled before its time", "A cancelled ride frees its unit". `reasonr states Job` draws the machine for the people who own it.
