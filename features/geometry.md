# Geometry

**Where:** the native modules `H3` and `Earth` of [pilot-geo](https://github.com/reasonr-lang/pilot-geo), used by Dispatch.

Dispatch needs two things the language does not have: which hexagonal cell of the H3 grid a point is in, to find units near a pickup through an index, and the distance and bearing between two points on the Earth. Both are pure functions, so they are a native module: declared in ReasonR, their bodies in Go, linked into the pilot's engine.

## A unit reports its position

[`unit.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/unit.rr#L192-L200):

```rr from=pilot-model:src/contexts/Dispatch/model/unit.rr#L192
command(self) Locate(atLat float, atLon float)
  if atLat < -90.0 || atLat > 90.0 || atLon < -180.0 || atLon > 180.0
    badPosition()
    return
  let towards = heading
  if Earth.distanceKm(lat1: lat, lon1: lon, lat2: atLat, lon2: atLon) >= 0.01
    towards = Earth.bearing(lat1: lat, lon1: lon, lat2: atLat, lon2: atLon)
  located(atLat: atLat, atLon: atLon, at: now, here: H3.cell(lat: atLat, lon: atLon, res: 9), towards: towards)
  [job]?.unitAt(atLat: atLat, atLon: atLon)
```

- `H3.cell(…, res: 9)` puts the unit in a cell about 300 meters across; the field `cell H3.Cell?` is an index key, so "the units around a pickup" is `.where(cell in H3.ring(origin: around, k: rings))`, an ordinary `in` over an index.
- `Earth.bearing` turns the car on the rider's map; `Earth.distanceKm` ignores a jitter under ten meters.
- **`[job]?.unitAt(…)`** tells the unit's job where the car is, only if it has one.

## The job hears where its car is

[`job.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Dispatch/model/job.rr#L420-L433):

```rr from=pilot-model:src/contexts/Dispatch/model/job.rr#L420
command unitAt(atLat float, atLon float)
  let toPickup = Earth.distanceKm(lat1: atLat, lon1: atLon, lat2: pickupLat, lon2: pickupLon)
  if status == JobStatus.confirmed && !approached && toPickup <= 1.0
    approaching()
  if autoArrival
    if status == JobStatus.confirmed && toPickup <= 0.1
      arrived()
  if status == JobStatus.onBoard
    let km = float(0)
    let fromLat = lastLat
    let fromLon = lastLon
    if fromLat != none && fromLon != none
      km = Earth.distanceKm(lat1: fromLat, lon1: fromLon, lat2: atLat, lon2: atLon)
    drove(atLat: atLat, atLon: atLon, km: km)
```

About a kilometer from the pickup the rider hears the car is approaching; within a hundred meters the job arrives by itself (under a [feature flag](flag.md)); with the rider on board, the distance driven adds up position by position, and a ride driven well over its route goes to the office's review.

## Why this way

A native function is as checked as the standard library's: its declaration types every call, and the engine refuses to start without its body. The model stays free of trigonometry, and how the cells' index is built is the store's configuration (`plans`), not the model's.

## The tests

The model's tests run on a `reasonrd` built with pilot-geo (`make tools`): "About a kilometer from the pickup the rider hears the car is approaching", "A ride driven well over its route goes to the office's review". pilot-geo's own tests check the functions against known values.
