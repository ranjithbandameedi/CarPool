# CarPool — Database Architecture

Version: 0.1
Status: Initial architecture proposal
Database: PostgreSQL (Supabase)
Platform: Android first

## 1. Architecture Principles

- PostgreSQL is the source of truth.
- The mobile app must never decide whether a seat is truly available.
- Booking and seat allocation must be transaction-safe.
- Payment confirmation must come from verified provider events.
- Financial records must be auditable.
- Sensitive operations must execute on trusted backend services.
- Use UUID primary keys for application entities.
- Store timestamps in UTC; display local time to users.
- Use database constraints, indexes and foreign keys.
- Keep business policies configurable where appropriate.

## 2. Main Entity Groups

### A. Identity and Profiles

#### users
One account per registered person.

Fields:
- id (UUID, primary key)
- phone
- email (nullable)
- account_status
- created_at
- updated_at

#### profiles
Shared personal information.

Fields:
- id (UUID, primary key)
- user_id (foreign key to users, unique)
- display_name
- profile_photo_path
- preferred_language
- created_at
- updated_at

#### user_roles
Roles available to an account.

Fields:
- id
- user_id
- role (HOST, GUEST, ADMIN)
- status
- created_at

#### user_active_role
Current active application role.

Fields:
- user_id (primary key)
- active_role
- updated_at

Role switching must be validated by backend rules. A Host cannot switch to Guest while active rides or unresolved obligations exist.

### B. Host Verification

#### host_profiles
- id
- user_id (unique foreign key)
- verification_status
- verified_at
- rejection_reason
- created_at
- updated_at

#### identity_verifications
- id
- user_id
- provider_reference
- verification_status
- verification_method
- verified_at
- created_at

Do not store raw Aadhaar numbers or unnecessary identity document data.

#### host_documents
- id
- host_profile_id
- document_type
- secure_storage_path
- document_reference
- issued_at
- expires_at
- verification_status
- verified_by
- verified_at
- created_at

#### vehicles
- id
- host_profile_id
- registration_number
- make
- model
- vehicle_type
- colour
- manufacturing_year
- seating_capacity
- verification_status
- created_at
- updated_at

#### vehicle_documents
- id
- vehicle_id
- document_type
- secure_storage_path
- document_reference
- expires_at
- verification_status
- created_at

#### vehicle_seats
- id
- vehicle_id
- seat_code
- seat_row
- seat_position
- seat_category
- is_bookable
- created_at

Seat layouts must reflect the verified vehicle configuration and legal capacity.

### C. Rides and Routes

#### rides
- id
- host_user_id
- vehicle_id
- origin_name
- origin_latitude
- origin_longitude
- destination_name
- destination_latitude
- destination_longitude
- departure_at
- estimated_arrival_at
- total_seats_offered
- standard_fare
- ride_status
- published_at
- started_at
- completed_at
- created_at
- updated_at

#### ride_stops
- id
- ride_id
- stop_order
- stop_type
- location_name
- latitude
- longitude
- planned_arrival_at

#### ride_seats
A snapshot of the seats offered on a particular ride.

- id
- ride_id
- vehicle_seat_id
- seat_code
- seat_category
- fare
- seat_status
- created_at

A ride must preserve its published seat configuration even if the Host later changes vehicle preferences.

### D. Bookings and Reservations

#### bookings
One booking represents one Guest's reservation on a ride.

- id
- booking_reference
- ride_id
- guest_user_id
- booking_status
- number_of_seats
- subtotal
- total_amount
- currency
- payment_status
- pickup_stop_id
- drop_stop_id
- guest_confirmation_status
- journey_completion_status
- created_at
- updated_at

#### booking_seats
- id
- booking_id
- ride_seat_id
- fare_at_booking
- seat_category_at_booking
- created_at

A ride seat must not belong to two active bookings simultaneously.

Enforce this with database constraints and transactional reservation logic, not just UI checks.

#### booking_events
Append-only history of important booking transitions.

- id
- booking_id
- event_type
- previous_status
- new_status
- actor_user_id
- event_data
- created_at

### E. Payments and Financial Ledger

