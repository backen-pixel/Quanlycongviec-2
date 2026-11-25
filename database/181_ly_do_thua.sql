-- 181: LÝ DO THUA THÀNH DỮ LIỆU (docs/16 nhánh I; QLCV1: crm_lost_reasons + lost_reason trên lead)
--   1. module_ly_do: danh mục lý do thua / huỷ của module (Cài đặt → Lý do thua), như module_phat_sinh_loai (130):
--      đọc thành viên HST (RLS), ghi luu_module_ly_do chỉ quản trị HST. Chỉ là gợi ý — người dùng vẫn gõ được lý do khác.
--      Module crm đang có được 5 lý do sẵn.
--   2. ban_ghi.ly_do_ket_thuc: chuyen_buoc sang cột 'huy' ghi lý do (vẫn bắt ≥ 3 ký tự); thẻ rời cột huỷ (mở lại, chuyển tiếp) thì xoá.
--      Thẻ đang ở cột huỷ: chép lý do từ nhật ký lần vào cột đó. chi_tiet_ban_ghi trả cột này qua to_jsonb(b), không phải sửa.
--   Thân chuyen_buoc dựng từ bản 180. Hoàn tác: 181_ly_do_thua_rollback.sql.
begin;

-- ═════════════ 1. Danh mục ═════════════
create table public.module_ly_do (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ten text not null check (length(trim(ten)) between 1 and 100),
  thu_tu int not null default 0,
  dang_dung boolean not null default true,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade
);
create unique index module_ly_do_ten on public.module_ly_do (module_id, lower(ten));
alter table public.module_ly_do enable row level security;
create policy doc on public.module_ly_do for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
revoke all on public.module_ly_do from anon, authenticated;
grant select on public.module_ly_do to authenticated;

-- Thay cả danh sách: {id?, ten, dang_dung?}; có id = sửa, không id = thêm, vắng mặt = xoá (thẻ đã thua giữ chữ lý do).
create function public.luu_module_ly_do(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 lý do'; end if;
  for v in select * from jsonb_array_elements(p_ds) where nullif(value ->> 'id', '') is not null loop
    v_giu := v_giu || (v ->> 'id')::uuid;
  end loop;
  delete from public.module_ly_do where module_id = p_module and id <> all (v_giu);
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1; v_id := null;
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.module_ly_do set ten = trim(v ->> 'ten'), dang_dung = coalesce((v ->> 'dang_dung')::boolean, true), thu_tu = v_i
        where id = (v ->> 'id')::uuid and module_id = p_module returning id into v_id;
        if v_id is null then raise exception 'Lý do % không thuộc module này', v_i; end if;
      else
        insert into public.module_ly_do (module_id, he_sinh_thai_id, ten, dang_dung, thu_tu)
        values (p_module, v_hst, trim(v ->> 'ten'), coalesce((v ->> 'dang_dung')::boolean, true), v_i);
      end if;
    exception
      when unique_violation then raise exception 'Lý do bị trùng: %', trim(v ->> 'ten');
      when check_violation or not_null_violation then raise exception 'Lý do %: cần tên (1–100 ký tự)', v_i;
    end;
  end loop;
end $$;
revoke execute on function public.luu_module_ly_do(uuid, jsonb) from public, anon;
grant execute on function public.luu_module_ly_do(uuid, jsonb) to authenticated;

insert into public.module_ly_do (module_id, he_sinh_thai_id, ten, thu_tu)
select m.id, m.he_sinh_thai_id, n.ten, n.thu_tu from public.module m
cross join (values ('Giá cao', 1), ('Chọn đơn vị khác', 2), ('Không liên lạc được', 3), ('Chưa có nhu cầu', 4), ('Khác', 5)) n(ten, thu_tu)
where m.ma = 'crm' on conflict do nothing;

-- ═════════════ 2. Lý do trên thẻ ═════════════
alter table public.ban_ghi add column ly_do_ket_thuc text check (length(ly_do_ket_thuc) <= 500);

-- thẻ đang ở cột huỷ: lý do lần vào cột đó (nhật ký 015 ghi app.ly_do)
select set_config('app.ly_do', 'Chép lý do thua / huỷ sang cột riêng (181)', true);
update public.ban_ghi b set ly_do_ket_thuc = x.ly_do
from (select distinct on (b2.id) b2.id, left(k.ly_do, 500) ly_do
      from public.ban_ghi b2 join public.module_buoc s on s.id = b2.buoc_id and s.loai = 'huy'
      join public.nhat_ky k on k.bang = 'ban_ghi' and k.ban_ghi_id = b2.id::text and k.sau ->> 'buoc_id' = b2.buoc_id::text
        and k.truoc ->> 'buoc_id' is distinct from b2.buoc_id::text and k.ly_do is not null
      order by b2.id, k.luc desc) x
where x.id = b.id;
select set_config('app.ly_do', '', true);

create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null::text)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text; cu public.module_buoc; v_chan text;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong
    and (b.buoc_id is null or pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id));   -- 110: cùng pipeline
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  -- 180: tiến lên / chốt mà còn việc chặn chưa xong của giai đoạn đang đứng → không cho đi
  select * into cu from public.module_buoc where id = b.buoc_id;
  if d.loai <> 'huy' and (d.loai = 'thang' or d.thu_tu > cu.thu_tu) then
    select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
    where v.ban_ghi_id = p_id and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan;
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": cần làm xong việc %', d.ten, v_chan;
    end if;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where pipeline_id = d.pipeline_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ly_do_ket_thuc = case when d.loai = 'huy' then left(trim(p_ly_do), 500) end,   -- 181: mở lại / sang cột khác thì xoá
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then
      case when d.loai = 'thang' and v_loai_cu = 'thang' and b.ket_thuc_luc is not null then b.ket_thuc_luc else now() end end,
    han_chot = case when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end,
    chuyen_deal_luc = case when d.nhom in ('deal', 'khach') then coalesce(b.chuyen_deal_luc, now()) else b.chuyen_deal_luc end,
    chuyen_khach_luc = case when d.nhom = 'khach' then coalesce(b.chuyen_khach_luc, now()) else b.chuyen_khach_luc end
  where id = p_id;
  if t.id is not null then
    perform set_config('app.ly_do', 'Tự chuyển sang ' || case d.chuyen_sang when 'deal' then 'Deal' else 'Khách hàng' end
      || ' khi tới cột "' || d.ten || '"', true);
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

insert into public.schema_migrations (ten) values ('181_ly_do_thua');
commit;
