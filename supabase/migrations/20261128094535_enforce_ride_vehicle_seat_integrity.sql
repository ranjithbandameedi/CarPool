-- Ensure every ride seat belongs to the vehicle assigned to its ride.

-- 1. Add composite unique constraints required by the foreign keys.
ALTER TABLE public.rides
ADD CONSTRAINT uq_rides_id_vehicle
UNIQUE (id, vehicle_id);

ALTER TABLE public.vehicle_seats
ADD CONSTRAINT uq_vehicle_seats_id_vehicle
UNIQUE (id, vehicle_id);

-- 2. Store the ride's vehicle ID against each ride seat.
ALTER TABLE public.ride_seats
ADD COLUMN vehicle_id UUID;

-- 3. Populate vehicle_id from the associated ride.
UPDATE public.ride_seats rs
SET vehicle_id = r.vehicle_id
FROM public.rides r
WHERE r.id = rs.ride_id;

-- 4. Stop the migration if existing ride-seat records
--    reference seats belonging to a different vehicle.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.ride_seats rs
        JOIN public.vehicle_seats vs
            ON vs.id = rs.vehicle_seat_id
        WHERE rs.vehicle_id IS DISTINCT FROM vs.vehicle_id
    ) THEN
        RAISE EXCEPTION
            'Migration stopped: a ride seat references a seat from a different vehicle.';
    END IF;
END;
$$;

-- 5. Every ride-seat record must have a vehicle.
ALTER TABLE public.ride_seats
ALTER COLUMN vehicle_id SET NOT NULL;

-- 6. Enforce that the vehicle belongs to the associated ride.
ALTER TABLE public.ride_seats
ADD CONSTRAINT fk_ride_seats_ride_vehicle
FOREIGN KEY (ride_id, vehicle_id)
REFERENCES public.rides (id, vehicle_id)
ON DELETE CASCADE;

-- 7. Enforce that the physical seat belongs to that same vehicle.
ALTER TABLE public.ride_seats
ADD CONSTRAINT fk_ride_seats_vehicle_seat_vehicle
FOREIGN KEY (vehicle_seat_id, vehicle_id)
REFERENCES public.vehicle_seats (id, vehicle_id)
ON DELETE RESTRICT;