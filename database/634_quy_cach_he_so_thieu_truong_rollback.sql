-- Hoàn tác 634: trả thân quy_cach_mau_hop_le của 563.
begin;

create or replace function public.quy_cach_mau_hop_le(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare t jsonb; v_ma text[] := '{}'; v_so text[] := '{}'; h jsonb;
begin
  if jsonb_typeof(p) <> 'object' or jsonb_typeof(p -> 'truong') <> 'array'
     or jsonb_array_length(p -> 'truong') not between 1 and 20 then return false; end if;
  for t in select * from jsonb_array_elements(p -> 'truong') loop
    if jsonb_typeof(t) <> 'object' or coalesce(t ->> 'ma', '') !~ '^[a-z0-9_]{1,30}$' or (t ->> 'ma') = any(v_ma)
       or length(trim(coalesce(t ->> 'nhan', ''))) not between 1 and 50
       or coalesce(t ->> 'kieu', '') not in ('so', 'chon', 'chu')
       or (t ? 'don_vi' and jsonb_typeof(t -> 'don_vi') not in ('string', 'null'))
       or length(t ->> 'don_vi') > 20
       or (t ? 'bat_buoc' and jsonb_typeof(t -> 'bat_buoc') not in ('boolean', 'null'))
       or (t ? 'cho_go_khac' and jsonb_typeof(t -> 'cho_go_khac') not in ('boolean', 'null')) then return false; end if;
    if t ? 'lua_chon' and jsonb_typeof(t -> 'lua_chon') <> 'null' then
      if jsonb_typeof(t -> 'lua_chon') <> 'array' or jsonb_array_length(t -> 'lua_chon') > 50
         or exists (select 1 from jsonb_array_elements(t -> 'lua_chon') l
                    where jsonb_typeof(l) <> 'string' or length(trim(l #>> '{}')) not between 1 and 100) then return false; end if;
    end if;
    if t ->> 'kieu' = 'chon' and coalesce(jsonb_array_length(case when jsonb_typeof(t -> 'lua_chon') = 'array' then t -> 'lua_chon' end), 0) = 0 then
      return false;
    end if;
    v_ma := v_ma || (t ->> 'ma');
    if t ->> 'kieu' = 'so' then v_so := v_so || (t ->> 'ma'); end if;
  end loop;
  h := coalesce(p -> 'he_so', '{"kieu": "cai"}');
  if jsonb_typeof(h) <> 'object' then return false; end if;
  return case coalesce(h ->> 'kieu', 'cai')
    when 'cai' then true
    when 'm_dai' then (h ->> 'a') = any(v_so)
    when 'm2' then (h ->> 'a') = any(v_so) and (h ->> 'b') = any(v_so) and (h ->> 'a') <> (h ->> 'b')
    else false end;
end $$;

delete from public.schema_migrations where ten = '634_quy_cach_he_so_thieu_truong';
commit;
