-- Sviniarski Systems — zmiany automatyzacji w historii domu
-- (jak przy scenach: kto i kiedy utworzył, zmienił, włączył, wyłączył albo usunął).
-- Samo uruchomienie automatyzacji (last_run_at) nie jest zmianą — opisuje je
-- osobny wpis „automation_run” zapisywany przez Hub.

create or replace function public.automations_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    perform log_event(new.home_id, null, 'automation_created', jsonb_build_object('name', new.name));
  elsif tg_op = 'UPDATE' then
    if old.enabled is distinct from new.enabled then
      perform log_event(new.home_id, null,
        case when new.enabled then 'automation_enabled' else 'automation_disabled' end,
        jsonb_build_object('name', new.name));
    end if;
    if old.name is distinct from new.name
       or old.trigger is distinct from new.trigger
       or old.conditions is distinct from new.conditions
       or old.actions is distinct from new.actions then
      perform log_event(new.home_id, null, 'automation_updated', jsonb_build_object('name', new.name, 'from', old.name));
    end if;
  else
    perform log_event(old.home_id, null, 'automation_deleted', jsonb_build_object('name', old.name));
  end if;
  return null;
end $$;

drop trigger if exists automations_history on public.automations;
create trigger automations_history after insert or update or delete on public.automations
  for each row execute function public.automations_history();
