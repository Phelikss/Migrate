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

commit;
