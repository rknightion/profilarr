-- @operation: update
-- @entity: batch
-- @name: Make the 1080p film profile codec-neutral and harden it for the LG C2
--
-- Decision 2026-11-28 (Rob), reversing the 2026-09-20 x265-only rule for 1080p films. Evidence
-- from 1,700 Tautulli plays on the LG OLED65C24LA since 2022:
--   - x264 in MKV direct-plays as reliably as HEVC (271 plays with DD+, AAC or AC3, averaging
--     34-71 minutes). Ryan's Fire TV (Vega OS "Kepler" Plex app) has no HEVC profile at all, so
--     every x265 title was a full transcode to H.264 at about 20 Mb/s.
--   - Dolby Vision without an HDR10 fallback (profile 5) failed on 4 of 5 plays in 2025.
--   - DTS is unsupported on the C2 in any form. Plex's DTS-to-AAC Direct Stream mostly worked in
--     2023 but 3 of 4 plays in 2025 ended within 3 minutes; DTS wrongly sent as direct play always
--     fails.
--
-- What changes, films only. The TV profile is not touched, and the 4K profile is synced to Sonarr
-- as well, so every 4K change below is a radarr row with the sonarr value left as it was.
--
-- 1. '1080p x265 Compact' is renamed '1080p Films'. The rename cascades through every PCD table.
--    Outside the PCD, Profilarr's arr_sync_quality_profiles row and the Radarr profile itself are
--    renamed by hand in the same change so the Radarr profile keeps its id (Seerr and the import
--    lists refer to it by id).
-- 2. Codec penalties and bonuses go from the 1080p profile: x264 Codec -600, x264 Untrusted Group
--    -10000, No x265 Detected -200 and x265 HEVC +100. Ranking is now by source and group only.
-- 3. x264 Bad Source or Oversize loses its 10 GiB size condition; the quality definitions'
--    90 MB/min ceiling (about 10.5 GB for a 2-hour film) applies to every codec alike. The source
--    part stays: x264 from WEBRip, HDTV, DVD and unknown sources is still blocked. The CF keeps
--    its name so Radarr does not end up with an orphaned copy.
-- 4. TRaSH's HD Bluray and WEB tiers are added, from TRaSH-Guides docs/json/radarr/cf as last
--    changed 2026-08-23, with TRaSH's own conditions (HD Bluray: Bluray source, not remux, not
--    2160p; WEB: WEB-DL or WEBRip). Groups already on our ladder keep their current tier and are
--    left out of these lists so their scores do not stack: HONE, HiDt, NTb, SPHD, BYNDR, CMRG,
--    FLUX, Kitsune, TEPES, MZABI, playWEB, SMURF and RAWR (house tier). Flights is in Banned
--    Groups and stays out. Scores slot into the existing radarr ladder:
--      HD Bluray Tier 01  600  = x265 Tier 1 (HONE)
--      HD Bluray Tier 02  550  = x265 Tier 2
--      HD Bluray Tier 03  500  = x265 Tier 3 (the WEB-DL source groups)
--      WEB Tier 01        500  = x265 Tier 3
--      WEB Tier 02        450  = x265 Tier 4
--      WEB Tier 03        400  = x265 Tier 5
-- 5. DV No Fallback P5 AVOID goes from -300 to -10000 on both film profiles (radarr rows only).
-- 6. DTS All AVOID goes from -300 to -700 for radarr on both film profiles, so any non-DTS
--    release from a ranked group outscores a DTS one without DTS-only Blu-rays being rejected.
--    The sonarr value stays at -300.
--
-- Delete-then-insert throughout rather than guarded UPDATEs: a guarded UPDATE that matches
-- nothing completes silently (same rationale as ops 8 and 14).

-- ---------------------------------------------------------------- 1. rename

-- The child tables are renamed explicitly. ON UPDATE CASCADE only fires when foreign_keys is on,
-- and a replay with it off would otherwise leave every child row pointing at the old name. With
-- it on, the cascade does the work first and these UPDATEs match nothing.

UPDATE quality_profiles
   SET name = '1080p Films',
       description = '1080p films, codec-neutral, ranked by source and release group; tuned for the LG C2'
 WHERE name = '1080p x265 Compact';

UPDATE quality_groups                 SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';
UPDATE quality_group_members          SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';
UPDATE quality_profile_qualities      SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';
UPDATE quality_profile_custom_formats SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';
UPDATE quality_profile_tags           SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';
UPDATE quality_profile_languages      SET quality_profile_name = '1080p Films' WHERE quality_profile_name = '1080p x265 Compact';

-- ---------------------------------------------------------------- 2. codec terms out of 1080p

DELETE FROM quality_profile_custom_formats
 WHERE quality_profile_name = '1080p Films'
   AND custom_format_name IN ('x264 Codec', 'x264 Untrusted Group', 'No x265 Detected', 'x265 HEVC');

