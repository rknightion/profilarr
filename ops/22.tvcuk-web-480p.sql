-- @operation: update
-- @entity: batch
-- @name: TVCUK fallback in 1080p x265 TV: accept WEB 480p beside SDTV, from TVCUK only
--
-- TVCUK labels many of its SD releases as WEB-DL or WEBRip, which Sonarr reads as WEBDL-480p or
-- WEBRip-480p, so op 21's SDTV fallback missed them. Measured 2026-11-30: 8 missing Channel 4 and
-- Channel 5 documentaries had no other release.
--
-- 1. SDTV, WEBDL-480p and WEBRip-480p become one group, 'TVCUK SD', in SDTV's place (position 2). One
--    group, so an SDTV file and a WEB 480p file of the same episode never replace each other. The
--    cutoff stays on 'Good 1080p'.
-- 2. '480p Not TVCUK' (-10000, Sonarr) keeps 480p of any source from every other group out.

INSERT INTO quality_groups (quality_profile_name, name) VALUES ('1080p x265 TV', 'TVCUK SD');

INSERT INTO quality_group_members (quality_profile_name, quality_group_name, quality_name, position) VALUES
 ('1080p x265 TV', 'TVCUK SD', 'SDTV',        0),
 ('1080p x265 TV', 'TVCUK SD', 'WEBDL-480p',  0),
 ('1080p x265 TV', 'TVCUK SD', 'WEBRip-480p', 0);

UPDATE quality_profile_qualities
   SET quality_name = NULL, quality_group_name = 'TVCUK SD'
 WHERE quality_profile_name = '1080p x265 TV'
   AND quality_name = 'SDTV'
   AND position = 2
   AND enabled = 1;

INSERT INTO custom_formats (name, description) VALUES
 ('480p Not TVCUK', '480p from any source and any group other than TVCUK');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('480p Not TVCUK', '480p', 'resolution', 'all', 0, 1),
 ('480p Not TVCUK', 'Not TVCUK', 'release_group', 'all', 1, 1);

INSERT INTO condition_resolutions (custom_format_name, condition_name, resolution) VALUES
 ('480p Not TVCUK', '480p', '480p');

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('480p Not TVCUK', 'Not TVCUK', 'TVCUK Group');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p x265 TV', '480p Not TVCUK', 'sonarr', -10000);
