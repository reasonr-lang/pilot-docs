# Bounded contexts and ACLs

**Where:** the fourteen directories of `src/contexts/`, linked only by their `*.acl.rr` files.

The legacy system had one model of everything: a driver's table was read by dispatch, billing and the reports alike, so a change of a column broke all three. In Fareline each context owns its model, and another context's model is visible only in its own ACL. Dispatch knows a unit, not a driver's documents; Billing knows an account, not a vehicle.

## Copies of another context's records

Drivers works at the company's bases, which Organization owns. Instead of reading them, Drivers keeps its own copy, kept by its ACL's reactions to Organization's events:

[`organization.acl.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Drivers/acl/organization.acl.rr#L3-L27):

```rr from=pilot-model:src/contexts/Drivers/acl/organization.acl.rr#L3
acl Organization
  ## An employee acts as staff here
  actor Staff = Organization.Employee

  ## The staff member's permissions and scopes are the employee's
  query staffGrants(staff Staff.Id) RoleGrants
    let g = Organization.Employee.grants(actorId: Organization.Employee.Id(staff))
    return RoleGrants(permissions: g.permissions, scopes: g.scopes)

  ## The bases the employee's roles see, for the scopes by base
  query staffBases(staff Staff.Id) StaffBases
    let bases set<Base.Id> = []
    for b in Organization.Employee.reach(employeeId: Organization.Employee.Id(staff)).bases
      bases = bases.with(Base.Id(b))
    return StaffBases(bases: bases)

  ## The company's bases are known here
  on Organization.Base.opened
    [Base.Id(id)].record(baseName: baseName)

  on Organization.Base.changed
    [Base.Id(id)].record(baseName: baseName)

  on Organization.Base.archivedSet
    [Base.Id(id)].archive(flag: flag)
```

- **`actor Staff = Organization.Employee`**: an employee acts as Drivers' own `Staff`, with the same identifier. Every context the staff work in has such an actor, so each context's access speaks its own terms.
- **ACL queries** (`staffGrants`, `staffBases`) translate Organization's answers into Drivers' types. A scope calls them by name; a command never does.
- **Reactions** (`on Organization.Base.opened`) run in the unit of work that opened the base: the base and its copy commit together, and a failed copy cancels the opening.
- **Identifiers translate 1:1**, `Base.Id(id)`: a base has the same identifier in both contexts, which only an ACL may write.

## Why this way

A copy kept by events is cheap and always consistent in one process, and it means Drivers' queries and scopes never cross a border. If Drivers moved to its own process, the reactions would move to the effect stream, and `reasonr extract Drivers` lists what would then change.

## The tests

Tests see the whole project, so Drivers' tests open a base in Organization and work with its copy: "A driver is approved at a known base", "A driver works with a base of the company in use", "A driver moves to another base", "A driver's base picker offers the bases whose name matches".
