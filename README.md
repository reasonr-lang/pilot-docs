# Fareline: ReasonR on a real system

**Fareline** is a taxi company's dispatch service written in ReasonR: the call center, the dispatchers and their robot, the drivers' app, the riders' app, the business portal, billing and reports, for one taxi company per tenant. It replaced a legacy system of the same company, rewritten from its commands, entities and queries into fourteen bounded contexts.

This documentation is for an engineer who wants to see the language on a real system. It tells the domain briefly and the language's features in depth: each page shows where a feature lives in the pilot, its code (linked to the line in [pilot-model](https://github.com/reasonr-lang/pilot-model)), why the pilot uses it this way, and what its tests check. The language itself is the framework's documentation, `reasonr-docs`.

1. [The domain](domain.md): a taxi company, its people and its rides, briefly.
2. [The features](features/README.md): the language as the pilot uses it, a page per feature.
3. [Building and running it](building.md): the four repositories, the releases, the tests and the manual runs.
4. The instructions for the pilot's people, made from its lessons: each with its steps' screenshots and a voiced video with subtitles, [in English](instructions/README.en.md) and [in German](instructions/README.de.md). `make instructions` makes them again from the model's tests (CI does every week), so they never lag behind the system.

The code shown is the release in the [Makefile](Makefile) (`MODEL`), and `make check` keeps every excerpt true to it.