-- ---------------------------------------------------------------- 3. drop the x264 10 GiB cap

-- Child row first, for the same foreign_keys reason as above.
DELETE FROM condition_sizes
 WHERE custom_format_name = 'x264 Bad Source or Oversize' AND condition_name = 'Over 10 GiB';
DELETE FROM custom_format_conditions
 WHERE custom_format_name = 'x264 Bad Source or Oversize' AND name = 'Over 10 GiB';

UPDATE custom_formats
   SET description = 'x264 from a source below WEB-DL/Bluray (WEBRip, HDTV, DVD, unknown and pre-release). The size cap was removed in op 16.'
 WHERE name = 'x264 Bad Source or Oversize';

-- ---------------------------------------------------------------- 4. TRaSH HD Bluray and WEB tiers

INSERT INTO regular_expressions (name, pattern, description) VALUES
 ('HD Bluray Tier 01 Groups', '^(ATELiER|BBQ|BMF|c0kE|Chotab|CRiSC|CtrlHD|D-Z0N3|Dariush|decibeL|DON|EbP|EDPH|Geek|LolHD|NCmt|PTer|TayTO|TDD|TnP|VietHD|ZQ|ZoroSenpai)$', 'TRaSH HD Bluray Tier 01 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers'),
 ('HD Bluray Tier 02 Groups', '^(EA|HiSD|iFT|QOQ|SA89|sbR|SoLaR)$', 'TRaSH HD Bluray Tier 02 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers'),
 ('HD Bluray Tier 03 Groups', '^(BHDStudio|hallowed|HiFi|LoRD|playHD|W4NK3R)$', 'TRaSH HD Bluray Tier 03 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers'),
 ('WEB Tier 01 Groups', '^(ABBIE|AJP69|APEX|PAXA|PEXA|XEPA|BLUTONiUM|CRFW|CRUD|GNOME|KiNGS|MADSKY|NOSiViD|NTG|SiC|TheFarm|ZoroSenpai)$', 'TRaSH WEB Tier 01 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers'),
 ('WEB Tier 02 Groups', '^(dB|MiU|monkee|PHOENiX|SbR|TOMMY|XEBEC|4KBEC|CEBEX)$', 'TRaSH WEB Tier 02 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers'),
 ('WEB Tier 03 Groups', '^(BLOOM|Dooky|FIEND|GNOMiSSiON|NINJACENTRAL|NPMS|ROCCaT|SiGMA|SLiGNOME|SwAgLaNdEr)$', 'TRaSH WEB Tier 03 groups as of 2026-08-23, minus groups already ranked in the x265 or house tiers');

INSERT INTO custom_formats (name, description) VALUES
 ('HD Bluray Tier 01', 'TRaSH HD Bluray Tier 01 (Bluray encode, not remux, not 2160p), codec-neutral'),
 ('HD Bluray Tier 02', 'TRaSH HD Bluray Tier 02 (Bluray encode, not remux, not 2160p), codec-neutral'),
 ('HD Bluray Tier 03', 'TRaSH HD Bluray Tier 03 (Bluray encode, not remux, not 2160p), codec-neutral'),
 ('WEB Tier 01', 'TRaSH WEB Tier 01 (WEB-DL or WEBRip), codec-neutral'),
 ('WEB Tier 02', 'TRaSH WEB Tier 02 (WEB-DL or WEBRip), codec-neutral'),
 ('WEB Tier 03', 'TRaSH WEB Tier 03 (WEB-DL or WEBRip), codec-neutral');

