-- 1) Live-lesson chat: one student ID may send at most 8 messages in 30 seconds.
create or replace function public.student_message(p_code text, p_lesson uuid, p_text text)
 returns void
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare s public.students;
begin
  select * into s from public.students where code = upper(p_code);
  if not found then raise exception 'EDX:bad_code'; end if;
  if not exists (select 1 from public.lessons where id = p_lesson and group_id = s.group_id and status = 'live') then raise exception 'EDX:closed'; end if;
  if char_length(btrim(coalesce(p_text, ''))) = 0 then return; end if;
  if (select count(*) from public.messages where lesson_id = p_lesson and student_id = s.id and at > now() - interval '30 seconds') >= 8 then raise exception 'EDX:rate'; end if;
  insert into public.messages (lesson_id, sender, student_id, name, text) values (p_lesson, 's', s.id, s.name, left(btrim(p_text), 500));
end $function$;

-- 2) Foreign keys without a covering index (Supabase performance advisor).
create index if not exists centers_created_by_idx on public.centers (created_by);
create index if not exists notify_queue_user_id_idx on private.notify_queue (user_id);
