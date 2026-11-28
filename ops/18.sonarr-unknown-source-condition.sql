-- @operation: update
-- @entity: custom_format_conditions
-- @name: Make the Unknown source condition of x264 Bad Source or Oversize Radarr-only
--
-- Since op 13 every Sonarr sync has failed for this CF with HTTP 400 "'Value' must not be empty"
-- (attemptedValue 0): Sonarr rejects the Unknown source, which it numbers 0. Profilarr skips a
-- condition whose arr_type does not match the target app, so making this one condition radarr-only
-- lets the CF sync to Sonarr again. No behaviour change: the CF scores 0 on both profiles that
-- Sonarr uses (1080p x265 TV and 4K x265 DV HDR), and Radarr keeps the condition as before.

UPDATE custom_format_conditions
   SET arr_type = 'radarr'
 WHERE custom_format_name = 'x264 Bad Source or Oversize'
   AND name = 'Unknown'
   AND arr_type = 'all';
