-- Instructor worksheet. Run selected blocks, not the entire file.
-- Replace placeholders through your approved deployment workflow.
USE ROLE ACCOUNTADMIN;
CREATE DATABASE IF NOT EXISTS AI_AGENTS_LAB;
CREATE SCHEMA IF NOT EXISTS AI_AGENTS_LAB.MCP;

CREATE API INTEGRATION DATAEXPERT_MCP_INTEGRATION
  API_PROVIDER = external_mcp
  API_ALLOWED_PREFIXES = ('https://dataexpert.io/api/v1/mcp')
  API_USER_AUTHENTICATION = (
    TYPE = OAUTH2
    OAUTH_CLIENT_ID = 'snowflake-cortex'
    OAUTH_CLIENT_SECRET = 'sk-de-YOUR_KEY'
    OAUTH_AUTHORIZATION_ENDPOINT = 'https://dataexpert.io/api/v1/mcp-oauth/authorize'
    OAUTH_TOKEN_ENDPOINT = 'https://dataexpert.io/api/v1/mcp-oauth/token'
    OAUTH_CLIENT_AUTH_METHOD = CLIENT_SECRET_BASIC
    OAUTH_REFRESH_TOKEN_VALIDITY = 86400
  )
  ENABLED = TRUE;

CREATE EXTERNAL MCP SERVER BOOTCAMP.ZACHWILSON_PRIVATE.DATAEXPERT_MCP
  WITH DISPLAY_NAME = 'DataExpert Blog <your name>'
  URL = 'https://dataexpert.io/api/v1/mcp'
  API_INTEGRATION = DATAEXPERT_MCP_INTEGRATION;

-- GitHub: prefer the read-only catalog setup in INSTRUCTOR.md.
-- Manual OAuth template below. Uncomment only if you have an approved app
-- compatible with GitHub's remote MCP and can test tool discovery and a read.
-- Callback: https://identity.snowflake.com/oauth2/callback
/*
CREATE API INTEGRATION GITHUB_MCP_INTEGRATION
  API_PROVIDER = external_mcp
  API_ALLOWED_PREFIXES = ('https://api.githubcopilot.com/mcp/x/repos/readonly')
  API_USER_AUTHENTICATION = (
    TYPE = OAUTH2
    OAUTH_CLIENT_ID = 'REPLACE_WITH_GITHUB_OAUTH_CLIENT_ID'
    OAUTH_CLIENT_SECRET = 'REPLACE_WITH_GITHUB_OAUTH_CLIENT_SECRET'
    OAUTH_AUTHORIZATION_ENDPOINT = 'https://github.com/login/oauth/authorize'
    OAUTH_TOKEN_ENDPOINT = 'https://github.com/login/oauth/access_token'
    OAUTH_CLIENT_AUTH_METHOD = CLIENT_SECRET_POST
    OAUTH_REFRESH_TOKEN_VALIDITY = 86400
  )
  ENABLED = TRUE;

CREATE EXTERNAL MCP SERVER AI_AGENTS_LAB.MCP.GITHUB_MCP
  WITH DISPLAY_NAME = 'GitHub Repositories (Read Only)'
  URL = 'https://api.githubcopilot.com/mcp/x/repos/readonly'
  API_INTEGRATION = GITHUB_MCP_INTEGRATION;
*/

SHOW EXTERNAL MCP SERVERS IN SCHEMA AI_AGENTS_LAB.MCP;
DESCRIBE EXTERNAL MCP SERVER AI_AGENTS_LAB.MCP.DATAEXPERT_MCP;
-- Substitute the catalog server name if different:
-- DESCRIBE EXTERNAL MCP SERVER AI_AGENTS_LAB.MCP.GITHUB_MCP;
