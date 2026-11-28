-- @operation: update
-- @entity: batch
-- @name: Raise the 1080p film size ceiling to 150 MB/min and block TRaSH's low-quality releases
--
-- Measured 2026-11-28 by running Radarr's interactive search on a fixed random 20% of the
-- unmonitored films (442 of 2,208, seed 20261128), recording every release (about 51,000).
--
-- 1. Size ceiling. In 108 of the 442 films the best release was rejected only for being over the
--    90 MB/min maximum, and 87 of those were TRaSH HD Bluray tier x264 encodes (DON, iFT,
--    hallowed, GeneMige, EbP, playHD, c0kE, NCmt). At 150 MB/min, 89 of the 108 come back, for
--    about 2.8 TB across the whole library. TRaSH itself has no effective ceiling (2000).
--    Bluray-1080p and WEBDL-1080p go to 150. WEBRip-1080p and HDTV-1080p stay at 90: WEBRips
--    above that are rare and usually poor. Only radarr_quality_definitions change; Sonarr's
--    table is separate and untouched.
-- 2. TRaSH LQ groups and LQ release titles (TRaSH-Guides docs/json/radarr/cf lq.json and
--    lq-release-title.json, fetched 2026-11-28) become hard blocks for films. About 70 of TRaSH's
--    101 LQ groups were not caught by Banned Groups or Compact Re-encode Groups. Three are left
--    out on purpose because our own measurements rank them differently: WiKi (house tier, x265
--    Tier 3) and Tigole (x265 Tier 2) from 2026-09-20, and d3g, which the film profile keeps at
--    -800 as a last resort. iVy, PSA and MeGusta are included; they were already -10000.
--    Scores are radarr rows only, because 4K x265 DV HDR also syncs to Sonarr.
-- 3. x264 Bad Source or Oversize leaves 1080p Films. Op 16 removed its size condition, so it only
--    blocked x264 from WEBRip, HDTV, DVD and unknown sources while the same sources in x265 were
--    allowed. In the sample it blocked 3 releases and none would have been picked, so the film
--    profile is now fully codec-neutral. The CF stays for the TV and 4K profiles (score 0 there).

-- ---------------------------------------------------------------- 1. size ceiling

update "radarr_quality_definitions" set "max_size" = 150 where "name" = 'default' and "quality_name" = 'Bluray-1080p' and "max_size" = 90;
update "radarr_quality_definitions" set "max_size" = 150 where "name" = 'default' and "quality_name" = 'WEBDL-1080p'  and "max_size" = 90;

-- ---------------------------------------------------------------- 2. TRaSH LQ

