-- =========================================================
-- CARPOOL DATABASE
-- Migration 1: Identity and Host Verification
-- =========================================================

-- 1. ENUM TYPES

CREATE TYPE public.account_status AS ENUM (
    'ACTIVE',
    'PENDING',
    'SUSPENDED',
    'BLOCKED',
    'CLOSED'
);

CREATE TYPE public.app_role AS ENUM (
    'HOST',
    'GUEST',
    'ADMIN'
);

CREATE TYPE public.verification_status AS ENUM (
    'NOT_SUBMITTED',
    'PENDING',
    'UNDER_REVIEW',
    'VERIFIED',
    'REJECTED',
    'EXPIRED'
);

-- 2. USERS

CREATE TABLE public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    phone TEXT UNIQUE,
    email TEXT,
    account_status public.account_status NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. PROFILES

CREATE TABLE public.profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE
        REFERENCES public.users(id) ON DELETE CASCADE,
    display_name TEXT,
    profile_photo_path TEXT,
    preferred_language TEXT NOT NULL DEFAULT 'en',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. USER ROLES

CREATE TABLE public.user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL
        REFERENCES public.users(id) ON DELETE CASCADE,
    role public.app_role NOT NULL,
    status TEXT NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_user_role UNIQUE (user_id, role),
    CONSTRAINT chk_user_role_status
        CHECK (status IN ('ACTIVE', 'INACTIVE', 'RESTRICTED'))
);

-- 5. ACTIVE ROLE

CREATE TABLE public.user_active_role (
    user_id UUID PRIMARY KEY
        REFERENCES public.users(id) ON DELETE CASCADE,
    active_role public.app_role NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. HOST PROFILES

CREATE TABLE public.host_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE
        REFERENCES public.users(id) ON DELETE CASCADE,
    verification_status public.verification_status
        NOT NULL DEFAULT 'NOT_SUBMITTED',
    verified_at TIMESTAMPTZ,
    rejection_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. IDENTITY VERIFICATIONS

CREATE TABLE public.identity_verifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL
        REFERENCES public.users(id) ON DELETE CASCADE,
    provider_reference TEXT,
    verification_status public.verification_status
        NOT NULL DEFAULT 'NOT_SUBMITTED',
    verification_method TEXT,
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. HOST DOCUMENTS

CREATE TABLE public.host_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    host_profile_id UUID NOT NULL
        REFERENCES public.host_profiles(id) ON DELETE CASCADE,
    document_type TEXT NOT NULL,
    secure_storage_path TEXT NOT NULL,
    document_reference TEXT,
    issued_at DATE,
    expires_at DATE,
    verification_status public.verification_status
        NOT NULL DEFAULT 'PENDING',
    verified_by UUID REFERENCES public.users(id),
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. INDEXES

CREATE INDEX idx_users_account_status
    ON public.users(account_status);

CREATE INDEX idx_user_roles_user
    ON public.user_roles(user_id);

CREATE INDEX idx_host_profiles_status
    ON public.host_profiles(verification_status);

CREATE INDEX idx_identity_verifications_user
    ON public.identity_verifications(user_id);

CREATE INDEX idx_host_documents_profile
    ON public.host_documents(host_profile_id);

CREATE INDEX idx_host_documents_expiry
    ON public.host_documents(expires_at);

-- 10. ENABLE ROW LEVEL SECURITY

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_active_role ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.host_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.identity_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.host_documents ENABLE ROW LEVEL SECURITY;

-- 11. BASIC USER ACCESS POLICIES

CREATE POLICY "Users can view their own account"
ON public.users
FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

CREATE POLICY "Users can view their own profile"
ON public.profiles
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

CREATE POLICY "Users can update their own profile"
ON public.profiles
FOR UPDATE
TO authenticated
USING (user_id = (SELECT auth.uid()))
WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY "Users can view their own roles"
ON public.user_roles
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

CREATE POLICY "Users can view their active role"
ON public.user_active_role
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

CREATE POLICY "Hosts can view their own host profile"
ON public.host_profiles
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

CREATE POLICY "Users can view their own identity verification"
ON public.identity_verifications
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

CREATE POLICY "Hosts can view their own documents"
ON public.host_documents
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.host_profiles hp
        WHERE hp.id = host_documents.host_profile_id
          AND hp.user_id = (SELECT auth.uid())
    )
);
-- =========================================================
-- PART 2: VEHICLES, VEHICLE DOCUMENTS AND SEAT CONFIGURATION
-- =========================================================

-- 1. VEHICLE VERIFICATION STATUS

CREATE TYPE public.vehicle_type AS ENUM (
    'HATCHBACK',
    'SEDAN',
    'SUV',
    'MUV',
    'OTHER'
);

CREATE TYPE public.seat_category AS ENUM (
    'STANDARD',
    'PREMIUM'
);

-- 2. VEHICLES

