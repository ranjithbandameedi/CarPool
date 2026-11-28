# CarPool — Premium UI/UX Design System

Version: 0.1
Status: Initial design direction

## 1. Product Experience

Create a premium, trustworthy, modern mobility experience.

Quality references:
- Uber: mobility and map interactions
- Airbnb: cards and visual storytelling
- Revolut: wallet and financial clarity
- Google Maps: location and navigation

Do not copy their branding or protected designs.

## 2. Design Principles

- Premium but simple
- Map-centric discovery
- Clear information hierarchy
- Minimal unnecessary steps
- Trust and safety visible throughout
- Consistent layouts and components
- Fast and responsive interactions
- Accessible text and controls

## 3. Proposed Visual Direction

Primary: Deep Navy (#101B2D)
Background: Soft Grey (#F1F4F8)
Surface: White (#FFFFFF)
Accent: Blue (#3B82F6)
Success: Green (#18A879)
Primary text: Dark Navy (#172033)
Secondary text: Slate Grey (#64748B)
Error: Red (#DC2626)

Colours are provisional and must be validated in prototypes.

## 4. Typography

Use a modern, highly readable typeface.

Establish consistent styles for:
- Display headings
- Screen headings
- Section headings
- Body text
- Supporting labels
- Prices and numeric values
- Buttons

Use clear hierarchy and avoid excessive font weights.

## 5. Layout and Components

Create reusable Flutter components:
- Primary and secondary buttons
- Text fields and search inputs
- Ride cards
- Host profile cards
- Vehicle information cards
- Fare and price breakdowns
- Status badges
- Bottom navigation
- App bars
- Bottom sheets
- Confirmation dialogs
- Loading skeletons
- Empty and error states
- Map controls

Use consistent spacing, corner radii, elevation and touch targets.

## 6. Application Navigation

Proposed unified application:
- Home
- Chats
- Wallet
- Account

Home changes according to the active Host or Guest role.

Role switching must follow the business restrictions in the PRD.

## 7. Guest Screens

1. Guest Home and destination search
2. Date and passenger selection
3. Ride search results
4. Map and list results
5. Ride details
6. Host profile and vehicle details
7. Visual seat selection
8. Fare breakdown
9. Payment
10. Booking confirmation
11. Upcoming and past bookings
12. Active journey tracking
13. Completion confirmation
14. Rating and review
15. Cancellation and support

## 8. Host Screens

1. Host Home dashboard
2. Create a ride
3. Origin and destination selection
4. Route and intermediate stops
5. Pickup and drop configuration
6. Date and departure time
7. Vehicle and seat configuration
8. Fare configuration
9. Ride preview and publishing
10. Planned rides
11. Guest booking details
12. Journey management
13. Earnings and settlements
14. Verification and document status

## 9. Shared Screens

- Login and registration
- OTP verification
- Profile management
- Role switching
- Chats
- Notifications
- Wallet and transaction history
- Emergency contacts
- Help and support
- Settings
- Ratings and reviews

## 10. Admin Experience

Admin will be a separate secure web application.

Priorities:
- Operational dashboard
- User and Host verification
- Ride and booking management
- Payments and refunds
- Disputes and incidents
- Reports and audit history

## 11. Interaction and Motion

- Purposeful transitions
- Subtle feedback on selection
- Smooth bottom sheets
- Clear progress indicators
- Responsive map interactions
- Reduced-motion accessibility support

Animations must not delay important actions.

## 12. Maps and Location

- Clear origin and destination markers
- Route visualisation
- Pickup and drop markers
- Active journey progress
- ETA where reliable
- Location permission explanations
- GPS and network failure states

## 13. Trust and Safety Design

- Verified profile indicators
- Vehicle and document status
- Ratings and trip history
- Booking-linked communication
- Emergency/SOS access
- Secure journey sharing
- Clear cancellation and support actions

Never imply that verification or GPS guarantees safety.

## 14. Wallet and Payments

- Clear available, pending and paid balances
- Transaction history
- Commission transparency
- Refund status
- Settlement status
- Downloadable or shareable receipts

## 15. Responsive Performance

Design for ordinary Android devices.

- Avoid unnecessarily heavy animations
- Optimise images
- Use efficient lists
- Support loading and offline states
- Avoid excessive rebuilds
- Maintain accessible touch targets

## 16. Design Acceptance Criteria

Every screen must:
1. Follow the approved design tokens.
2. Use reusable components.
3. Support loading, empty, error and success states.
4. Work on different Android screen sizes.
5. Have accessible text and controls.
6. Respect security and role permissions.
7. Be reviewed visually before acceptance.

## 17. Open Design Decisions

- Final brand name and logo
- Final typography
- Final colour palette
- Light and dark mode strategy
- Final navigation details
- Map provider and map styling
- Language and localisation strategy
