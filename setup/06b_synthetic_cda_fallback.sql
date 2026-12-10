-- Step 6b (fallback, to do later: only if the S3 stage in 06 isn't ready): synthetic CDA documents.
-- Run this INSTEAD of 06. It creates the same stage name on a Snowflake internal stage, so every
-- Chapter 5 prompt works unchanged. The documents are synthetic (chapter5/synthetic_cda), so they
-- can live on a laptop and be uploaded from one.

USE ROLE ACCOUNTADMIN;

CREATE DATABASE IF NOT EXISTS HACKATHON_DOCS
  COMMENT = 'Governed agent hackathon: CDA documents for Chapter 5 (synthetic fallback)';
CREATE SCHEMA IF NOT EXISTS HACKATHON_DOCS.CDA;

CREATE FILE FORMAT IF NOT EXISTS HACKATHON_DOCS.CDA.CDA_XML
  TYPE = XML
  COMMENT = 'One CDA document per file';

-- Server side encryption so AI functions can read the files too.
CREATE STAGE IF NOT EXISTS HACKATHON_DOCS.CDA.CDA_STAGE
  DIRECTORY = (ENABLE = TRUE)
  ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
  FILE_FORMAT = HACKATHON_DOCS.CDA.CDA_XML
  COMMENT = 'Synthetic CDA documents (fallback for the S3 stage)';

-- Upload the files, either way:
--   a) Snowsight: open the stage HACKATHON_DOCS.CDA.CDA_STAGE in the object explorer and add files.
--      Upload chapter5/synthetic_cda/documents/*.xml to the root, and notes/*.txt to a notes/ folder.
--   b) Snowflake CLI, from the repo root:
--      snow sql -q "PUT file://chapter5/synthetic_cda/documents/*.xml @HACKATHON_DOCS.CDA.CDA_STAGE AUTO_COMPRESS=FALSE OVERWRITE=TRUE"
--      snow sql -q "PUT file://chapter5/synthetic_cda/documents/notes/*.txt @HACKATHON_DOCS.CDA.CDA_STAGE/notes AUTO_COMPRESS=FALSE OVERWRITE=TRUE"

ALTER STAGE HACKATHON_DOCS.CDA.CDA_STAGE REFRESH;

-- Participants: read only. Internal stages use READ (WRITE is a separate privilege, not granted).
GRANT USAGE ON DATABASE HACKATHON_DOCS TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON SCHEMA HACKATHON_DOCS.CDA TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON FILE FORMAT HACKATHON_DOCS.CDA.CDA_XML TO ROLE HACKATHON_PARTICIPANT;
GRANT READ ON STAGE HACKATHON_DOCS.CDA.CDA_STAGE TO ROLE HACKATHON_PARTICIPANT;

-- Same as 06: temporary parser functions in the sandbox, and AI functions in worksheets.
GRANT CREATE FUNCTION ON SCHEMA HACKATHON_SANDBOX.SCRATCH TO ROLE HACKATHON_PARTICIPANT;
GRANT USE AI FUNCTIONS ON ACCOUNT TO ROLE HACKATHON_PARTICIPANT;

-- Check: 16 XML documents and 1 text note.
SELECT SPLIT_PART(relative_path, '.', -1) AS file_type, COUNT(*) AS files
FROM DIRECTORY(@HACKATHON_DOCS.CDA.CDA_STAGE)
GROUP BY 1;

-- Rollback: DROP DATABASE HACKATHON_DOCS;
