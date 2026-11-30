-- @operation: update
-- @entity: regular_expression
-- @name: Also block DUAL, 2Audio and 3Audio tags
--
-- Plain DUAL (Hindi-first) and HDSWEB 2Audio/3Audio (Chinese-first) releases passed op 23.

UPDATE regular_expressions
   SET pattern = '(?i)(?<=\b(?:19|20)\d{2}\b.*)\b(?:german|french|truefrench|vff|vfq|vf2|vfi|vostfr|italian|ita|spanish|castellano|latino|portuguese|hindi|tamil|telugu|malayalam|korean|japanese|chinese|mandarin|cantonese|russian|rus|ukrainian|polish|czech|hungarian|dutch|flemish|danish|swedish|norwegian|finnish|turkish|multi|dual(?:[ ._-]?audio)?|[2-9][ ._-]?audios?)\b(?![ ._-]?subs?\b)'
 WHERE name = 'Foreign or Multi Audio After Year'
   AND pattern = '(?i)(?<=\b(?:19|20)\d{2}\b.*)\b(?:german|french|truefrench|vff|vfq|vf2|vfi|vostfr|italian|ita|spanish|castellano|latino|portuguese|hindi|tamil|telugu|malayalam|korean|japanese|chinese|mandarin|cantonese|russian|rus|ukrainian|polish|czech|hungarian|dutch|flemish|danish|swedish|norwegian|finnish|turkish|multi|dual[ ._-]?audio)\b(?![ ._-]?subs?\b)';
