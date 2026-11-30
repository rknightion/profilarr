-- @operation: update
-- @entity: batch
-- @name: Block foreign, multi-language and 3D films, and stop propers outranking score
--
-- The 2026-11-29 backfill took German DL and MULTi PROPERs. Radarr reads "German DL" as German and
-- English, so the profile language (English) accepts them, and nothing checks which track is first.
-- Patterns only match after a year, so The Italian Job, The French Dispatch and Spy Kids 3D pass;
-- subtitle tags such as "MULTi SUBS" pass. Scores are Radarr-only, on both film profiles.
--
-- preferAndUpgrade compares the proper/repack revision before custom-format score, so a PROPER at 26
-- beat releases at 500+. Radarr goes to doNotPrefer; 'PROPER REPACK' (+25) stays as a tie-breaker.
-- Sonarr is unchanged.

INSERT INTO regular_expressions (name, pattern, description) VALUES
 ('Foreign or Multi Audio After Year', '(?i)(?<=\b(?:19|20)\d{2}\b.*)\b(?:german|french|truefrench|vff|vfq|vf2|vfi|vostfr|italian|ita|spanish|castellano|latino|portuguese|hindi|tamil|telugu|malayalam|korean|japanese|chinese|mandarin|cantonese|russian|rus|ukrainian|polish|czech|hungarian|dutch|flemish|danish|swedish|norwegian|finnish|turkish|multi|dual[ ._-]?audio)\b(?![ ._-]?subs?\b)', 'A foreign-language or multi-audio tag after the year, not a subtitle tag and not part of the film title'),
 ('3D After Year', '(?i)(?<=\b(?:19|20)\d{2}\b.*)\b(?:3d|h(?:alf)?[ ._-]?(?:sbs|ou)|sbs)\b', '3D, SBS or over-under tag after the year');

INSERT INTO custom_formats (name, description) VALUES
 ('Foreign or Multi Audio BLOCK', 'Blocks releases tagged with a foreign or multi-language audio track'),
 ('3D BLOCK', 'Blocks 3D releases');

INSERT INTO custom_format_tags (custom_format_name, tag_name) VALUES
 ('Foreign or Multi Audio BLOCK', 'Unwanted'),
 ('3D BLOCK', 'Unwanted');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('Foreign or Multi Audio BLOCK', 'Foreign or Multi', 'release_title', 'all', 0, 1),
 ('3D BLOCK', '3D', 'release_title', 'all', 0, 1);

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('Foreign or Multi Audio BLOCK', 'Foreign or Multi', 'Foreign or Multi Audio After Year'),
 ('3D BLOCK', '3D', '3D After Year');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p Films',    'Foreign or Multi Audio BLOCK', 'radarr', -10000),
 ('4K x265 DV HDR', 'Foreign or Multi Audio BLOCK', 'radarr', -10000),
 ('1080p Films',    '3D BLOCK', 'radarr', -10000),
 ('4K x265 DV HDR', '3D BLOCK', 'radarr', -10000);

UPDATE radarr_media_settings SET propers_repacks = 'doNotPrefer' WHERE name = 'default' AND propers_repacks = 'preferAndUpgrade';
