-- Trips under their switch (ADR-024, issue #350): a family that switches Reisen off
-- (`module.trips`, Einstellungen → Familie → Funktionen) sees no trip, and its devices write none.
--
--   * Guarded (app.module_guard, 20261130100000_modules.sql): app.trip, app.trip_member,
--     app.trip_entry, app.trip_combo, app.trip_combo_entry, app.trip_check and app.trip_home, the
--     tables 20261115110000_trips.sql created. While the module is off every write to them is
--     refused with WW-MOD-001 (hint module_off), so each api.trip_* write function fails with it,
--     and the household's devices read nothing: api.trips, api.trip_entries, api.trip_combos,
--     api.trip_checks and api.trip_home come back empty. Off keeps the data; on again brings it
--     back. The export (as the owner) still carries it.
--   * Not guarded: app.event, core's calendar, and its column trip_id. A planned or fixed trip's
--     all-day entry stays in the calendar as it is while trips is off (api.events, the
--     occurrences, the wall, the ICS feed show it). It stays read-only there: app.trip_event_guard
--     and app.trip_override_guard still refuse changes with WW-TRIP-004 (hint trip_event), so
--     the trip finds its entry as it left it when the family switches trips on again.
--   * No job and no other module's or core's function writes or reads these tables, so nothing is
--     redefined. The Edge Function `trips` reads as the caller: `discover` finds no idea and no home
--     place while off, `windows` reads only the calendar and the school's holidays.
--   * Deleting a household takes the trip rows along while the module is off: every trip table
--     references the household, the guard lets a cascaded delete through, and these deletes run
--     before any profile reference would be set to null. A profile that goes on its own (no
--     function does that today; a household's members leave by "Nicht mehr dabei") takes its
--     memberships and its own packing along; its name on a trip, entry, combination or tick
--     (on delete set null) is a cascaded UPDATE, which the guard refuses while trips is off.
--
-- api_version: unchanged. An older app keeps showing trips: it reads none while off, and a save
-- fails with WW-MOD-001 (its general failure).
-- Portable: triggers and restrictive policies through app.module_guard, no superuser right.

select app.module_guard('app.trip', 'trips');
select app.module_guard('app.trip_member', 'trips');
select app.module_guard('app.trip_entry', 'trips');
select app.module_guard('app.trip_combo', 'trips');
select app.module_guard('app.trip_combo_entry', 'trips');
select app.module_guard('app.trip_check', 'trips');
select app.module_guard('app.trip_home', 'trips');
