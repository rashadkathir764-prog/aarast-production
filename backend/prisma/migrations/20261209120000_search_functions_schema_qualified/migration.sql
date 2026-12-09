-- Review 2026-12-09, found by the restore drill: a backup of the database did
-- not restore. pg_dump empties search_path, and the two search functions
-- called "aarast_search_fold" by its bare name, so pg_restore could not build
-- the trigram indexes over them ("function aarast_search_fold(text) does not
-- exist") and stopped. Each now names the schema of the function it calls.
-- The bodies compute the same text as before, so the indexes stay valid.

CREATE OR REPLACE FUNCTION "aarast_provider_search_text"(text, text, text, text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE
AS $$ SELECT public."aarast_search_fold"(
  coalesce($1, '') || chr(1) || coalesce($2, '') || chr(1) || coalesce($3, '') || chr(1) || coalesce($4, '')) $$;

CREATE OR REPLACE FUNCTION "aarast_service_search_text"(text, text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE
AS $$ SELECT public."aarast_search_fold"(coalesce($1, '') || chr(1) || coalesce($2, '')) $$;
