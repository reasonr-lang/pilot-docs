# Traits

**Where:** `src/traits/archivable.rr`, included by the reference data of several contexts: bases, regions and cities, vehicles and vehicle classes, phone lines and queues, promo codes and vouchers, out-of-area bands.

Reference data is never deleted in Fareline: old rides keep pointing at a class, old calls at a line. It is **archived**: kept, but no longer offered for new records. The same commands, events and errors appear in every context that has reference data, so they are a project trait:

[`archivable.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/traits/archivable.rr#L5-L39):

```rr from=pilot-model:src/traits/archivable.rr#L5
trait Archivable<Who>
  archived bool

  ## Stop offering it for new records
  @title("Archive")
  @mcp("Archives the record: old records keep pointing at it, new ones are no longer offered it. Restore undoes it.")
  command(Who, admin) Archive()
    if ![id]
      notFound()
      return
    if archived
      alreadyArchived()
      return
    archivedSet(flag: true)

  ## Offer it again
  @title("Restore")
  @mcp("Restores an archived record, so new records are offered it again.")
  command(Who, admin) Restore()
    if ![id]
      notFound()
      return
    if !archived
      notArchived()
      return
    archivedSet(flag: false)

  @title("Archived: {flag}")
  event archivedSet(flag bool)
    archived = flag

  @title("It is not found")
  error notFound
  @title("It is archived already")
  error alreadyArchived
  @title("It is not archived")
  error notArchived
```

- **`<Who>`** is the actor allowed besides `admin`: each context includes `Archivable<Staff>` with its own staff actor, so the trait's access speaks the context's terms.
- **The trait expands in the including type's context:** its errors and roles are that context's, and the schema, the API and the tests see an ordinary type.
- A type's own rule would override the trait's, as an extension's does.

## The tests

Each context tests its reference data's archive and restore once; the model's coverage counts a trait's member once, wherever a test touches a copy of it.
