# Announcements

**Where:** `Messaging.Announcement` (`src/contexts/Messaging/model/announcement.rr`).

The office tells the drivers of some bases something: a road closed, a new rule. Each driver must get it in their feed, in the app if on duty, as a push if not. That is one decision about many records, and a command changes one. So the announcement **fans out**:

[`announcement.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Messaging/model/announcement.rr#L63-L90):

```rr from=pilot-model:src/contexts/Messaging/model/announcement.rr#L64
command(Staff, admin) Publish(heading string, body string, forBases set<Base.Id>?, onlyPush bool?)
  prepare
    let names BaseNames = Base.namesOf(baseIds: forBases ?? [])
    let by Name = staffName(staff: me)
  if heading.trim() == ""
    titleRequired()
  if body.trim() == ""
    textRequired()
  if hasErrors
    return
  let audience set<Base.Id>? = none
  let picked = forBases ?? []
  if !picked.isEmpty
    audience = picked
  let justPush = onlyPush ?? false
  let r = fanout(
    over: Driver.audience(bases: audience),
    run: announce(announcementId: id, heading: heading.trim(), body: body.trim(), inFeed: !justPush),
  )
  published(
    heading: heading.trim(),
    body: body.trim(),
    forBases: picked,
    named: names.names,
    onlyPush: justPush,
    at: now,
    by: by.name,
    run: r,
```

- **`fanout(over: Driver.audience(bases: audience), run: announce(…))`**: after the announcement commits, the engine reads the query page by page and runs `announce` on each driver's record in its own unit of work, through a timer. A driver whose delivery fails does not stop the others, and a crash resumes.
- **`let r = …`** keeps the run's identifier, so the progress reaches the announcement:

[`announcement.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Messaging/model/announcement.rr#L108-L110):

```rr from=pilot-model:src/contexts/Messaging/model/announcement.rr#L111
command fanoutProgress(fanoutId Fanout.Id, done int, failed int)
  if fanoutId == deliveryRun
    progressed(count: done)
```

- **Withdrawing** is a fan-out too, over the feed items of the announcement.

## Why this way

There are no bulk updates in ReasonR: each driver's feed changes by its own rules, in its own unit of work. A thousand drivers are a thousand small units the engine runs in parallel, not one transaction that locks them all.

## The tests

In tests a fan-out runs when the clock moves: "An announcement reaches the drivers: in the app on duty, by push off duty", "An announcement for a base reaches its drivers only", "A withdrawn announcement leaves the feeds".
