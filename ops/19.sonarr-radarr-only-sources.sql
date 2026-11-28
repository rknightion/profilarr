-- @operation: update
-- @entity: custom_format_conditions
-- @name: Make the Radarr-only source conditions of x264 Bad Source or Oversize Radarr-only
--
-- Op 18 fixed Unknown but the Sonarr sync still failed with HTTP 400 "'Value' must not be empty":
-- Sonarr has no CAM, Telecine, Telesync or Workprint sources, and Profilarr sends each as value 0.
-- The failed request on 2026-11-28 20:45Z carried exactly those four at 0, beside DVD 5,
-- Television 1 and WEBRip 4. Making them radarr-only means Profilarr skips them for Sonarr. No
-- behaviour change: the CF scores 0 on both profiles Sonarr uses, and Radarr keeps all of them.

UPDATE custom_format_conditions
   SET arr_type = 'radarr'
 WHERE custom_format_name = 'x264 Bad Source or Oversize'
   AND name IN ('CAM', 'Telecine', 'Telesync', 'Workprint')
   AND arr_type = 'all';