INSERT INTO custom_format_tags (custom_format_name, tag_name) VALUES
 ('HD Bluray Tier 01', 'Release Group'),
 ('HD Bluray Tier 02', 'Release Group'),
 ('HD Bluray Tier 03', 'Release Group'),
 ('WEB Tier 01', 'Release Group'),
 ('WEB Tier 02', 'Release Group'),
 ('WEB Tier 03', 'Release Group');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('HD Bluray Tier 01', 'Groups', 'release_group', 'all', 0, 1),
 ('HD Bluray Tier 01', 'Bluray', 'source', 'all', 0, 1),
 ('HD Bluray Tier 01', 'Not Remux', 'quality_modifier', 'radarr', 1, 1),
 ('HD Bluray Tier 01', 'Not 2160p', 'resolution', 'all', 1, 1),
 ('HD Bluray Tier 02', 'Groups', 'release_group', 'all', 0, 1),
 ('HD Bluray Tier 02', 'Bluray', 'source', 'all', 0, 1),
 ('HD Bluray Tier 02', 'Not Remux', 'quality_modifier', 'radarr', 1, 1),
 ('HD Bluray Tier 02', 'Not 2160p', 'resolution', 'all', 1, 1),
 ('HD Bluray Tier 03', 'Groups', 'release_group', 'all', 0, 1),
 ('HD Bluray Tier 03', 'Bluray', 'source', 'all', 0, 1),
 ('HD Bluray Tier 03', 'Not Remux', 'quality_modifier', 'radarr', 1, 1),
 ('HD Bluray Tier 03', 'Not 2160p', 'resolution', 'all', 1, 1),
 ('WEB Tier 01', 'Groups', 'release_group', 'all', 0, 1),
 ('WEB Tier 01', 'WEBDL', 'source', 'all', 0, 0),
 ('WEB Tier 01', 'WEBRip', 'source', 'all', 0, 0),
 ('WEB Tier 02', 'Groups', 'release_group', 'all', 0, 1),
 ('WEB Tier 02', 'WEBDL', 'source', 'all', 0, 0),
 ('WEB Tier 02', 'WEBRip', 'source', 'all', 0, 0),
 ('WEB Tier 03', 'Groups', 'release_group', 'all', 0, 1),
 ('WEB Tier 03', 'WEBDL', 'source', 'all', 0, 0),
 ('WEB Tier 03', 'WEBRip', 'source', 'all', 0, 0);

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('HD Bluray Tier 01', 'Groups', 'HD Bluray Tier 01 Groups'),
 ('HD Bluray Tier 02', 'Groups', 'HD Bluray Tier 02 Groups'),
 ('HD Bluray Tier 03', 'Groups', 'HD Bluray Tier 03 Groups'),
 ('WEB Tier 01', 'Groups', 'WEB Tier 01 Groups'),
 ('WEB Tier 02', 'Groups', 'WEB Tier 02 Groups'),
 ('WEB Tier 03', 'Groups', 'WEB Tier 03 Groups');

INSERT INTO condition_sources (custom_format_name, condition_name, source) VALUES
 ('HD Bluray Tier 01', 'Bluray', 'bluray'),
 ('HD Bluray Tier 02', 'Bluray', 'bluray'),
 ('HD Bluray Tier 03', 'Bluray', 'bluray'),
 ('WEB Tier 01', 'WEBDL', 'web_dl'),
 ('WEB Tier 01', 'WEBRip', 'webrip'),
 ('WEB Tier 02', 'WEBDL', 'web_dl'),
 ('WEB Tier 02', 'WEBRip', 'webrip'),
 ('WEB Tier 03', 'WEBDL', 'web_dl'),
 ('WEB Tier 03', 'WEBRip', 'webrip');

INSERT INTO condition_quality_modifiers (custom_format_name, condition_name, quality_modifier) VALUES
 ('HD Bluray Tier 01', 'Not Remux', 'remux'),
 ('HD Bluray Tier 02', 'Not Remux', 'remux'),
 ('HD Bluray Tier 03', 'Not Remux', 'remux');

INSERT INTO condition_resolutions (custom_format_name, condition_name, resolution) VALUES
 ('HD Bluray Tier 01', 'Not 2160p', '2160p'),
 ('HD Bluray Tier 02', 'Not 2160p', '2160p'),
 ('HD Bluray Tier 03', 'Not 2160p', '2160p');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p Films', 'HD Bluray Tier 01', 'radarr', 600),
 ('1080p Films', 'HD Bluray Tier 02', 'radarr', 550),
 ('1080p Films', 'HD Bluray Tier 03', 'radarr', 500),
 ('1080p Films', 'WEB Tier 01', 'radarr', 500),
 ('1080p Films', 'WEB Tier 02', 'radarr', 450),
 ('1080p Films', 'WEB Tier 03', 'radarr', 400);

-- ---------------------------------------------------------------- 5. block DV profile 5 for films

DELETE FROM quality_profile_custom_formats
 WHERE quality_profile_name IN ('1080p Films', '4K x265 DV HDR')
   AND custom_format_name = 'DV No Fallback P5 AVOID'
   AND arr_type = 'radarr';

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p Films',    'DV No Fallback P5 AVOID', 'radarr', -10000),
 ('4K x265 DV HDR', 'DV No Fallback P5 AVOID', 'radarr', -10000);

-- ---------------------------------------------------------------- 6. heavier DTS penalty for films

DELETE FROM quality_profile_custom_formats
 WHERE quality_profile_name IN ('1080p Films', '4K x265 DV HDR')
   AND custom_format_name = 'DTS All AVOID';

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p Films',    'DTS All AVOID', 'radarr', -700),
 ('1080p Films',    'DTS All AVOID', 'sonarr', -300),
 ('4K x265 DV HDR', 'DTS All AVOID', 'radarr', -700),
 ('4K x265 DV HDR', 'DTS All AVOID', 'sonarr', -300);
