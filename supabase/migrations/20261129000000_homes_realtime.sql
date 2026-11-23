-- Sviniarski Systems — nazwa domu na żywo.
--
-- Zmiana nazwy domu ma być widoczna od razu na każdym urządzeniu każdego
-- domownika, bez przeładowania. Realtime respektuje RLS: każdy dostaje
-- zmiany tylko swoich domów.
alter publication supabase_realtime add table public.homes;
