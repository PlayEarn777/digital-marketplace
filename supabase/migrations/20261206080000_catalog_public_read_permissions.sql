-- Least-privilege public catalogue reads.
-- Existing RLS policies remain responsible for filtering inactive rows and admin access.
revoke all privileges on table public.catalog_categories from anon, authenticated;
revoke all privileges on table public.catalog_products from anon, authenticated;
grant select on table public.catalog_categories to anon, authenticated;
grant select on table public.catalog_products to anon, authenticated;
