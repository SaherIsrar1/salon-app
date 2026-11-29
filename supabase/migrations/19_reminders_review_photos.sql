-- Appointment reminders (evening before + one hour before), review photos and owner replies.

-- ---------- reminders ----------
create table public.appointment_reminders (
  appointment_id uuid not null references public.appointments(id) on delete cascade,
  kind text not null check (kind in ('evening', 'hour')),
  sent_at timestamptz not null default now(),
  primary key (appointment_id, kind)
);
alter table public.appointment_reminders enable row level security; -- written only by the function below

create or replace function public.send_appointment_reminders() returns int
language plpgsql security definer set search_path = public as $f$
declare n int := 0; r record; now_pk timestamp := now() at time zone 'Asia/Karachi';
begin
  -- One hour before.
  for r in
    select a.id, a.customer_id, a.start_time from public.appointments a
    where a.status = 'confirmed'
      and (a.appointment_date + a.start_time) > now_pk
      and (a.appointment_date + a.start_time) <= now_pk + interval '1 hour'
      and not exists (select 1 from public.appointment_reminders x where x.appointment_id = a.id and x.kind = 'hour')
  loop
    insert into public.appointment_reminders (appointment_id, kind) values (r.id, 'hour') on conflict do nothing;
    insert into public.notifications (user_id, type, title, body, related_id)
    values (r.customer_id, 'appointment_reminder', 'Your appointment is in 1 hour',
            'Today at ' || to_char(r.start_time, 'HH12:MI AM') || '. We look forward to seeing you at Moments Salon!', r.id);
    n := n + 1;
  end loop;

  -- The evening before (from 6 PM), for tomorrow's appointments.
  if now_pk::time >= time '18:00' then
    for r in
      select a.id, a.customer_id, a.start_time from public.appointments a
      where a.status = 'confirmed' and a.appointment_date = now_pk::date + 1
        and not exists (select 1 from public.appointment_reminders x where x.appointment_id = a.id and x.kind = 'evening')
    loop
      insert into public.appointment_reminders (appointment_id, kind) values (r.id, 'evening') on conflict do nothing;
      insert into public.notifications (user_id, type, title, body, related_id)
      values (r.customer_id, 'appointment_reminder', 'Reminder: appointment tomorrow',
              'Tomorrow at ' || to_char(r.start_time, 'HH12:MI AM') || ' at Moments Salon. See you then!', r.id);
      n := n + 1;
    end loop;
  end if;
  return n;
end;
$f$;
revoke execute on function public.send_appointment_reminders() from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('appointment-reminders', '*/5 * * * *', $$select public.send_appointment_reminders()$$);

-- ---------- review photos and owner reply ----------
alter table public.reviews
  add column photo_path text,
  add column owner_reply text check (owner_reply is null or length(owner_reply) <= 500),
  add column replied_at timestamptz;

create function public.check_review_photo() returns trigger language plpgsql set search_path = public as $f$
begin
  if new.photo_path is not null and new.photo_path not like new.customer_id::text || '/%' then
    raise exception 'Invalid photo';
  end if;
  return new;
end;
$f$;
create trigger reviews_check_photo before insert on public.reviews for each row execute function public.check_review_photo();

create function public.reply_to_review(p_id uuid, p_reply text) returns void
language plpgsql security definer set search_path = public as $f$
declare r public.reviews;
begin
  if not public.is_owner() then raise exception 'Only the owner can do this' using errcode = '42501'; end if;
  select * into r from public.reviews where id = p_id;
  if r.id is null then raise exception 'Review not found'; end if;
  if length(trim(coalesce(p_reply, ''))) < 2 then raise exception 'Please write a reply'; end if;
  update public.reviews set owner_reply = left(trim(p_reply), 500), replied_at = now() where id = r.id;
  insert into public.notifications (user_id, type, title, body, related_id)
  values (r.customer_id, 'review_reply', 'The salon replied to your review', left(trim(p_reply), 100), r.appointment_id);
end;
$f$;
revoke execute on function public.reply_to_review(uuid, text) from public, anon;
grant execute on function public.reply_to_review(uuid, text) to authenticated;

-- Private bucket: a customer uploads into their own folder; the customer and the owner can see it.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('review-photos', 'review-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy "review-photos: upload to your folder" on storage.objects for insert to authenticated
  with check (bucket_id = 'review-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "review-photos: see yours or owner" on storage.objects for select to authenticated
  using (bucket_id = 'review-photos' and ((storage.foldername(name))[1] = (select auth.uid())::text or (select public.is_owner())));