#### payment_orders
- id
- booking_id
- provider
- provider_order_reference
- amount
- currency
- payment_status
- expires_at
- created_at
- updated_at

#### payment_transactions
- id
- payment_order_id
- provider_transaction_reference
- transaction_type
- amount
- transaction_status
- provider_event_reference
- created_at

#### payment_webhook_events
- id
- provider
- provider_event_id
- event_type
- processing_status
- received_at
- processed_at

Provider event IDs must be unique where supported to prevent duplicate processing.

#### commission_rules
- id
- commission_type
- commission_value
- currency
- effective_from
- effective_until
- status
- created_at

Commission rules must be versioned. Historical bookings must retain their original agreed financial terms.

#### financial_ledger_entries
Append-only financial records.

- id
- booking_id
- user_id
- entry_type
- debit_amount
- credit_amount
- currency
- reference_type
- reference_id
- created_at

Financial corrections should use reversal or adjustment entries, not silently modify historical entries.

#### refunds
- id
- booking_id
- payment_transaction_id
- amount
- reason
- refund_status
- provider_refund_reference
- requested_at
- completed_at

#### host_settlements
- id
- host_user_id
- booking_id
- gross_amount
- commission_amount
- net_amount
- settlement_status
- eligible_at
- paid_at
- provider_reference
- created_at

The internal financial ledger is not automatically a regulated stored-value wallet. Payment collection and settlement must use a legally compliant provider arrangement.

### F. Journey and Safety

#### journey_sessions
- id
- ride_id
- started_by
- journey_status
- tracking_started_at
- tracking_ended_at
- last_location_at
- created_at

#### journey_locations
- id
- journey_session_id
- latitude
- longitude
- accuracy_meters
- recorded_at

Apply strict access control and a retention policy. Location collection must be limited to legitimate journey purposes.

#### journey_shares
- id
- journey_session_id
- created_by
- secure_token_hash
- expires_at
- revoked_at
- created_at

#### safety_incidents
- id
- ride_id
- booking_id
- reported_by
- incident_type
- description
- incident_status
- assigned_admin_id
- created_at
- resolved_at

#### emergency_contacts
- id
- user_id
- contact_name
- contact_phone
- relationship
- created_at

### G. Communication and Trust

#### conversations
- id
- booking_id
- created_at
- closed_at

#### messages
- id
- conversation_id
- sender_user_id
- message_type
- message_content
- created_at
- read_at

#### reviews
- id
- booking_id
- reviewer_user_id
- reviewed_user_id
- rating
- review_text
- created_at

Enforce one review per reviewer and reviewed user for the relevant completed booking.

#### notifications
- id
- user_id
- notification_type
- title
- body
- reference_type
- reference_id
- read_at
- created_at

#### support_tickets
- id
- user_id
- booking_id
- category
- description
- ticket_status
- assigned_admin_id
- created_at
- resolved_at

### H. Administration and Audit

#### admin_actions
- id
- admin_user_id
- action_type
- target_type
- target_id
- reason
- action_data
- created_at

#### account_restrictions
- id
- user_id
- restriction_type
- reason
- starts_at
- ends_at
- created_by
- created_at

## 3. Entity Relationships

- One user has one shared profile.
- One user may have Host and Guest role profiles.
- One Host can own or manage multiple verified vehicles.
- One vehicle has a configured seat layout.
- One Host can publish multiple rides.
- One ride uses one vehicle configuration.
- One ride has multiple ordered route stops.
- One ride has multiple ride-seat records.
- One Guest can make multiple bookings.
- One booking belongs to one ride and one Guest.
- One booking can reserve multiple seats.
- One booking can have multiple payment attempts and refund records.
- One completed booking may create settlement eligibility.
- One ride has a journey session when started.
- One booking can have a conversation and reviews.
- Administrative actions must be auditable.

## 4. Booking State Machine

Proposed booking states:

- DRAFT
- PENDING_PAYMENT
- CONFIRMED
- CANCEL_REQUESTED
- CANCELLED
- IN_PROGRESS
- COMPLETION_PENDING
- COMPLETED
- DISPUTED
- EXPIRED
- REFUND_PENDING
- REFUNDED

