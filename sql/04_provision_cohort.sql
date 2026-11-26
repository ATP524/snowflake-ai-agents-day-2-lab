-- Instructor worksheet: provisions all 53 existing Snowflake users.
-- Run after creating the AI_AGENTS_LAB database, MCP schema, and connectors.
-- 1. Replace COMPUTE_WH if students will use a different lab warehouse.
-- 2. After provisioning, run the connector grants separately using the
--    actual deployed server and integration names. Skip unavailable connectors.
-- 3. Use a fresh lab namespace, or audit existing roles, schemas, and future
--    grants before reusing them. This worksheet does not revoke existing grants.
-- Run in one Snowsight worksheet/session. No users or agents are created.

USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES NONE;
USE WAREHOUSE COMPUTE_WH;

CREATE OR REPLACE TEMPORARY TABLE DAY2_COHORT_53_ROSTER AS
SELECT column1::VARCHAR AS roster_name
FROM VALUES
    ('chrisgalvan444446691'),
    ('karine'),
    ('BKeeling25'),
    ('sanciavad65055'),
    ('michaellivshutz75775'),
    ('ctrera47268'),
    ('bruno'),
    ('murongsophiecui76616'),
    ('deepaksrini8486427'),
    ('likhithgunjal49358'),
    ('kanwalsehmbey60899'),
    ('isangwanrahul'),
    ('himanisingh201152652'),
    ('drscarbro88043'),
    ('dataexpertzach'),
    ('tyagib'),
    ('riya16647'),
    ('pravinpingat'),
    ('jennysomoza9912497'),
    ('bilalahmed252719296'),
    ('ramanjys'),
    ('zahmed333'),
    ('jsjchow2371341'),
    ('debjyoti41942676'),
    ('aposteriori186197'),
    ('morcosandrewm44629'),
    ('riyabhurserb35355'),
    ('sergioaldairclavijo51997'),
    ('momo98'),
    ('ayushiawadhiya1299829'),
    ('Sarika'),
    ('caseycodes'),
    ('rehansawant12240'),
    ('gadeaditya16783'),
    ('raghu'),
    ('zachwilson'),
    ('shashankemani'),
    ('testingdataexpert52688'),
    ('iricehill733600'),
    ('jgooch40847'),
    ('iosman94684'),
    ('oebisong54314'),
    ('ATP524'),
    ('mparuna27024'),
    ('yimu'),
    ('marc4data56736'),
    ('nickthies3asadad'),
    ('mana'),
    ('robincgraves25414'),
    ('jabhiram760592'),
    ('chaiwithjai'),
    ('rienavoir33479636'),
    ('jure');

SHOW USERS;


SELECT name AS user_object_name, login_name, disabled
FROM SNOWFLAKE.ACCOUNT_USAGE.USERS
WHERE deleted_on IS NULL
ORDER BY UPPER(name), name;

CREATE OR REPLACE TEMPORARY TABLE DAY2_COHORT_53_MAPPING AS
SELECT r.roster_name,
       COUNT(DISTINCT u.name) AS match_count,
       MIN(u.name) AS user_object_name,
       'AI_AGENTS_' || UPPER(r.roster_name) AS student_role,
       'AI_AGENTS_LAB.' || UPPER(r.roster_name) AS student_schema,
       UPPER(r.roster_name) || '_PRIVATE' AS private_schema_name
FROM DAY2_COHORT_53_ROSTER AS r
         LEFT JOIN SNOWFLAKE.ACCOUNT_USAGE.USERS u
                   ON UPPER(u.name) = UPPER(r.roster_name)
GROUP BY r.roster_name;

-- Review this mapping before running the block below. The grant targets the
-- exact Snowflake user object name, even if the roster matched the login name.
SELECT *
FROM DAY2_COHORT_53_MAPPING
ORDER BY match_count, roster_name;

-- Before provisioning, confirm BOOTCAMP has no future schema grants that
-- would expose the new private schemas to a shared role.
SHOW FUTURE GRANTS IN DATABASE BOOTCAMP;

EXECUTE IMMEDIATE $$
DECLARE
    invalid_roster EXCEPTION (-20053, 'Expected 53 unique users with one exact mapping each. Review DAY2_COHORT_53_MAPPING. No provisioning statements ran.');
    roster_size INTEGER;
    matched_size INTEGER;
    distinct_users INTEGER;
    valid_roles INTEGER;
    cmd VARCHAR;
    quoted_user VARCHAR;
    role_name VARCHAR;
    schema_name VARCHAR;
    private_schema_name VARCHAR;
    existing_private_schemas INTEGER;
    new_private_schemas INTEGER DEFAULT 0;
    students CURSOR FOR
        SELECT user_object_name, student_role, student_schema, private_schema_name
        FROM DAY2_COHORT_53_MAPPING
        ORDER BY roster_name;
