-- Run ONCE per cluster as a superuser. Passwords come from psql variables, never from this file.
--   psql -v owner_pw="$DB_OWNER_PASSWORD" -v app_pw="$DB_APP_PASSWORD" -v platform_pw="$DB_PLATFORM_PASSWORD" -f 00_bootstrap_roles.sql
-- hos_owner    : owns schema objects, runs migrations. NOT used at runtime.
-- hos_app      : runtime role (API + workers). No superuser, no BYPASSRLS, not an owner, so RLS always applies.
-- hos_platform : platform-admin console. Only touches global tables (see 01 file). No tenant business data.
\set ON_ERROR_STOP on
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='hos_owner')    THEN CREATE ROLE hos_owner    LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEROLE NOCREATEDB; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='hos_app')      THEN CREATE ROLE hos_app      LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEROLE NOCREATEDB NOINHERIT; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='hos_platform') THEN CREATE ROLE hos_platform LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEROLE NOCREATEDB NOINHERIT; END IF;
END $$;
ALTER ROLE hos_owner    PASSWORD :'owner_pw';
ALTER ROLE hos_app      PASSWORD :'app_pw';
ALTER ROLE hos_platform PASSWORD :'platform_pw';
