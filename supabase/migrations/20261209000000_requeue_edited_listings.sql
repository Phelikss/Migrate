-- Re-queue materially edited listings for moderation.
-- Availability-only changes (Available <-> Taken) do not trigger a new review.
-- This is a separate migration because the original overhaul migration may already
-- have been applied to a live Supabase project.

begin;

create or replace function public.properties_before_write() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  restricted boolean := public.is_api_user() and not public.is_admin();
  listing_changed boolean := false;
begin
  if tg_op = 'INSERT' then
    if restricted then
      new.moderation_status := 'pending';
      new.moderation_note := null;
      new.moderated_by := null;
      new.moderated_at := null;
    end if;
    select full_name into new.contact_name
      from public.profiles where id = new.host_id;
  else
    new.updated_at := now();

    if restricted then
      listing_changed :=
        coalesce(current_setting('migrate.image_change', true), 'off') = 'on' or
        new.title is distinct from old.title or
        new.description is distinct from old.description or
        new.rent is distinct from old.rent or
        new.property_type is distinct from old.property_type or
        new.bedrooms is distinct from old.bedrooms or
        new.bathrooms is distinct from old.bathrooms or
        new.area is distinct from old.area or
        new.location is distinct from old.location or
        new.amenities is distinct from old.amenities or
        new.contact_phone is distinct from old.contact_phone or
        new.latitude is distinct from old.latitude or
        new.longitude is distinct from old.longitude or
        new.campus is distinct from old.campus;

      new.host_id := old.host_id;

      if listing_changed then
        new.moderation_status := 'pending';
        new.moderation_note := null;
        new.moderated_by := null;
        new.moderated_at := null;
      else
        new.moderation_status := old.moderation_status;
        new.moderation_note := old.moderation_note;
        new.moderated_by := old.moderated_by;
        new.moderated_at := old.moderated_at;
      end if;
    elsif new.moderation_status is distinct from old.moderation_status then
      new.moderated_by := auth.uid();
      new.moderated_at := now();
    end if;
  end if;

  return new;
end $$;

revoke execute on function public.properties_before_write() from public, anon, authenticated;

-- Photo changes are part of the advertised listing and must also trigger review.
-- The transaction-local flag lets the properties trigger distinguish this trusted
-- internal update from an attempt by the owner to change moderation fields directly.
create or replace function public.requeue_listing_after_image_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  affected_id uuid;
begin
  if not public.is_api_user() or public.is_admin() then
    if tg_op = 'DELETE' then return old; else return new; end if;
  end if;

  -- The parent BEFORE DELETE trigger marks its id so cascading image deletes
  -- do not attempt to update a property that is itself being removed.
  if tg_op = 'DELETE' and current_setting('migrate.property_deleting', true) = old.property_id::text then
    return old;
  end if;

  perform set_config('migrate.image_change', 'on', true);

  if tg_op = 'INSERT' then
    affected_id := new.property_id;
    update public.properties set updated_at = now() where id = affected_id;
  elsif tg_op = 'DELETE' then
    affected_id := old.property_id;
    update public.properties set updated_at = now() where id = affected_id;
  else
    update public.properties set updated_at = now()
      where id in (old.property_id, new.property_id);
  end if;

  perform set_config('migrate.image_change', 'off', true);
  if tg_op = 'DELETE' then return old; else return new; end if;
end $$;

drop trigger if exists property_images_requeue_review on public.property_images;
create trigger property_images_requeue_review
after insert or update or delete on public.property_images
for each row execute function public.requeue_listing_after_image_change();

revoke execute on function public.requeue_listing_after_image_change() from public, anon, authenticated;

create or replace function public.mark_property_deleting() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform set_config('migrate.property_deleting', old.id::text, true);
  return old;
end $$;

drop trigger if exists properties_mark_deleting on public.properties;
create trigger properties_mark_deleting
before delete on public.properties
for each row execute function public.mark_property_deleting();

revoke execute on function public.mark_property_deleting() from public, anon, authenticated;

commit;
