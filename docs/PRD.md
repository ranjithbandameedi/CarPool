# CarPool Platform — Product Requirements Document

Version: 0.1
Status: Initial requirements baseline
Project name: CarPool (temporary)
Initial market: Telangana, India
Platform: Android first; iOS later

## 1. Product Vision

Build a trusted, premium-quality intercity ride-sharing platform connecting people travelling in the same direction.

The product should prioritise trust, transparent pricing, convenience, safety and a polished user experience.

## 2. User Roles

### Host
A verified vehicle owner or authorised driver who publishes and operates rides.

### Guest
A passenger who searches for rides, selects a seat and books a journey.

### Admin
An authorised platform operator who manages verification, users, rides, payments, disputes and platform settings.

An account may have Host and Guest profiles, but only one active role at a time.

A Host cannot switch to Guest while they have an active ride with one or more Guests. Switching becomes possible after relevant rides and unresolved booking, refund or dispute processes are settled.

## 3. Host Onboarding and Verification

Collect and verify, as legally appropriate:
- Profile photograph
- Driving licence
- Identity verification
- Vehicle registration certificate
- Vehicle details and seating configuration
- Insurance
- Pollution Under Control certificate
- Other legally required permits and documents

Required expired documents must prevent publishing new rides.

Identity documents must be protected, access-controlled and retained only as necessary. Use lawful verification mechanisms.

## 4. Guest Onboarding

- Verified mobile number
- Profile information and photograph
- Appropriate identity verification where required
- Emergency contact details
- Booking and journey history
- Ratings and reviews

## 5. Ride Publishing

Host can specify:
- Starting point and destination
- Intermediate stops
- Pickup and drop locations
- Travel date and departure time
- Vehicle
- Available seats
- Price per seat

The platform must display transparent pricing and apply any legally permissible pricing limits.

## 6. Ride Discovery

Guests can:
- Search by origin, destination and date
- View available rides on a map and list
- Review Host and vehicle information
- Compare departure times, pickup points and prices
- View available seats
- Inspect ratings and trust indicators

## 7. Seat Selection and Booking

- Display a visual vehicle seating layout.
- Allow Guests to select available seats.
- Support configurable premium and standard seat categories.
- Show the complete fare before payment.
- Prevent simultaneous bookings of the same seat.
- Generate a unique booking reference.
- Confirm a booking only after successful payment verification.

Seat layout must match the actual vehicle configuration and legal passenger capacity.

## 8. Payments and Settlements

- Guest pays the full booking amount before confirmation.
- Payment status must be verified by trusted backend processes and provider webhooks.
- Host funds become eligible for settlement only after successful journey completion.
- Platform commission is deducted according to configured rules.
- Maintain an auditable transaction ledger.
- Support refunds, failed payments, duplicate webhook protection and reconciliation.

Illustrative example only:
Fare: Rs. 1,000
Illustrative commission: 10%
Illustrative Host amount: Rs. 900

Commission percentage and settlement rules: TBD.

Do not treat an internal wallet ledger as permission to operate an unlicensed stored-value wallet. Use a compliant payment and marketplace settlement provider.

## 9. Journey Lifecycle and Confirmations

Before the journey:
- Guest confirms Host, vehicle, pickup, drop and readiness.

During the journey:
- Host starts the journey.
- Location tracking operates only for the active journey.
- Guest can share a secure live tracking link with trusted contacts.

After the journey:
- Guest confirms arrival and journey completion.
- Guest can report a problem instead.
- Host cannot confirm completion on behalf of the Guest.
- Successful completion makes Host settlement eligible.
- No-response cases enter a defined pending-verification process.
- Disputes pause settlement until resolution under a defined policy.

## 10. Location and Safety

- Request appropriate location permissions.
- Track location only during an active journey.
- Display journey progress and estimated arrival where available.
- Handle GPS loss, connectivity problems and battery restrictions.
- Detect significant route deviations where technically reliable.
- Provide an emergency/SOS workflow.
- Allow secure, expiring journey-sharing links.
- Never claim that GPS guarantees passenger safety.

## 11. Cancellation Rules

Initial proposed rules:
- Host cancellation: full Guest refund.
- Offer alternative verified Hosts; Guest chooses whether to book an alternative.
- Five Host cancellations may trigger account restriction or blocking.
- Guest cancellation after payment: proposed 50% refund.

Policies still requiring definition:
- Cancellation timing windows
- Rolling period or lifetime cancellation count
- Emergency exceptions and appeals
- No-show handling
- Breakdown and replacement rides
- Refund timelines
- Dispute escalation and resolution

All policies require legal and consumer-protection review before launch.

## 12. Communication and Trust

- Booking-linked chat
- Masked contact details where supported
- Push and relevant transactional notifications
- Ratings and reviews for both roles
- Report and block functionality
- Booking receipts and journey history
- Support and grievance escalation

## 13. Main Application Navigation

Proposed unified Android application:
- Home
- Chats
- Wallet
- Account

Home content changes according to the active Host or Guest role.

Role switching must respect active ride and unresolved transaction restrictions.

## 14. Admin Platform

Admin capabilities:
- User and profile management
- Host and vehicle verification
- Document expiry monitoring
- Ride and booking management
- Payment and settlement monitoring
- Commission configuration
- Refunds and disputes
- Incident and support management
- Account restrictions and appeals
- Audit logs and operational reporting

