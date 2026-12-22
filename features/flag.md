# A feature flag

**Where:** `Dispatch.autoArrival`, declared in `src/contexts/Dispatch/model/job.rr`.

Drivers tap "Arrive" at the pickup. With the car's position known, the job can arrive by itself within a hundred meters. But a GPS that drifts could mark a job arrived early and start the rider's waiting fee, so the change ships switched off and rolls out to one company first.

[`job.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/job.rr#L83-L86):

```rr from=pilot-model:src/contexts/Dispatch/model/job.rr#L83
## The job arrives by itself when its unit is within 100 meters of the
## pickup, so the driver need not tap Arrive (Arrive stays for poor GPS).
## Rolled out to the tenant lonestar first, then to everyone
feature autoArrival(since: date"2026-12-08")
```

In `Job.unitAt` (see [geometry](geometry.md)), one condition reads it:

[`job.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/job.rr#L424-L426):

```rr from=pilot-model:src/contexts/Dispatch/model/job.rr#L424
if autoArrival
  if status == JobStatus.confirmed && toPickup <= 0.1
    arrived()
```

## The rollout

```sh
reasonrd feature on Dispatch.autoArrival --tenant lonestar --config engine.yaml --model src
reasonrd feature on Dispatch.autoArrival --all --config engine.yaml --model src
reasonrd feature off Dispatch.autoArrival --config engine.yaml --model src     # if drivers complain
```

No restart and no migration: the code under the flag is always in the program. Once it is on for everyone, `reasonr feature remove autoArrival` deletes the condition and the declaration, and the release that does it changes the tests that checked the old behavior.

## Why this way

A flag that ships off lets the change merge the day it is written. The language keeps it removable: one flag per condition, never in an event, and a tool that removes it.

## The tests

`@feature(autoArrival)` switches it on for "Within 100 meters of the pickup the job arrives by itself"; "Without the flag the driver arrives by the button only" checks the old behavior and was not changed by the flag's commit, which `reasonr impact` enforces.
