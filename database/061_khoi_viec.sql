-- 061: KHỐI VIỆC gắn thẻ (docs/10, docs/14 #2) + khoá bật "tep" / "viec" trong module.chuc_nang, bật cho CRM.
--   · Việc: tiêu đề, người làm, hạn, xong/chưa, checklist con (jsonb [{ten, xong}], tối đa 50 mục) — như crm_tasks của QLCV1.
--   · Quyền theo thẻ: xem thẻ thì xem việc, sửa thẻ thì thêm / sửa / xoá việc.
--   · Giao người làm → người đó vào "người tham gia" của thẻ (để xem và đánh dấu xong được với phạm vi "tham gia").
--   · Chưa có mẫu việc theo giai đoạn (đợt 2).
--   Cần 060. Hoàn tác: 061_khoi_viec_rollback.sql.
begin;

create table public.ban_ghi_viec (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  tieu_de text not null check (length(trim(tieu_de)) between 1 and 300),
  nguoi_lam_id uuid references public.nhan_vien(id) on delete set null,
  han date,
  xong_luc timestamptz,
  checklist jsonb not null default '[]' check (jsonb_typeof(checklist) = 'array'),
  tao_boi uuid references public.nhan_vien(id) on delete set null,
  tao_luc timestamptz not null default now()
);
create index ban_ghi_viec_idx on public.ban_ghi_viec (ban_ghi_id, tao_luc);
create index ban_ghi_viec_nguoi_idx on public.ban_ghi_viec (nguoi_lam_id) where xong_luc is null;

alter table public.ban_ghi_viec enable row level security;
create policy doc on public.ban_ghi_viec for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.ban_ghi_viec from anon, authenticated;
grant select on public.ban_ghi_viec to authenticated;


create function public.ds_viec_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id where v.ban_ghi_id = p_ban_ghi);
end $$;

-- p_id null = thêm vào thẻ p_ban_ghi; có p_id = sửa các khoá có trong p_du_lieu (tieu_de, nguoi_lam_id, han, xong, checklist).
create function public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := public.toi();
  end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  if not found or not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;

  if d ? 'tieu_de' then v.tieu_de := trim(d ->> 'tieu_de'); end if;
  if coalesce(v.tieu_de, '') = '' then raise exception 'Nhập tên việc'; end if;
  if length(v.tieu_de) > 300 then raise exception 'Tên việc tối đa 300 ký tự'; end if;
  if d ? 'han' then v.han := (d ->> 'han')::date; end if;
  if d ? 'xong' then
    v.xong_luc := case when (d ->> 'xong')::boolean then coalesce(v.xong_luc, now()) end;
  end if;
  if d ? 'checklist' then
    if jsonb_typeof(d -> 'checklist') <> 'array' or jsonb_array_length(d -> 'checklist') > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
    for m in select * from jsonb_array_elements(d -> 'checklist') loop
      if jsonb_typeof(m -> 'ten') <> 'string' or length(trim(m ->> 'ten')) not between 1 and 300 or jsonb_typeof(m -> 'xong') <> 'boolean' then
        raise exception 'Mục checklist không hợp lệ';
      end if;
    end loop;
    v.checklist := (select coalesce(jsonb_agg(jsonb_build_object('ten', trim(x ->> 'ten'), 'xong', (x ->> 'xong')::boolean)), '[]')
                    from jsonb_array_elements(d -> 'checklist') x);
  end if;
  if d ? 'nguoi_lam_id' then
    v.nguoi_lam_id := (d ->> 'nguoi_lam_id')::uuid;
    if v.nguoi_lam_id is not null then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = v.nguoi_lam_id and cong_ty_id = b.cong_ty_id
          and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date)) then
        raise exception 'Người làm không thuộc công ty này';
      end if;
      if v.nguoi_lam_id is distinct from b.phu_trach_id then
        insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (b.id, v.nguoi_lam_id, 'tham_gia')
        on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
      end if;
    end if;
  end if;

  if p_id is null then
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist
    where id = p_id;
  end if;
  return v.id;
end $$;

create function public.xoa_viec_ban_ghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_the uuid;
begin
  select ban_ghi_id into v_the from public.ban_ghi_viec where id = p_id;
  if v_the is null or not public.co_quyen_ban_ghi(v_the, 'sua') then raise exception 'Không có quyền xoá việc này' using errcode = '42501'; end if;
  delete from public.ban_ghi_viec where id = p_id;
end $$;

revoke execute on function public.ds_viec_ban_ghi(uuid), public.luu_viec_ban_ghi(uuid, uuid, jsonb), public.xoa_viec_ban_ghi(uuid) from public, anon;
grant execute on function public.ds_viec_ban_ghi(uuid), public.luu_viec_ban_ghi(uuid, uuid, jsonb), public.xoa_viec_ban_ghi(uuid) to authenticated;


-- ═════════════ Khoá bật: thêm "tep", "viec" (như 029, thêm hai khoá) ═════════════
create or replace function public.dat_chuc_nang_module(p_module uuid, p_chuc_nang jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_k text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_chuc_nang is null or jsonb_typeof(p_chuc_nang) <> 'object' then raise exception 'Dữ liệu chức năng không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_chuc_nang) loop
    -- khoá chỉ thêm vào đây khi khối đó đã có thật
    if v_k <> all (array['doi_tac', 'hoi_thoai', 'tep', 'viec', 'chung_tu', 'hanh_trinh', 'phat_sinh']) then raise exception 'Không có chức năng "%"', v_k; end if;
    if jsonb_typeof(p_chuc_nang -> v_k) <> 'boolean' then raise exception 'Chức năng "%" chỉ bật hoặc tắt', v_k; end if;
  end loop;
  update public.module set chuc_nang = chuc_nang || p_chuc_nang where id = p_module;
end $$;

update public.module_mau set chuc_nang = chuc_nang || '{"tep": true, "viec": true}' where ma = 'crm';
update public.module set chuc_nang = chuc_nang || '{"tep": true, "viec": true}' where ma = 'crm';

insert into public.schema_migrations (ten) values ('061_khoi_viec');
commit;
