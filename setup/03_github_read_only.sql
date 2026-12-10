-- Step 3: GitHub read only for CoCo mode (already configured; verify only).
-- The CoCo GitHub integration (Preview) checks every git push, REST write and GraphQL
-- mutation against API_WRITE_ALLOWED_PREFIXES in the Snowflake sandbox proxy.
-- An empty list means no writes, even when the GitHub App and the user have write access.

USE ROLE ACCOUNTADMIN;

SHOW SECURITY INTEGRATIONS LIKE '%GITHUB%';

-- Confirm API_READ_ALLOWED_PREFIXES lists the org and API_WRITE_ALLOWED_PREFIXES is empty.
DESC SECURITY INTEGRATION <github_integration_name>;

-- Only if the write list isn't empty. Use empty parentheses, not an empty string.
-- ALTER SECURITY INTEGRATION <github_integration_name> SET
--   API_READ_ALLOWED_PREFIXES = ('https://github.com/<GITHUB_ORG>/')
--   API_WRITE_ALLOWED_PREFIXES = ();
