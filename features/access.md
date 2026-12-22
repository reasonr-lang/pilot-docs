# Staff, roles and bases

**Where:** `Organization` (employees and their roles), and in every context the staff work in, a `Staff` actor and its scopes.

A taxi company's staff are not one role: an operator books rides, a dispatcher moves units, a billing clerk works the cash desk, a base's manager sees only their base's drivers. Every company composes these differently, and changes them without asking a developer. So in Fareline an employee's permissions are **data**: roles an administrator composes from the model's permissions, with the bases each reaches.

## Configurable roles

[`employee.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Organization/model/employee.rr#L28-L37):

```rr from=pilot-model:src/contexts/Organization/model/employee.rr#L28
@configurable
actor Employee
  id uuid
  @sensitive name string?
  @sensitive email string?
  @sensitive phone string?
  base Base.Id?
  status EmployeeStatus
  joinedAt timestamp?
  roles set<Role.Id>
```

The roles are `aggregate Role(std.Role<admin>)`: the standard trait gives a role its name, its permissions and its scopes, with the commands to define and change them. An administrator picks permissions from a tree of the model's public methods (`PermissionTree`) and the scopes a role grants.

## Scopes by base

[`scopes.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Drivers/model/scopes.rr#L6-L12):

```rr from=pilot-model:src/contexts/Drivers/model/scopes.rr#L6
scope AllDrivers(me Staff) Driver
  return true

## Drivers of the bases the staff member's roles see
scope BaseDrivers(me Staff) Driver
  let s = staffBases(staff: me)
  return base in s.bases
```

A role grants `Drivers.AllDrivers` or `Drivers.BaseDrivers`. With the second, every search of drivers by that employee gets `base in s.bases`, a driver of another base reads as `none`, and a command on one is `forbidden`. The bases come from Organization through Drivers' [ACL query](contexts.md) `staffBases`. Fleet has the same pair for vehicles.

## A staff actor in every context

Each context's ACL of Organization says `actor Staff = Organization.Employee` and answers its grants, so a context's access speaks its own terms (`command(Staff, admin)`) while the roles live in one place.

## Why this way

A role is a company's decision, not the developers'. Permissions generated from the model cannot name a method that does not exist, and the API contract keeps them, so a removed one is caught. A scope is a filter the database runs, so a base's manager costs no extra reads.

## The tests

The tests compose roles as an administrator would, in `given`, and check what the staff see: "A role by base sees the drivers of its bases", "A role by base does not act on another base's driver", "A role with every base's drivers sees them all". The pilot writes no tests of access lists: the access is declared on each method, and the tests check the scopes and the roles' composition.
