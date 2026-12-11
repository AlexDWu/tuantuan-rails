---
status: accepted
---

# Sign in with a one-time code sent by SMS

Customers mostly arrive from a link shared in WeChat (later, Facebook) and open it in that app's built-in browser. Email magic links break there: the link opens in a different browser, so the person ends up signed in somewhere they didn't start. A code typed into the page that's already open works in any browser, and the first Hauler's Customers reach her by phone and WeChat more reliably than by email. So people sign in by entering their phone number and a one-time code we text them, and sessions last a long time so they rarely repeat it. The code is sent through a hosted verification service (Twilio Verify to start), which doesn't require US A2P 10DLC registration.

## Considered Options

- **WeChat sign-in**: needs a verified WeChat Open Platform account, which is built around mainland-China businesses. Inside WeChat's browser it also needs a verified Official Account. Not feasible for us now.
- **Email magic link**: free, but breaks in in-app browsers (see above).
- **Email one-time code**: works in in-app browsers, but this Hauler's Customers don't rely on email.
- **No sign-in (name + phone, remembered by cookie)**: least friction, but anyone who knows a Customer's phone number could act as them.

## Consequences

- Each successful sign-in costs about $0.05 plus the per-text fee, and failed sends are still charged. Long sessions and rate limits on code requests keep the cost down and help against SMS-pumping fraud.
- Using a verification service covers sign-in codes only. Texting Customers anything else, such as new-Haul alerts or announcements, needs its own A2P 10DLC registration or a toll-free number. That is a separate decision.
- A phone number is how we recognise a person. Sign-in methods are stored as separate identities linked to one person, so Facebook or WeChat sign-in can be added later without restructuring.