INSERT INTO regular_expressions (name, pattern, description) VALUES
 ('TRaSH LQ Groups', '(?:^(126811)$)|(?:\b(24xHD)\b)|(?:^(41RGB)$)|(?:^(4K4U)$)|(?:^(AOC)$)|(?:^(AROMA)$)|(?:^(aXXo)$)|(?:^(AZAZE)$)|(?:^(BARC0DE)$)|(?:^(BAUCKLEY)$)|(?:^(BdC)$)|(?:^(beAst)$)|(?:^(BTM)$)|(?:^(C1NEM4)$)|(?:^(C4K)$)|(?:^(CDDHD)$)|(?:^(CHAOS)$)|(?:^(CHD)$)|(?:^(CiNE)$)|(?:^(CLEANUP)$)|(?:^(COLLECTiVE)$)|(?:^(CREATiVE24)$)|(?:^(CrEwSaDe)$)|(?:^(CTFOH)$)|(?:^(DDR)$)|(?:^(DNL)$)|(?:^(DRX)$)|(?:^(E)$)|(?:^(EPiC)$)|(?:^(EuReKA)$)|(?:^(FaNGDiNG0)$)|(?:^(Feranki1980)$)|(?:^(FGT)$)|(?:^(FMD)$)|(?:^(FRDS)$)|(?:^(FS)$)|(?:^(FZHD)$)|(?:^(GalaxyRG)$)|(?:^(GHD)$)|(?:^(GPTHD)$)|(?:^(HDHUB4U)$)|(?:^(10bit-)?HDS$)|(?:^(HDT)$)|(?:^(HDTime)$)|(?:^(HDWinG)$)|(?:^(iNTENSO)$)|(?:^(iPlanet)$)|(?:^(iVy)$)|(?:^(jennaortega(UHD)?)$)|(?:^(JFF)$)|(?:^(KC)$)|(?:^(KiNGDOM)$)|(?:^(KIRA)$)|(?:^(L0SERNIGHT)$)|(?:^(LAMA)$)|(?:^(Leffe)$)|(?:^(Liber8)$)|(?:^(LiGaS)$)|(?:^(LUCY)$)|(?:^(MarkII)$)|(?:^(MeGusta)$)|(?:^(Mesc)$)|(?:^(mHD)$)|(?:^(mSD)$)|(?:^(MTeam|MT)$)|(?:^(MySiLU)$)|(?:^(NhaNc3)$)|(?:^(nHD)$)|(?:^(nikt0)$)|(?:NoGr(ou)?p)|(?:^(nSD)$)|(?:^(OFT)$)|(?:Pahe(\.(ph|in))?\b)|(?:^(PATOMiEL)$)|(?:^(PRODJi)$)|(?:^(PSA)$)|(?:^(PTNK)$)|(?:^(RARBG)$)|(?:^(RBB)$)|(?:^(RDN)$)|(?:^(Rifftrax)$)|(?:^(RU4HD)$)|(?:^(SANTi)$)|(?:^(Scene)$)|(?:^(SHD)$)|(?:^(ShieldBearer)$)|(?:^(STUTTERSHIT)$)|(?:^(SUNSCREEN)$)|(?:^(SyncUP)$)|(?:^(TBS)$)|(?:^(TEKNO3D)$)|(?:^(TIKO)$)|(?:^(VISIONPLUSHDR(-X|1000)?)$)|(?:^(WAF)$)|(?:^(x0r)$)|(?:^(YIFY)$)|(?:^(YTS(.(MX|LT|AG))?)$)|(?:^(Zeus)$)', 'TRaSH LQ release groups as of 2026-11-28, minus WiKi, Tigole and d3g which we rank ourselves'),
 ('TRaSH LQ Title 1XBET', '\b(1XBET)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title BEN THE MEN', '\b(BEN[ ._-]THE[ ._-]MEN)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title D3US', '(-D3US|D3US-)', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title EVO (no WEBDL)', '(?<!\bweb[ ._-]?(dl|rip)?\b.*)-(EVO)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title Feranki1980', '\b(Feranki1980)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title GalaxyRG', '\b(GalaxyRG)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title HHWEB (No MA)', '^(?!.*\bMA\b.*\bWEB-?DL\b).*\b(HHWEB)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title jennaortega', '(?<!-)\b(jennaortega(UHD)?)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title PiRaTeS (no WEBDL)', '(?<!\bweb[ ._-]?(dl|rip)?\b.*)-(PiRaTeS)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title R&H', '\b(R&H)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title READ NOTE', '\b(READ(\s|\.)+NOTE)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title SiCFoI + CM4v', '^(?=.*\b(CMv4)\b).*\b(SiCFoI)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title SWTYBLZ', '\b(SWTYBLZ)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title TeeWee', '\b(TeeWee)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title TEKNO3D', '\b(TEKNO3D)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title UnKn0wn (NoRemux)', '(?<!\b(remux).*?)\b(unkn0wn)\b', 'TRaSH LQ release title pattern'),
 ('TRaSH LQ Title Will1869', '\b(Will1869)\b', 'TRaSH LQ release title pattern');

INSERT INTO custom_formats (name, description) VALUES
 ('TRaSH LQ Groups BLOCK', 'TRaSH low-quality release groups'),
 ('TRaSH LQ Title BLOCK',  'TRaSH low-quality release title patterns');

INSERT INTO custom_format_tags (custom_format_name, tag_name) VALUES
 ('TRaSH LQ Groups BLOCK', 'LQ'),
 ('TRaSH LQ Title BLOCK',  'LQ');

INSERT INTO custom_format_conditions (custom_format_name, name, type, arr_type, negate, required) VALUES
 ('TRaSH LQ Groups BLOCK', 'LQ Groups', 'release_group', 'all', 0, 1),
 ('TRaSH LQ Title BLOCK', 'LQ Title 1XBET', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title BEN THE MEN', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title D3US', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title EVO (no WEBDL)', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title Feranki1980', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title GalaxyRG', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title HHWEB (No MA)', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title jennaortega', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title PiRaTeS (no WEBDL)', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title R&H', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title READ NOTE', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title SiCFoI + CM4v', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title SWTYBLZ', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title TeeWee', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title TEKNO3D', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title UnKn0wn (NoRemux)', 'release_title', 'all', 0, 0),
 ('TRaSH LQ Title BLOCK', 'LQ Title Will1869', 'release_title', 'all', 0, 0);

INSERT INTO condition_patterns (custom_format_name, condition_name, regular_expression_name) VALUES
 ('TRaSH LQ Groups BLOCK', 'LQ Groups', 'TRaSH LQ Groups'),
 ('TRaSH LQ Title BLOCK', 'LQ Title 1XBET', 'TRaSH LQ Title 1XBET'),
 ('TRaSH LQ Title BLOCK', 'LQ Title BEN THE MEN', 'TRaSH LQ Title BEN THE MEN'),
 ('TRaSH LQ Title BLOCK', 'LQ Title D3US', 'TRaSH LQ Title D3US'),
 ('TRaSH LQ Title BLOCK', 'LQ Title EVO (no WEBDL)', 'TRaSH LQ Title EVO (no WEBDL)'),
 ('TRaSH LQ Title BLOCK', 'LQ Title Feranki1980', 'TRaSH LQ Title Feranki1980'),
 ('TRaSH LQ Title BLOCK', 'LQ Title GalaxyRG', 'TRaSH LQ Title GalaxyRG'),
 ('TRaSH LQ Title BLOCK', 'LQ Title HHWEB (No MA)', 'TRaSH LQ Title HHWEB (No MA)'),
 ('TRaSH LQ Title BLOCK', 'LQ Title jennaortega', 'TRaSH LQ Title jennaortega'),
 ('TRaSH LQ Title BLOCK', 'LQ Title PiRaTeS (no WEBDL)', 'TRaSH LQ Title PiRaTeS (no WEBDL)'),
 ('TRaSH LQ Title BLOCK', 'LQ Title R&H', 'TRaSH LQ Title R&H'),
 ('TRaSH LQ Title BLOCK', 'LQ Title READ NOTE', 'TRaSH LQ Title READ NOTE'),
 ('TRaSH LQ Title BLOCK', 'LQ Title SiCFoI + CM4v', 'TRaSH LQ Title SiCFoI + CM4v'),
 ('TRaSH LQ Title BLOCK', 'LQ Title SWTYBLZ', 'TRaSH LQ Title SWTYBLZ'),
 ('TRaSH LQ Title BLOCK', 'LQ Title TeeWee', 'TRaSH LQ Title TeeWee'),
 ('TRaSH LQ Title BLOCK', 'LQ Title TEKNO3D', 'TRaSH LQ Title TEKNO3D'),
 ('TRaSH LQ Title BLOCK', 'LQ Title UnKn0wn (NoRemux)', 'TRaSH LQ Title UnKn0wn (NoRemux)'),
 ('TRaSH LQ Title BLOCK', 'LQ Title Will1869', 'TRaSH LQ Title Will1869');

INSERT INTO quality_profile_custom_formats (quality_profile_name, custom_format_name, arr_type, score) VALUES
 ('1080p Films',    'TRaSH LQ Groups BLOCK', 'radarr', -10000),
 ('1080p Films',    'TRaSH LQ Title BLOCK',  'radarr', -10000),
 ('4K x265 DV HDR', 'TRaSH LQ Groups BLOCK', 'radarr', -10000),
 ('4K x265 DV HDR', 'TRaSH LQ Title BLOCK',  'radarr', -10000);

-- ---------------------------------------------------------------- 3. last x264-only rule out of films

DELETE FROM quality_profile_custom_formats
 WHERE quality_profile_name = '1080p Films'
   AND custom_format_name = 'x264 Bad Source or Oversize';