CREATE TABLE public.vehicles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    host_profile_id UUID NOT NULL
        REFERENCES public.host_profiles(id) ON DELETE RESTRICT,

    registration_number TEXT NOT NULL,
    make TEXT NOT NULL,
    model TEXT NOT NULL,
    vehicle_type public.vehicle_type NOT NULL,
    colour TEXT,
    manufacturing_year INTEGER,
    seating_capacity INTEGER NOT NULL,

    verification_status public.verification_status
        NOT NULL DEFAULT 'NOT_SUBMITTED',

    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_vehicle_seating_capacity
        CHECK (seating_capacity BETWEEN 1 AND 20),

    CONSTRAINT chk_vehicle_manufacturing_year
        CHECK (
            manufacturing_year IS NULL
            OR manufacturing_year BETWEEN 1950 AND 2100
        )
);

CREATE UNIQUE INDEX uq_vehicle_registration_number
    ON public.vehicles (UPPER(REPLACE(registration_number, ' ', '')));

CREATE INDEX idx_vehicles_host_profile
    ON public.vehicles(host_profile_id);

CREATE INDEX idx_vehicles_verification_status
    ON public.vehicles(verification_status);

-- 3. VEHICLE DOCUMENTS

CREATE TABLE public.vehicle_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    vehicle_id UUID NOT NULL
        REFERENCES public.vehicles(id) ON DELETE RESTRICT,

    document_type TEXT NOT NULL,
    secure_storage_path TEXT NOT NULL,
    document_reference TEXT,

    issued_at DATE,
    expires_at DATE,

    verification_status public.verification_status
        NOT NULL DEFAULT 'PENDING',

    verified_by UUID REFERENCES public.users(id),
    verified_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_vehicle_document_type
        CHECK (
            document_type IN (
                'RC',
                'INSURANCE',
                'PUC',
                'FITNESS_CERTIFICATE',
                'PERMIT',
                'OTHER'
            )
        )
);

CREATE INDEX idx_vehicle_documents_vehicle
    ON public.vehicle_documents(vehicle_id);

CREATE INDEX idx_vehicle_documents_expiry
    ON public.vehicle_documents(expires_at);

CREATE INDEX idx_vehicle_documents_status
    ON public.vehicle_documents(verification_status);

-- 4. VEHICLE SEAT LAYOUT

CREATE TABLE public.vehicle_seats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    vehicle_id UUID NOT NULL
        REFERENCES public.vehicles(id) ON DELETE RESTRICT,

    seat_code TEXT NOT NULL,
    seat_row INTEGER NOT NULL,
    seat_position TEXT NOT NULL,

    seat_category public.seat_category
        NOT NULL DEFAULT 'STANDARD',

    is_bookable BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_vehicle_seat_code
        UNIQUE (vehicle_id, seat_code),

    CONSTRAINT chk_vehicle_seat_row
        CHECK (seat_row >= 1),

    CONSTRAINT chk_vehicle_seat_position
        CHECK (
            seat_position IN (
                'FRONT_LEFT',
                'FRONT_CENTER',
                'FRONT_RIGHT',
                'MIDDLE_LEFT',
                'MIDDLE_CENTER',
                'MIDDLE_RIGHT',
                'REAR_LEFT',
                'REAR_CENTER',
                'REAR_RIGHT',
                'OTHER'
            )
        )
);

CREATE INDEX idx_vehicle_seats_vehicle
    ON public.vehicle_seats(vehicle_id);

-- 5. ENABLE ROW LEVEL SECURITY

ALTER TABLE public.vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_seats ENABLE ROW LEVEL SECURITY;

-- 6. VEHICLE ACCESS

CREATE POLICY "Hosts can view their own vehicles"
ON public.vehicles
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.host_profiles hp
        WHERE hp.id = vehicles.host_profile_id
          AND hp.user_id = (SELECT auth.uid())
    )
);

CREATE POLICY "Hosts can register their own vehicles"
ON public.vehicles
FOR INSERT
TO authenticated
WITH CHECK (
    verification_status = 'NOT_SUBMITTED'
    AND EXISTS (
        SELECT 1
        FROM public.host_profiles hp
        WHERE hp.id = vehicles.host_profile_id
          AND hp.user_id = (SELECT auth.uid())
    )
);

-- 7. VEHICLE DOCUMENT ACCESS

CREATE POLICY "Hosts can view their own vehicle documents"
ON public.vehicle_documents
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.vehicles v
        JOIN public.host_profiles hp
          ON hp.id = v.host_profile_id
        WHERE v.id = vehicle_documents.vehicle_id
          AND hp.user_id = (SELECT auth.uid())
    )
);

-- 8. VEHICLE SEAT ACCESS

CREATE POLICY "Hosts can view their own vehicle seats"
ON public.vehicle_seats
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.vehicles v
        JOIN public.host_profiles hp
          ON hp.id = v.host_profile_id
        WHERE v.id = vehicle_seats.vehicle_id
          AND hp.user_id = (SELECT auth.uid())
    )
);