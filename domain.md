# The domain

A **taxi company** runs cars in a few cities, from a few **bases**. Its **drivers** apply, pass a review of their license, ID and vehicle, and go **on duty** in a **unit** (a driver with a vehicle of a class: economy, comfort, van). **Riders** book rides in the rider app, a **business account's** members book work rides in the business portal, and **operators** in the call center book for those who phone.

A booked **ride** becomes a **job** for dispatch. The **dispatch robot** finds the nearest free unit of the class and **offers** it the job; the driver has 31 seconds to take it, else the robot offers the next. A **dispatcher** may assign a unit by hand, and its driver confirms. The driver drives to the pickup, the rider gets in, the ride ends, and the fare is paid: in cash, by a card held when the ride was booked and captured when it ends, or by the business account.

Around it:

- **Pricing:** rate cards per class with extras, out-of-area bands on the map, surcharges, surges and their cap.
- **Riders:** reward points, vouchers, promo codes.
- **Billing:** the drivers' ledger. Each approved driver has an account with a balance and a limit below which they may not work; a completed ride takes the commission off it; work passes replace the commission for their hours; fines and bonuses; cash desks at the bases.
- **The call center:** phone lines, an IVR that knows the caller's ride (a rider may cancel a ride with no driver by pressing keys), queues, agents with softphones in the browser.
- **Messaging:** announcements to the drivers of some bases, drivers' chats with the office and SOS, pushes, texts and emails to riders and business accounts.
- **Reports:** rides and revenue by day and class, a driver's day, new drivers, the rides report.
- **Staff:** employees invited by email, with roles an administrator composes from the model's permissions, and scopes that limit them to their bases.

**Tenants are taxi companies.** Each has its own data, its own identity realm and its own staff; Fareline in Austin is the demo company. One company, **Lone Star Cabs**, has rules of its own: a long ride's miles past the fifteenth cost half, and no cash ride over $100.

| Context | What it holds |
|---|---|
| `Organization` | the company, its bases, its staff and their roles |
| `Geo` | regions with their time zones, cities, the map services |
| `Fleet` | vehicle classes, vehicles and their review |
| `Drivers` | drivers, their applications, documents, review, suspension |
| `Dispatch` | units and their positions, jobs, offers, the robot |
| `Booking`, `Pricing` | rides as riders and operators book them; rate cards and fares |
| `Riders`, `Corporate`, `Payments` | riders and their rewards; business accounts and members; cards, holds, captures, refunds, top-ups |
| `Billing` | the drivers' ledger, passes, cash desks |
| `Reporting` | the counters and the reports |
| `Telephony` | the call center over the PBX |
| `Messaging` | announcements, chats, pushes, texts, emails |

The apps are `Office` (the call center's and dispatchers' desk, and the administration), `Driver`, `Rider` and `Business`.
