# Forgetting a rider

**Where:** the rider app's "Delete my account", the authentication module's `Auth.User`, and the reactions of Riders and Messaging.

A rider who deletes their account must be forgotten: their phone and name, the devices that got their pushes, everywhere they went. Their rides stay, as facts the company needs (fares, times, the driver's earnings), without the person.

The account is deleted at Keycloak, through the module, which forgets `Auth.User` and raises `Auth.User.forgotten`; a deletion made in Keycloak's console arrives as the same event. Each context that holds the rider's personal data reacts:

[`auth.acl.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Riders/acl/auth.acl.rr#L10-L12):

```rr from=pilot-model:src/contexts/Riders/acl/auth.acl.rr#L10
## The person deleted the account: the rider is forgotten
on Auth.User.forgotten
  [Rider.Id(id)]?.forgetRider()
```

[`rider.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Riders/model/rider.rr#L127-L131):

```rr from=pilot-model:src/contexts/Riders/model/rider.rr#L129
## The person deleted the account (Auth): the phone is forgotten here,
## in the rider's record and its history; the rides keep their facts
command forgetRider()
  forget(id)
  forgotten()
```

- **`forget(id)`** destroys the rider's key: the phone in the rider's record, in its events and in every row that held it reads as `none` at once, and the phone is free for a new account.
- **Messaging** reacts the same way to forget the rider's devices; **Booking's rides** keep their facts that are not sensitive.
- **`?.`**: a user who never signed up as a rider has nothing to forget here.

## Why this way

Crypto-shredding reaches the backups and the event store, which erasing rows never does. The model only marks whose data is what (`@sensitive`), and `reasonr sensitive` shows every place a rider's data goes, so nothing is missed when a context is added.

## The tests

"A rider deletes the account: it goes at the identity provider, the phone is forgotten here and in messages" checks it as a user would: the account goes through the module's `Identity` system, and the rider's phone reads empty in Riders and in Messaging.
