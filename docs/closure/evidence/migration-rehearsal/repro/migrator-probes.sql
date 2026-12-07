\echo '== P19 (migrator, the eraser owner) direct DELETE outside the eraser (expect: refused, the statement is not the eraser own)'
DELETE FROM "ContributionEvent" WHERE "historyScopeId" = 'syn-s-syn-p-live-0003';
