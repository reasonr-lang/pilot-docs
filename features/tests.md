# Tests, demos and load

**Where:** each context's `tests/`, `demo/` and `perf/` folders.

## Everything covered

```sh
reasonrd test --driver memory,api,web --coverage ui,transitions,model src
```

Every public command and query is called by a test, every event raised, every expected error provoked, every transition and timeout of every machine made, every place of every app reached in a browser; the coverage lists are empty. The same tests run in memory in seconds, through the HTTP API, and through the apps; with the extension, every base test runs again for Lone Star Cabs.

The tests read as the business's rules, and `-v` prints each step by its command's `@title` and its caller, as people would say it. An error that guards an invariant no public path breaks is `@invariant`, and none is asked of a test.

## The demo company

`demo "Fareline in Austin"` fills a tenant with a company that looks real: 200 drivers with their vehicles at three bases, 120 riders, a day of 150 rides in every state, the company's settings, staff, billing, the call center and messages, all through public commands, so the data is as consistent as production's. `demo "A day of rides"` gives the dispatch robot six drivers and twelve rides to assign.

```sh
reasonrd demo load "Fareline in Austin" --tenant demo --config engine.yaml src
```

`reasonrd test` runs every demo, so the showcase never breaks unnoticed.

## Load

The `*.perf.rr` tests are the pilot's peaks: a thousand units reporting their positions, the robot's search of the nearest units, the evening peak of bookings and calls.

```sh
reasonrd perf load --rate 200/s --duration 1m --ramp 10s src
```

pilot-platform adds the live board's load: a hundred dispatchers' boards while rides are booked five a second.

## Manual runs

Before a release, people accept it on the same tests: `reasonrd test --driver manual --ui <pilot-ui build>` serves a checklist where a tester picks any test and clicks its steps through the real apps, with notes for the report.
