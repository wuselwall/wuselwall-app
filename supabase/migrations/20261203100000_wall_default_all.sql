-- New events are on the kitchen wall by default (issue #381, specs/21, Q25).
--
-- `calendar.key_default` decides which new events become key appointments when nobody set the
-- switch: `whole_family`, `all` or `none`. Its curated default was `whole_family`, which left
-- an event with only some of the family off the wall until someone ticked the box. The default
-- becomes `all`. A family that chose a value keeps it, and events that exist keep their
-- importance: the rule is read only when an event is saved without one.
--
-- api_version: unchanged. Only a default value moves; app.event_save_core and the trip's
-- calendar entry read it from the catalogue, and every app release reads the default from
-- api.settings.

update app.setting_definition
   set default_value = '"all"'
 where key = 'calendar.key_default';
