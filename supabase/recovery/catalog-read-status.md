# Secure catalogue read status

Updated: 2026-12-06

## Database access tightened and verified

- Both `public.catalog_categories` and `public.catalog_products` have RLS enabled.
- Separate read policies now allow `anon` to read active rows only; `authenticated` can read active rows plus inactive rows when the existing server-side admin check passes.
- Split policies are important: the admin-check function is not executable by `anon`, so combining anon and authenticated in one policy caused anonymous reads to fail.
- Removed unnecessary table privileges from `anon` and `authenticated`; they now have SELECT only on these two catalogue tables.
- Verified grants after change: no public INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, or TRIGGER privileges remain.
- Catalogue counts at time of inspection: 0 categories and 0 products.
- No seed data was imported, modified, or overwritten.

## Frontend read adapter

- `supabase/frontend/auth-client.js` now exposes `WMAuth.getCatalog()`.
- Reads active categories and products using the existing publishable-key Supabase client and RLS.
- Pages through results in batches of 500.
- Preserves database IDs as authoritative IDs; product `cat` is mapped from the category_id column.
- Products linked to inactive/missing categories are omitted from the returned active catalogue.
- No service-role key or privileged Edge Function is used for public catalogue reads.

## Not yet integrated or tested end-to-end

- The new adapter file is not loaded by `index.html`; the live website still uses its existing localStorage catalogue.
- Catalogue tables are empty, so the method currently returns empty arrays until the catalogue is deliberately imported.
- Existing seed arrays and product/category IDs in `main/index.html` remain unchanged.
- Local admin edits on individual devices cannot be recovered centrally from GitHub.
- No import/overwrite operation was run.
- GitHub Pages main branch and live website remain unchanged.