Allowed transitions must be validated by backend logic.

A booking must not become CONFIRMED until payment is verified and the seat reservation is successfully committed.

A booking must not become COMPLETED solely because the Host says so.

## 5. Seat Reservation Lifecycle

Proposed seat states:

- AVAILABLE
- HELD
- BOOKED
- RELEASED
- BLOCKED

Reservation process:

1. Guest requests a seat.
2. Backend checks availability inside a database transaction.
3. Backend creates a time-limited seat hold.
4. Guest completes payment.
5. Verified payment confirmation converts the hold into a booking.
6. Failed or expired payment releases the hold.
7. A successful cancellation releases seats according to the cancellation policy.

Seat holds must expire automatically through a reliable scheduled backend process.

Concurrent requests must never allocate the same seat twice.

## 6. Payment State Machine

Proposed payment states:

- CREATED
- PENDING
- SUCCESS
- FAILED
- EXPIRED
- PARTIALLY_REFUNDED
- REFUNDED
- DISPUTED

Rules:

- Never trust a client-side success screen as proof of payment.
- Verify provider signatures and webhook events.
- Process each provider event idempotently.
- Reconcile payment records against provider records.
- Keep payment status separate from booking status.
- Preserve the complete payment and refund history.

## 7. Host Settlement State Machine

Proposed settlement states:

- NOT_ELIGIBLE
- PENDING_VERIFICATION
- ELIGIBLE
- PROCESSING
- PAID
- ON_HOLD
- FAILED
- REVERSED

Settlement eligibility requires successful completion verification and no unresolved blocking dispute.

Use provider settlement APIs and reconciliation. Do not release payouts based solely on mobile-app actions.

## 8. Cancellation and Dispute Handling

The following are initial business proposals, not final policy:

- Host cancellation: full Guest refund.
- Guest cancellation after payment: proposed 50% refund.
- Repeated Host cancellations: proposed restriction after five cancellations.

Before implementation, define:
- Cancellation timing windows
- No-show rules
- Emergency exceptions
- Breakdown and replacement process
- Refund timelines
- Dispute resolution and escalation
- Payout holds and release deadlines

Cancellation and refund operations must be idempotent and auditable.

## 9. Database Security

Use:
- Supabase Auth for authentication.
- Row Level Security on all exposed user data.
- Private storage buckets for identity and vehicle documents.
- Backend-only access for sensitive operations.
- Restricted admin permissions.
- No service-role keys in the mobile application.
- Secure handling of location and contact information.
- Audit records for privileged operations.

Do not assume that hiding a screen in Flutter provides data security.

## 10. Indexing and Constraints

Plan indexes for:
- Ride origin, destination and departure time.
- Host and Guest user IDs.
- Booking reference.
- Booking status.
- Payment provider references.
- Settlement status.
- Journey session and timestamp.
- Support ticket status.

Plan constraints for:
- Unique user phone identity.
- Unique booking references.
- Unique provider transaction references.
- Unique provider webhook event IDs.
- Valid fare and amount ranges.
- Valid seat allocation.
- Foreign key integrity.
- Valid state transitions.

Final indexes and partial unique constraints will be defined in SQL migrations.

## 11. Backend Transaction Boundaries

The backend must provide atomic operations for:

1. Creating a seat hold.
2. Confirming a paid booking.
3. Releasing expired holds.
4. Cancelling a booking and calculating refund eligibility.
5. Recording a verified payment event.
6. Creating settlement eligibility.
7. Processing a settlement.
8. Handling disputes and payout holds.

Each operation must support retry safety and auditability.

## 12. Data Retention and Privacy

Define retention periods before production for:
- Identity verification references
- Uploaded documents
- Journey locations
- Chat messages
- Payment records
- Audit logs
- Incident records

Collect only necessary data. Provide appropriate access, correction and deletion workflows subject to applicable legal retention obligations.

## 13. Legal and Regulatory Dependencies

The database design does not establish legal permission to operate.

