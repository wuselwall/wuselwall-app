-- A reminder on the morning of a birthday (issue #390, specs/21 "Notifications", specs/27
-- "Birthdays"): a member setting for the local notification the app schedules on a personal
-- phone, for the other members' birthdays and the birthday list's. Like the other notify.*
-- settings it is computed and shown by the phone alone; nothing is sent. JSON null switches
-- it off.
--
-- Additive for api_version: one catalogue row. The previous app release shows it under
-- Advanced as a setting it does not know and plans nothing from it; an app that knows it
-- against a server without this row shows no such row and plans no birthday reminder.

insert into app.setting_definition (key, scope, type, default_value, constraints, self_service, since_migration) values
  ('notify.birthday_reminder', 'member', 'time', '"08:00"', '{"nullable":true}', true, '20261212100000');
