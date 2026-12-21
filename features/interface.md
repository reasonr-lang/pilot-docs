# Apps and primitives

**Where:** `src/apps/` (the five apps), the screens in each context's `screens/`, the pilot's own primitives in `primitives/` folders, and their implementations in [pilot-ui](https://github.com/reasonr-lang/pilot-ui).

| App | Who | What |
|---|---|---|
| `Office` | staff | the agent's desk with the softphone, dispatch's board and map, drivers and their review, the fleet, rates, riders, payments, business accounts, the call center, messages, billing, reports, the company and its staff |
| `Driver` | drivers | the profile and documents, going on duty, offers, the current job step by step, earnings, the balance and top-ups, messages, SOS |
| `Rider` | riders | booking on a map with the fare of each class, the ride followed live, cards, places, notifications |
| `Business` | members | work rides within a member's limit, the account's members |
| `Partner` | partners who own vehicles | claiming their owner with the office's code, then their vehicles: the owner is the user by the field `account` (`actor Owner = Auth.User by account`), so the screens read it by its own queries |

Rider and Driver are apps for phones too (`@platforms(web, mobile)`): the same screens the engine serves, drawn on Android and iOS by the mobile runtime and pilot-ui's catalog for phones (the map and the ride sheet, the driver's position reported in the background on a shift); every pilot test runs through them on an emulator and a simulator (`--driver mobile`).

## An app

[`app.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/apps/Rider/app.rr#L6-L18):

```rr from=pilot-model:src/apps/Rider/app.rr#L6
@title("Fareline") @language(en) @platforms(web, mobile)
app(Auth.User, Riders.Rider) Rider
  default(set<Booking.Extra>, MultiSelect)
  Menu
    RiderHome
    RiderActivity
    MenuGroup(label: "Account")
      RiderAccount
      RiderCards
      RiderPlaces
      RiderNotifications
      RiderCall
      MyAccount
```

`app(Auth.User, Riders.Rider)`: the signed-in user acts as the rider, so `me` targets the rider's commands and the module's account screen (`MyAccount`) alike.

## Primitives of the pilot's own

The rider app is a map with a sheet, as riders know from the big ride apps. That is not a table or a form, so Booking declares its own primitives, and pilot-ui implements them:

[`ride.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Booking/primitives/ride.rr#L9-L11):

```rr from=pilot-model:src/contexts/Booking/primitives/ride.rr#L9
primitive RideMap(live bool = false)
  binds(Trip)
  part Actions
```

- **A context's own primitive** names its types (`binds(Trip)`), so its implementation gets Booking's `Trip` as typed props from `reasonr build --ui-types`.
- **Until it is implemented** the automatic interface draws a card in its place, so the model's tests and screens never wait for the UI.
- Shared ones (`Money`, `PointInput`, `DevicePushToken`) live in `src/primitives/`; Payments has its `CardForm` for Stripe, Telephony its `Softphone`.

## Two design systems

pilot-ui has two catalogs: `antd` for the Office, Driver, Business and Partner apps, and `theya` for the Rider app, another design system with its own shell and sign-in screen. The model does not know: an app's catalog is the UI build's setting.

## German

Every context's `i18n/texts.de.rr` and every app's `texts.de.rr` translate the model's names and messages; the user or the browser picks the language. The compiler warns about an English text with no German one.

## Acting as a user

An administrator opens any app as one of its users from the office (`OpenAs`), through the engine's impersonation: a support person sees exactly what the rider sees.

## The tests

Every place of every app is reached by a test through the web driver: `--coverage ui` lists none missing. The primitives' implementations have their own tests in pilot-ui (`reasonr-ui test`).