Before commercial launch, validate:
- Aggregator licensing and state requirements
- Vehicle and driver eligibility
- Insurance
- Pricing and cost-sharing model
- Payment collection and settlement
- Privacy and data retention
- Consumer cancellation and refund rules

## 14. Open Design Decisions

- Final legal operating model
- Final booking confirmation timeout
- Seat-hold duration
- Cancellation windows
- Commission structure
- Payment provider
- Settlement provider
- Identity verification provider
- Document retention periods
- Location retention periods
- Guest no-response completion procedure
- Dispute resolution time limits
- Final RLS policies

## 15. Implementation Gate

Do not create production tables until:
1. Entity relationships are reviewed.
2. Booking and payment state machines are approved.
3. Seat concurrency strategy is validated.
4. Financial ledger model is reviewed.
5. Security and RLS policies are specified.
6. SQL migrations are reviewed and tested.

## 17. Intelligent Route Suggestions and Stop Permissions

### Route Suggestions

The application must support route-based suggestions of intermediate towns and useful pickup/drop locations.

Suggestions are generated using a selected routing provider. The provider is not yet finalised.

Suggested locations must be associated with the calculated route and evaluated against configurable detour limits.

### Ride Route Data

Extend the route model with:

#### ride_routes
- id
- ride_id
- route_version
- origin_latitude
- origin_longitude
- destination_latitude
- destination_longitude
- route_geometry
- distance_meters
- duration_seconds
- provider
- is_current
- created_at

#### ride_stops

Additional fields:
- stop_source (ORIGIN, DESTINATION, SUGGESTED, HOST_ADDED)
- allows_pickup
- allows_dropoff
- detour_distance_meters
- estimated_arrival_at
- is_active

Every stop has an ordered position within its route version.

### Suggested Stops

Suggested locations must be reviewed and explicitly approved by the Host before becoming bookable.

The platform must distinguish between:
- A suggested town or locality
- An actual approved pickup/drop location
- A route stop that is not available for boarding or alighting

### Route Versioning

Published route changes must create a new route version.

Existing bookings must retain their original agreed pickup and drop locations.

Changes affecting confirmed bookings require a controlled change and Guest notification process.

### Segment Booking Validation

A booking must:
- Use pickup and drop stops belonging to the same published route version.
- Have pickup order less than drop order.
- Use a pickup stop that allows pickup.
- Use a drop stop that allows drop-off.
- Pass detour and route eligibility checks.
- Pass the segment-based seat allocation exclusion constraint.

### Fare Calculation

Fare calculation must support origin-to-destination segments rather than assuming every Guest travels the entire Host route.

The fare calculation method and any applicable pricing restrictions remain subject to legal review.

### Open Technical Decisions

- Routing provider selection
- Map provider selection
- Route suggestion algorithm
- Maximum permitted detour
- Stop discovery radius
- Pickup/drop location validation
- Route recalculation cost
- Route version change approval workflow

## 18. Pickup and Drop-off Location Flexibility

### Booking Location Types

Each booking must record:
- pickup_location_type
- dropoff_location_type
- pickup_stop_id (nullable for custom locations)
- dropoff_stop_id (nullable for custom locations)
- pickup_latitude
- pickup_longitude
- dropoff_latitude
- dropoff_longitude
- pickup_location_name
- dropoff_location_name
- additional_distance_meters
- additional_duration_seconds
- location_approval_status
- agreed_at

Location types:
- APPROVED_STOP
- NEARBY_LOCATION
- CUSTOM_REQUEST

### Approval Workflow

Exact approved stops may follow the standard booking workflow.

Nearby and custom locations must be validated by trusted backend logic. Where Host approval is required, the booking must remain pending until approval is received.

The Guest must accept any revised fare before payment confirmation.

### Location Immutability

After booking confirmation, preserve the agreed pickup and drop-off details.

A change must create an auditable booking event and follow the required consent workflow. Never overwrite the original agreed locations silently.

### Security and Validation

- Validate coordinates server-side.
- Enforce configurable detour limits.
- Do not expose unnecessary personal location history.
- Restrict location access to authorised journey participants.
- Record approval actor and timestamp.
- Use the routing provider to estimate detour distance and duration.
