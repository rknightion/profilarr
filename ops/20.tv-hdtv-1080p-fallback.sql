-- @operation: update
-- @entity: quality_profile
-- @name: Allow HDTV-1080p as a fallback in 1080p x265 TV
--
-- HDTV-1080p was disabled in op 12. Enabling it lets an x265 HDTV capture be grabbed when no WEB or
-- Bluray release exists, which matters for UK broadcast shows and older series. It stays at position
-- 1, below the 'Good 1080p' group, and the cutoff stays on that group, so an HDTV file is always
-- below cutoff and any acceptable WEBRip, WEB-DL or Bluray upgrades it on quality rank alone,
-- whatever the custom-format scores. x264 is unchanged: 'Unwanted Codecs BLOCK' still scores it
-- -10000 on this profile, so this opens the gate to x265 HDTV only. The size limits are the existing
-- global HDTV-1080p definition (8 / 89 / 90 MB per minute). Unknown stays disabled.

UPDATE quality_profile_qualities
   SET enabled = 1
 WHERE quality_profile_name = '1080p x265 TV'
   AND quality_name = 'HDTV-1080p'
   AND enabled = 0;