BEGIN
    SELECT COUNT(*),
           COUNT_IF(match_count = 1),
           COUNT(DISTINCT user_object_name),
           COUNT_IF(REGEXP_LIKE(roster_name, '[A-Za-z][A-Za-z0-9_]*'))
      INTO :roster_size, :matched_size, :distinct_users, :valid_roles
    FROM DAY2_COHORT_53_MAPPING;

    IF (roster_size <> 53 OR matched_size <> 53
        OR distinct_users <> 53 OR valid_roles <> 53) THEN
        RAISE invalid_roster;
    END IF;

    -- Shared prerequisites: personal roles inherit these. Keep privileges
    -- on student schemas and agents out of both shared roles.
    CREATE ROLE IF NOT EXISTS AI_AGENTS_MCP_ACCESS;
    GRANT DATABASE ROLE SNOWFLAKE.CORTEX_AGENT_USER TO ROLE AI_AGENTS_MCP_ACCESS;
    GRANT USAGE ON DATABASE AI_AGENTS_LAB TO ROLE AI_AGENTS_MCP_ACCESS;
    GRANT USAGE ON SCHEMA AI_AGENTS_LAB.MCP TO ROLE AI_AGENTS_MCP_ACCESS;

    cmd := 'GRANT USAGE ON WAREHOUSE "' ||
        REPLACE(CURRENT_WAREHOUSE(), '"', '""') ||
        '" TO ROLE AI_AGENTS_MCP_ACCESS';
    EXECUTE IMMEDIATE :cmd;

    FOR student IN students DO
        role_name := student.student_role;
        schema_name := student.student_schema;
        quoted_user := '"' || REPLACE(student.user_object_name, '"', '""') || '"';

        cmd := 'CREATE ROLE IF NOT EXISTS ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'CREATE SCHEMA IF NOT EXISTS ' || schema_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT ROLE AI_AGENTS_MCP_ACCESS TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT ROLE ALL_USERS_ROLE TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT USAGE ON SCHEMA ' || schema_name || ' TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT CREATE AGENT ON SCHEMA ' || schema_name || ' TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT CREATE PROCEDURE ON SCHEMA ' || schema_name || ' TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT ROLE ' || role_name || ' TO ROLE SYSADMIN';
        EXECUTE IMMEDIATE :cmd;
        cmd := 'GRANT USAGE ON DATABASE BOOTCAMP TO ROLE ' || role_name;
        EXECUTE IMMEDIATE :cmd;

        private_schema_name := student.private_schema_name;
        SELECT COUNT(*) INTO :existing_private_schemas
        FROM BOOTCAMP.INFORMATION_SCHEMA.SCHEMATA AS s
        WHERE s.schema_name = :private_schema_name;

        -- Never take over a pre-existing schema automatically. Review its
        -- owner and grants in the audit query after this block.
        IF (existing_private_schemas = 0) THEN
            cmd := 'CREATE SCHEMA BOOTCAMP.' || private_schema_name;
            EXECUTE IMMEDIATE :cmd;
            cmd := 'GRANT OWNERSHIP ON SCHEMA BOOTCAMP.' || private_schema_name ||
                   ' TO ROLE ' || role_name;
            EXECUTE IMMEDIATE :cmd;
            new_private_schemas := new_private_schemas + 1;
        END IF;

        cmd := 'GRANT ROLE ' || role_name || ' TO USER ' || quoted_user;
        EXECUTE IMMEDIATE :cmd;
    END FOR;

    RETURN 'Provisioned 53 personal roles and lab schemas; created and assigned ' ||
           new_private_schemas || ' new BOOTCAMP private schemas.';
END;
$$;

-- Connector access: run the relevant pairs after confirming the deployed
-- names. If DataExpert was created with a suffix, substitute that name.
-- GRANT USAGE ON EXTERNAL MCP SERVER AI_AGENTS_LAB.MCP.DATAEXPERT_MCP TO ROLE AI_AGENTS_MCP_ACCESS;
-- GRANT USAGE ON INTEGRATION DATAEXPERT_MCP_INTEGRATION TO ROLE AI_AGENTS_MCP_ACCESS;
-- GRANT USAGE ON EXTERNAL MCP SERVER AI_AGENTS_LAB.MCP.GITHUB_MCP TO ROLE AI_AGENTS_MCP_ACCESS;
-- GRANT USAGE ON INTEGRATION GITHUB_MCP_INTEGRATION TO ROLE AI_AGENTS_MCP_ACCESS;

-- Expect zero rows. Review any existing schema and its grants before
-- transferring ownership manually. A transfer does not change existing
-- objects' owners or automatically make the schema private.
SELECT 'BOOTCAMP.' || m.private_schema_name AS private_schema,
       m.student_role AS expected_owner,
       s.schema_owner AS actual_owner
FROM DAY2_COHORT_53_MAPPING AS m
LEFT JOIN BOOTCAMP.INFORMATION_SCHEMA.SCHEMATA AS s
  ON s.schema_name = m.private_schema_name
WHERE s.schema_owner IS DISTINCT FROM m.student_role
ORDER BY private_schema;

-- Spot checks. Test agent isolation with two real student sessions before class.
SHOW GRANTS TO ROLE AI_AGENTS_MCP_ACCESS;
SHOW GRANTS OF ROLE AI_AGENTS_BKEELING25;
SHOW GRANTS TO ROLE AI_AGENTS_BKEELING25;
SHOW FUTURE GRANTS IN DATABASE AI_AGENTS_LAB;
SHOW FUTURE GRANTS IN SCHEMA AI_AGENTS_LAB.BKEELING25;

-- ALL_USERS_ROLE must already exist. Each personal role inherits its current
-- and future privileges. Check that ALL_USERS_ROLE has no access to private
-- lab schemas or agents. Source tables and stages are not granted directly
-- here; audit any inherited access before using course assets.
