-- @operation: update
-- @entity: batch
-- @name: TVCUK fallback in 1080p x265 TV: accept its x264 and SDTV releases as a last resort
--
-- Release group TVCUK is often the only source for UK broadcast shows, and many of its releases
-- exist only as x264 SDTV or x264 HDTV captures. On 1080p x265 TV such a release scored -20200 (x264 Codec -10000, x264 Untrusted Group -10000, No x265 Detected
-- -200) against a minimum of -1000, and SDTV was not an allowed quality, so nothing from it could
-- ever be grabbed. Measured 2026-11-29 on Sonarr's interactive search for Channel 5 (UK)
-- Documentaries S2026E62, whose only release was a 468p TVCUK x264 HDTV capture.
--
-- 1. 'TVCUK x264 Fallback' (+19699, Sonarr) matches release group TVCUK with an x264/AVC title and
--    lifts such a release to -501: above the -1000 minimum, so it can be grabbed, but below every
--    acceptable x265 release, so any other source wins on score. TVCUK x265 releases are untouched.
-- 2. SDTV is enabled at position 2, below HDTV-1080p and above Unknown (still disabled). The cutoff
--    stays on 'Good 1080p', so an SDTV file is always below cutoff and is upgraded on quality rank
--    as soon as an HDTV-1080p, WEB or Bluray release is acceptable.
-- 3. 'SDTV Not TVCUK' (-10000, Sonarr) matches a television-source 480p release (Sonarr's SDTV
--    quality) from any other group, which keeps SDTV from every other source below the minimum:
--    the fallback applies to TVCUK only.
-- Scores are sonarr rows only; this profile syncs to Sonarr. Sonarr quality definitions are not
-- changed (SDTV keeps 2 / 40 / 18 MB per minute).

-- ---------------------------------------------------------------- shared regex

INSERT INTO regular_expressions (name, pattern, description) VALUES
 ('TVCUK Group', '^TVCUK$', 'The TVCUK release group, as parsed by Sonarr');

-- ---------------------------------------------------------------- 1. TVCUK x264 offset

INSERT INTO custom_formats (name, description) VALUES
 ('TVCUK x264 Fallback', 'TVCUK x264 releases: offsets the x264 blocks so they are a last resort, never a preference');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('TVCUK x264 Fallback', 'TVCUK', 'release_group', 'all', 0, 1),
 ('TVCUK x264 Fallback', 'x264 AVC', 'release_title', 'all', 0, 1);

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('TVCUK x264 Fallback', 'TVCUK', 'TVCUK Group'),
 ('TVCUK x264 Fallback', 'x264 AVC', 'x264 AVC');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p x265 TV', 'TVCUK x264 Fallback', 'sonarr', 19699);

-- ---------------------------------------------------------------- 2. SDTV as the lowest quality

UPDATE quality_profile_qualities
   SET position = 3
 WHERE quality_profile_name = '1080p x265 TV'
   AND quality_name = 'Unknown'
   AND position = 2
   AND enabled = 0;

INSERT INTO quality_profile_qualities (quality_profile_name, quality_name, quality_group_name, position, enabled, upgrade_until) VALUES
 ('1080p x265 TV', 'SDTV', NULL, 2, 1, 0);

-- ---------------------------------------------------------------- 3. SDTV from anyone else stays out

INSERT INTO custom_formats (name, description) VALUES
 ('SDTV Not TVCUK', 'SDTV (television source, 480p) from any group other than TVCUK');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('SDTV Not TVCUK', 'Television', 'source', 'all', 0, 1),
 ('SDTV Not TVCUK', '480p', 'resolution', 'all', 0, 1),
 ('SDTV Not TVCUK', 'Not TVCUK', 'release_group', 'all', 1, 1);

INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES
 ('SDTV Not TVCUK', 'Television', 'television');

INSERT INTO condition_resolutions (custom_format_name, condition_name, resolution) VALUES
 ('SDTV Not TVCUK', '480p', '480p');

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('SDTV Not TVCUK', 'Not TVCUK', 'TVCUK Group');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p x265 TV', 'SDTV Not TVCUK', 'sonarr', -10000);
