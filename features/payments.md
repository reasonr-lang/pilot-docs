# Payments

**Where:** `src/contexts/Payments/`: riders' and drivers' cards, a ride's payment, drivers' top-ups, and Stripe as the external system `Stripe`.

A rider pays a card ride the way taxis do: when the ride is booked, the fare is **held** on the card; when it ends, the hold is **captured**; when it is cancelled, the hold is **released**; the office may **refund** part of it later. A driver tops their balance up by card, a charge captured at once. Every step talks to Stripe, which may be slow, decline, or not answer at all.

## Stripe as an external system

[`stripe.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Payments/model/stripe.rr#L11-L26):

```rr from=pilot-model:src/contexts/Payments/model/stripe.rr#L11
external(stripe) Stripe
  ## Attach a payment method made by the card form to the rider's customer,
  ## creating the customer if the rider has none
  request attachCard(cardId Card.Id, customer string, riderId Rider.Id?, driverId Driver.Id?, paymentMethod string)
  ## Charge a card at once: a driver's top-up, a payment intent confirmed
  ## and captured
  request charge(topUpId TopUp.Id, customer string, paymentMethod string, cents int, timeout Timer.Id)
  ## Hold an amount on a card: a payment intent confirmed with a manual
  ## capture
  request authorize(paymentId Payment.Id, customer string, paymentMethod string, cents int, timeout Timer.Id)
  ## Capture an authorized intent, up to its amount
  request capture(paymentId Payment.Id, intent string, cents int)
  ## Release an authorization
  request cancel(paymentId Payment.Id, intent string)
  ## Give an amount of a captured payment back
  request refund(paymentId Payment.Id, intent string, cents int)
```

- **Each request has its answer as a command of the role `stripe`:** `Payment.Authorized` or `Declined`, `Captured` or `CaptureFailed`, `Refunded`; the integration service turns Stripe's results into them.
- **`timeout Timer.Id`** on `authorize` and `charge`: the payment sets a timer (two minutes), passes it to the request, and the timer's command is what "Stripe did not answer" means for a ride. The engine stops retrying the request once the timer fired or the answer cancelled it.
- **Idempotency is the engine's.** Each request carries its idempotency key, which the service passes to Stripe as `Idempotency-Key`, so a request sent twice charges once.

## Why this way

A payment cannot be part of a unit of work: money must not move for a booking that did not commit, and a booking must not wait on a bank. Requests after commit and answers as commands give exactly that, and the payment's state machine (`authorizing`, `authorized`, `capturing`, `captured`, `refunded`, with `declined`, `failed` and `cancelled`) says what each answer means.

## The tests

The model's tests run on the fake of `Stripe` (`acl/stripe.fake.rr`), which declines Stripe's test card `pm_card_chargeDeclined` as Stripe does: a rider saves a card, books by card, the fare is held, cancelling releases it. The integration service's tests run the same flow against `stripe-mock` and, with a key, against an account's test mode. A card that pays rides is always active, an invariant no public path breaks, so its guarding error is `@invariant` and no test is asked of it.
