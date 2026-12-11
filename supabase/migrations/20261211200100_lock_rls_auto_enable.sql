-- Supabase created public.rls_auto_enable() for "Enable RLS on new tables
-- automatically". It runs from an event trigger, so no API caller needs it.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