Use role-based access control and audit sensitive actions.

## 15. UI/UX Requirements

The experience must be premium, modern and consistent.

Design principles:
- Map-centric ride discovery
- Clear typography and visual hierarchy
- Consistent colours and reusable components
- Smooth, purposeful animations
- Accessible controls and readable contrast
- Responsive layouts
- Loading, empty, offline and error states
- Clear confirmation before important actions

Use leading mobility and travel applications as quality references without copying their branding or protected designs.

## 16. Technology Direction

Proposed stack:
- Flutter and Dart for Android-first application development
- PostgreSQL and Supabase for backend foundation
- Secure server-side business logic
- GitHub for source control
- Cloud development and builds where useful
- Maps provider to be selected after cost and coverage evaluation
- Push notification provider to be selected during implementation
- Marketplace payment provider subject to eligibility and legal review
- Web-based Admin application

Final architecture and provider choices require review before implementation.

## 17. Security and Reliability

- Backend is the source of truth for payments, bookings and seat availability.
- Enforce database constraints and transactional booking operations.
- Apply authentication and role-based authorisation.
- Protect personal data and identity documents.
- Keep secrets out of source control.
- Maintain audit logs.
- Prevent duplicate payments and webhook processing.
- Implement backups, monitoring and recovery procedures.

## 18. Legal and Regulatory Gate

Before commercial operation, obtain specialist advice on:
- Motor Vehicle Aggregator Guidelines 2025
- Telangana state licensing and policy requirements
- Whether the proposed model qualifies as an aggregator or lawful cost-sharing
- Vehicle permits, insurance and driver requirements
- Fare and commission restrictions
- Consumer protection and refund policies
- Privacy and data protection
- Payment and settlement compliance

Software development may proceed while legal feasibility is assessed. Paid commercial operations must not begin until the necessary legal and regulatory approvals are confirmed.

## 19. Launch Strategy

- Android first
- Controlled pilot
- Initial geographic focus: Telangana
- Test with a limited group of verified users
- Monitor safety, booking reliability and customer support
- Expand only after pilot results and compliance review
- iOS and wider geographic expansion later

## 20. Open Decisions (TBD)

- Final product and brand name
- Final legal operating model
- Host eligibility and vehicle categories
- Commission percentage
- Pricing and cost-sharing rules
- Cancellation windows and refund allocation
- Identity verification provider
- Maps provider
- Payment and settlement provider
- SMS and notification providers
- Language rollout
- Production hosting and operating budget

## 21. Development Acceptance Rule

Every stage follows:
1. Define requirements.
2. Agree architecture and design.
3. Implement.
4. Test.
5. Fix issues.
6. Review changes.
7. Commit to GitHub.
8. Mark the stage complete.

No feature is considered complete merely because its screen looks correct. Its business rules, backend behaviour, error handling and tests must also work.

## 22. Intelligent Route Stops and Flexible Journey Segments

This is an initial-release requirement.

### Host Ride Publishing

After entering the origin and destination, the application should calculate a suggested route and identify useful intermediate towns and locations along it.

The Host can:
- Review suggested intermediate towns.
- Select or reject suggested locations.
- Choose approved pickup, drop-off or both permissions for each stop.
- Review the updated route on the map.
- See estimated additional distance and travel time.
- Confirm the final route before publishing.

Suggestions must be based on actual route data, not arbitrary geographic proximity.

### Route Protection

- Do not allow arbitrary pickup requests that create unreasonable detours.
- Show route changes and additional travel time transparently.
- Preserve the Host's original destination.
- Do not silently change a published route after bookings are confirmed.
- Route changes affecting existing bookings require appropriate Guest communication and consent.

### Guest Booking

Guests can search for journeys between approved stops on a Host's route.

Only Host-approved pickup and drop-off combinations are bookable.

### Segment-Based Seat Reuse

The same physical seat can be allocated to different Guests when their route segments do not overlap.

Seat allocation must be enforced by trusted backend transactions and database constraints.

### Route Data

The platform must preserve:
- Ordered route stops
- Stop coordinates
- Pickup/drop permissions
- Route geometry
- Original and updated route information
- Estimated distance and duration
- Approved route version

## 23. Pickup and Drop-off Flexibility

The initial release supports three pickup/drop-off options.

### Option 1: Exact Approved Stop
- Guest selects a Host-approved route stop.
- Pickup and drop-off must be permitted at the selected stops.
- No additional detour is introduced.

### Option 2: Nearby Pickup or Drop-off
- Guest can request a nearby location around an approved stop.
- The platform calculates additional distance and travel time.
- The request must remain within configurable detour limits.
- Host approval is required before confirming a non-standard location.
- Both Host and Guest must see the final agreed location.

### Option 3: Custom Location Request
- Guest submits a custom pickup or drop-off request.
- Backend evaluates route deviation and feasibility.
- Host must explicitly approve the request.
- The Guest must accept any revised fare or journey details.

### Booking Protection
- Confirmed bookings preserve their agreed pickup and drop-off coordinates.
- Route changes must not silently modify confirmed bookings.
- Any material change requires appropriate Host and Guest consent.
- All changes must be recorded in booking event history.

Exact approved stops are the default booking option.
