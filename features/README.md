# The features

The language as Fareline uses it. Each page: where the feature is in the pilot, its code, why the pilot does it this way, what the tests check.

## The model's shape

1. [Bounded contexts and ACLs](contexts.md): fourteen contexts, copies of another's records, identities across them.
2. [The job's life cycle](job.md): a state machine with timeouts, offers as inner entities.
3. [The call center](calls.md): a call as a machine, the PBX as an external system.
4. [Traits](traits.md): reference data archived, not deleted.

## The outside world

5. [The dispatch robot](robot.md): an integration that reads the model's queries and answers with commands.
6. [Geometry](geometry.md): H3 cells and Earth distances as native modules.
7. [Payments](payments.md): Stripe holds, captures and refunds, with timers as deadlines.
8. [Reading before deciding](prepare.md): a work booking's `prepare`, and the races `meanwhile` tests.

## People and companies

9. [Staff, roles and bases](access.md): configurable roles, scopes by base, a staff actor in every context.
10. [Sign-in](sign-in.md): a realm per company, phones, service accounts, agents.
11. [Forgetting a rider](forget.md): an account deleted in Keycloak forgets the rider everywhere.
12. [A company's own rules](extension.md): Lone Star Cabs as an extension.

## Over many records

13. [Reports](reports.md): counters kept as facts happen, a projection joining three contexts.
14. [Announcements](announcements.md): a fan-out to every driver of some bases.

## Change and contract

15. [A feature flag](flag.md): automatic arrival, rolled out to one company first.
16. [The business API](api.md): the published contract for travel systems, a renamed parameter, a deprecated method.

## The interface and the tests

17. [Apps and primitives](interface.md): four apps, primitives of the pilot's own, two design systems, German.
18. [Tests, demos and load](tests.md): coverage of everything, the demo company, the load tests.
