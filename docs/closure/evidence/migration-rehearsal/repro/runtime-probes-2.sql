\echo '== P17 (runtime) a look-alike eraser in pg_temp (expect: refused, no TEMPORARY right)'
CREATE FUNCTION pg_temp.aarast_erase_contribution_scope(t TEXT) RETURNS INTEGER LANGUAGE plpgsql AS $$ BEGIN DELETE FROM public."ContributionEvent" WHERE "historyScopeId" = t; RETURN 0; END $$;
\echo '== P18 (runtime) a look-alike eraser in public (expect: refused, no CREATE on schema)'
CREATE FUNCTION public.aarast_erase_contribution_scope2(t TEXT) RETURNS INTEGER LANGUAGE sql AS $$ SELECT 0 $$;
