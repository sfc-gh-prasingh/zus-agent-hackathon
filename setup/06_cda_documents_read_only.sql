-- Step 6 (to do later: run at a break before Chapter 5): read only access to CDA documents in S3.
-- Docs: https://docs.snowflake.com/en/user-guide/data-load-s3-config-storage-integration
--
-- Three separate layers keep the documents read only:
--   1. AWS: the IAM role can read and list one prefix, and has no put or delete permission.
--   2. Snowflake grants: participants get USAGE on one stage, not on the storage integration,
--      so they can't point a new stage at the bucket.
--   3. Agent ceiling: the stage lives outside HACKATHON_SANDBOX, so an agent session can't
--      unload to it, remove files from it or create stages next to it, whatever the grants say.
--      (Dry run, December 2026: all three were refused with "Restricted session scope ...
--      does not include WRITE access to STAGE".)
-- Layer 1 matters most for an external stage: USAGE on an external stage covers unloading
-- too, so Snowflake grants alone don't stop a person's own worksheet from writing.
--
-- No document is copied into Snowflake. The stage and directory table point at the files in place.

-- ---------------------------------------------------------------------------
-- AWS side (AWS admin, in the console), before running anything below:
--
-- a) IAM policy, read only, one prefix:
--   {
--     "Version": "2012-10-17",
--     "Statement": [
--       { "Effect": "Allow",
--         "Action": ["s3:GetObject", "s3:GetObjectVersion"],
--         "Resource": "arn:aws:s3:::<CDA_BUCKET>/<CDA_PREFIX>/*" },
--       { "Effect": "Allow",
--         "Action": ["s3:ListBucket", "s3:GetBucketLocation"],
--         "Resource": "arn:aws:s3:::<CDA_BUCKET>",
--         "Condition": { "StringLike": { "s3:prefix": ["<CDA_PREFIX>/*"] } } }
--     ]
--   }
-- b) IAM role with that policy. Trusted entity: another AWS account (your own ID for now),
--    "Require external ID" with a placeholder such as 0000. Record the role ARN.
-- c) After DESC INTEGRATION below, edit the role's trust policy with the two values it shows.
-- ---------------------------------------------------------------------------

USE ROLE ACCOUNTADMIN;

CREATE STORAGE INTEGRATION IF NOT EXISTS CDA_DOCS_READ_ONLY
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = '<CDA_IAM_ROLE_ARN>'
  STORAGE_ALLOWED_LOCATIONS = ('s3://<CDA_BUCKET>/<CDA_PREFIX>/')
  COMMENT = 'Governed agent hackathon: read only CDA documents';

-- Copy STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID into the IAM role's trust policy (step c).
DESC INTEGRATION CDA_DOCS_READ_ONLY;

-- The stage lives in its own database, outside the sandbox, so the agent ceiling blocks writes to it.
CREATE DATABASE IF NOT EXISTS HACKATHON_DOCS
  COMMENT = 'Governed agent hackathon: read only pointer to CDA documents in S3. Holds no copies';
CREATE SCHEMA IF NOT EXISTS HACKATHON_DOCS.CDA;

CREATE FILE FORMAT IF NOT EXISTS HACKATHON_DOCS.CDA.CDA_XML
  TYPE = XML
  COMMENT = 'One CDA document per file';

CREATE STAGE IF NOT EXISTS HACKATHON_DOCS.CDA.CDA_STAGE
  STORAGE_INTEGRATION = CDA_DOCS_READ_ONLY
  URL = 's3://<CDA_BUCKET>/<CDA_PREFIX>/'
  DIRECTORY = (ENABLE = TRUE)
  FILE_FORMAT = HACKATHON_DOCS.CDA.CDA_XML
  COMMENT = 'Read only CDA documents';

-- Populate the file listing. Rerun before Chapter 5 if new files landed.
ALTER STAGE HACKATHON_DOCS.CDA.CDA_STAGE REFRESH;

-- Check the AWS side. With a read only role, expect write and delete to fail; list should succeed.
SELECT SYSTEM$VALIDATE_STORAGE_INTEGRATION(
  'CDA_DOCS_READ_ONLY', 's3://<CDA_BUCKET>/<CDA_PREFIX>/', 'snowflake_validation_test.txt', 'all');

-- Participants: read the stage and use the file format. No USAGE on the integration.
GRANT USAGE ON DATABASE HACKATHON_DOCS TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON SCHEMA HACKATHON_DOCS.CDA TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON FILE FORMAT HACKATHON_DOCS.CDA.CDA_XML TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON STAGE HACKATHON_DOCS.CDA.CDA_STAGE TO ROLE HACKATHON_PARTICIPANT;

-- Chapter 5 has CoCo write a temporary parser function in the sandbox. The agent ceiling allows
-- temporary functions there and running sandbox functions; it refuses permanent ones.
GRANT CREATE FUNCTION ON SCHEMA HACKATHON_SANDBOX.SCRATCH TO ROLE HACKATHON_PARTICIPANT;

-- AI functions (AI_EXTRACT, AI_PARSE_DOCUMENT, AI_COMPLETE) for participants' own worksheets.
-- Some accounts need this account level grant; the error message says so if yours does.
GRANT USE AI FUNCTIONS ON ACCOUNT TO ROLE HACKATHON_PARTICIPANT;

-- AI functions inside agent sessions: blocked by the agent ceiling by default. A scope entry for
-- them is in preview (it must be enabled for the account before it takes effect):
--   CREATE OR ALTER RESTRICTED SESSION SCOPE HACKATHON_SANDBOX.GOVERNANCE.AGENT_READ_SANDBOX_WRITE AS $$
--   ...the definition from 02, plus:
--       - privileges: [use ai functions]
--         account: [all]
--   $$;
-- Default for the hackathon: leave it out, and run AI functions yourself in a worksheet.

-- Check: the file listing shows documents (counts only).
SELECT COUNT(*) AS files, SUM(size) AS bytes, MAX(last_modified) AS newest
FROM DIRECTORY(@HACKATHON_DOCS.CDA.CDA_STAGE);

-- Rollback (after the hackathon):
--   DROP DATABASE HACKATHON_DOCS;
--   DROP STORAGE INTEGRATION CDA_DOCS_READ_ONLY;
--   REVOKE USE AI FUNCTIONS ON ACCOUNT FROM ROLE HACKATHON_PARTICIPANT;
--   Then delete the IAM role and policy in AWS.
