-- 056: CRM BA PIPELINE — Lead / Deal / Khách hàng, vẫn MỘT thẻ đi suốt (người dùng chốt 21/11/2026, thay cách "nhóm giai đoạn" của 20/11)
--   · module_buoc.nhom ('lead' | 'deal' | 'khach'): giai đoạn thuộc pipeline nào. null = module không chia pipeline (Marketing, Sản xuất…).
--   · module_buoc.chuyen_sang ('deal' | 'khach'): CỜ ở cột — thẻ tới cột này thì tự sang cột đầu của pipeline đích.
--       Thẻ GHÉ cột có cờ trước (một lần update) rồi mới sang cột đích (lần update thứ hai): luồng nối từ cột có cờ
--       (vd "Chốt hợp đồng" → bàn giao Sản xuất, 023) vẫn chạy; nhật ký ghi đủ hai bước.
--   · Pipeline Khách hàng chỉ gồm cột kết thúc ('thang' / 'huy'): khách là deal đã chốt, không tính "đang mở"; đi giữa các cột
--       'thang' giữ nguyên ket_thuc_luc (ngày chốt) → báo cáo 047 / 052 / 053 vẫn đếm "chốt" đúng, không phải sửa.
--   · ban_ghi.chuyen_deal_luc / chuyen_khach_luc: lần đầu thẻ vào Deal / Khách (vào thẳng cũng tính).
--   · CRM đang có: Tiếp nhận, Tư vấn → Lead; thêm "Chuyển Deal" (cờ → Deal) và "Lead không phù hợp"; Thiết kế – báo giá,
--       Chốt (cờ → Khách), Thua → Deal; thêm Khách mới, Chăm sóc sau bán. Thẻ đang có giữ nguyên chỗ. Bộ mẫu cho HST mới đổi theo.
--   Hoàn tác: 056_crm_ba_pipeline_rollback.sql.
begin;

alter table public.module_buoc
  add column nhom text check (nhom in ('lead', 'deal', 'khach')),
  add column chuyen_sang text check (chuyen_sang in ('deal', 'khach')),
  add constraint module_buoc_chuyen_sang_ck check (chuyen_sang is null
    or (nhom = 'lead' and loai <> 'huy') or (nhom = 'deal' and chuyen_sang = 'khach' and loai <> 'huy')),
  add constraint module_buoc_khach_ck check (nhom is distinct from 'khach' or loai in ('thang', 'huy'));
alter table public.module_buoc_mau add column nhom text, add column chuyen_sang text;
alter table public.ban_ghi add column chuyen_deal_luc timestamptz, add column chuyen_khach_luc timestamptz;

-- ═════════════ 1. Chia pipeline cho CRM đang có + bộ mẫu ═════════════
do $$ declare m record; v_mo int; begin
  for m in select x.id, x.he_sinh_thai_id from public.module x where x.ma = 'crm'
            and not exists (select 1 from public.module_buoc y where y.module_id = x.id and y.nhom is not null) loop
    -- Lead: bắt đầu + hai giai đoạn mở đầu tiên (như ghi nhớ 20/11: Tiếp nhận, Tư vấn là lead); còn lại Deal
    select coalesce(max(z.thu_tu), 0) into v_mo from (select thu_tu from public.module_buoc where module_id = m.id and loai in ('bat_dau', 'thuong')
      order by thu_tu limit 2) z;
    update public.module_buoc set nhom = case when loai in ('bat_dau', 'thuong') and thu_tu <= v_mo then 'lead' else 'deal' end where module_id = m.id;
    update public.module_buoc set chuyen_sang = 'khach'
    where id = (select id from public.module_buoc where module_id = m.id and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1);
    insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang) values
      (m.id, m.he_sinh_thai_id, 'Chuyển Deal', 'thuong', 1000, 'lead', 'deal'),
      (m.id, m.he_sinh_thai_id, 'Lead không phù hợp', 'huy', 1001, 'lead', null),
      (m.id, m.he_sinh_thai_id, 'Khách mới', 'thang', 3000, 'khach', null),
      (m.id, m.he_sinh_thai_id, 'Chăm sóc sau bán', 'thang', 3001, 'khach', null);
    -- thứ tự: Lead → Deal → Khách, trong mỗi pipeline giữ thứ tự cũ
    update public.module_buoc b set thu_tu = x.tt from (
      select id, row_number() over (order by case nhom when 'lead' then 1 when 'deal' then 2 else 3 end, thu_tu) tt
      from public.module_buoc where module_id = m.id) x
    where b.id = x.id and b.thu_tu <> x.tt;
  end loop;
end $$;
update public.ban_ghi b set chuyen_deal_luc = b.cap_nhat_luc
from public.module_buoc mb where mb.id = b.buoc_id and mb.nhom = 'deal' and b.chuyen_deal_luc is null;

delete from public.module_buoc_mau where module_ma = 'crm';
insert into public.module_buoc_mau (module_ma, ten, loai, thu_tu, nhom, chuyen_sang) values
  ('crm', 'Tiếp nhận', 'bat_dau', 1, 'lead', null), ('crm', 'Tư vấn – khảo sát', 'thuong', 2, 'lead', null),
  ('crm', 'Chuyển Deal', 'thuong', 3, 'lead', 'deal'), ('crm', 'Lead không phù hợp', 'huy', 4, 'lead', null),
  ('crm', 'Thiết kế – báo giá', 'thuong', 5, 'deal', null), ('crm', 'Chốt hợp đồng', 'thang', 6, 'deal', 'khach'),
  ('crm', 'Thua / huỷ', 'huy', 7, 'deal', null),
  ('crm', 'Khách mới', 'thang', 8, 'khach', null), ('crm', 'Chăm sóc sau bán', 'thang', 9, 'khach', null);

-- như 054, chép thêm nhom / chuyen_sang của bộ mẫu
create or replace function public.chep_module_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
$$;

-- ═════════════ 2. Lưu module: nhận nhom / chuyen_sang ═════════════
-- như 009, thêm: mỗi giai đoạn có thể mang nhom, chuyen_sang. Thiếu khoá thì giữ giá trị đang lưu (trang Quy trình gửi bản cũ);
-- giai đoạn mới không ghi nhom → theo giai đoạn đứng trước. Module có chia pipeline thì kiểm luật pipeline.
create or replace function public.luu_module(
  p_hst uuid, p_id uuid, p_ten text, p_mo_ta text, p_mau text, p_buoc jsonb, p_dang_hoat_dong boolean default true
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id; v_b jsonb; v_i int := 0; v_ds jsonb := '[]'; v_nhom text; v_cs text; v_truoc text; v_hang int := 0; v_h int;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if jsonb_typeof(p_buoc) <> 'array' or jsonb_array_length(p_buoc) = 0 then raise exception 'Module cần ít nhất một giai đoạn'; end if;
  if jsonb_array_length(p_buoc) > 30 then raise exception 'Tối đa 30 giai đoạn'; end if;
  if (select count(*) from jsonb_array_elements(p_buoc) b where b ->> 'loai' = 'bat_dau') <> 1 then
    raise exception 'Cần đúng một giai đoạn bắt đầu';
  end if;
  -- điền nhom / chuyen_sang còn thiếu
  for v_b in select * from jsonb_array_elements(p_buoc) loop
    v_nhom := case when v_b ? 'nhom' then nullif(v_b ->> 'nhom', '')
                   else coalesce((select nhom from public.module_buoc where id::text = v_b ->> 'id' and module_id = p_id), v_truoc) end;
    v_cs := case when v_b ? 'chuyen_sang' then nullif(v_b ->> 'chuyen_sang', '')
                 else (select chuyen_sang from public.module_buoc where id::text = v_b ->> 'id' and module_id = p_id) end;
    v_truoc := v_nhom;
    v_ds := v_ds || jsonb_build_array(v_b || jsonb_build_object('nhom', v_nhom, 'chuyen_sang', v_cs));
  end loop;
  if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is not null) then
    if exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'nhom' is null or b ->> 'nhom' not in ('lead', 'deal', 'khach')) then
      raise exception 'Mỗi giai đoạn phải thuộc pipeline Lead, Deal hoặc Khách hàng';
    end if;
    for v_b in select * from jsonb_array_elements(v_ds) loop
      v_h := case v_b ->> 'nhom' when 'lead' then 1 when 'deal' then 2 else 3 end;
      if v_h < v_hang then raise exception 'Sắp giai đoạn theo thứ tự Lead → Deal → Khách hàng'; end if;
      v_hang := v_h;
      if v_b ->> 'loai' = 'bat_dau' and v_b ->> 'nhom' <> 'lead' then raise exception 'Giai đoạn bắt đầu phải nằm trong pipeline Lead'; end if;
      if v_b ->> 'nhom' = 'khach' and v_b ->> 'loai' not in ('thang', 'huy') then
        raise exception 'Pipeline Khách hàng chỉ gồm giai đoạn Hoàn thành hoặc Huỷ (giai đoạn "%")', v_b ->> 'ten';
      end if;
      if v_b ->> 'chuyen_sang' is not null then
        if v_b ->> 'loai' = 'huy' then raise exception 'Cột huỷ không gắn cờ chuyển đổi (giai đoạn "%")', v_b ->> 'ten'; end if;
        if v_b ->> 'chuyen_sang' not in ('deal', 'khach') or v_b ->> 'nhom' = 'khach' or (v_b ->> 'nhom' = 'deal' and v_b ->> 'chuyen_sang' <> 'khach') then
          raise exception 'Cờ chuyển đổi chỉ đi tiếp: Lead → Deal / Khách, Deal → Khách (giai đoạn "%")', v_b ->> 'ten';
        end if;
        if not exists (select 1 from jsonb_array_elements(v_ds) x where x ->> 'nhom' = v_b ->> 'chuyen_sang' and x ->> 'loai' <> 'huy') then
          raise exception 'Pipeline % chưa có giai đoạn để chuyển tới', case v_b ->> 'chuyen_sang' when 'deal' then 'Deal' else 'Khách hàng' end;
        end if;
      end if;
    end loop;
  elsif exists (select 1 from jsonb_array_elements(v_ds) b where b ->> 'chuyen_sang' is not null) then
    raise exception 'Cờ chuyển đổi chỉ dùng khi module chia pipeline';
  end if;

  if v_id is null then
    insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau)
    values (p_hst, 'm_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10), p_ten, p_mo_ta, coalesce(p_mau, 'xanh'))
    returning id into v_id;
  else
    update public.module set ten = p_ten, mo_ta = p_mo_ta, mau = coalesce(p_mau, mau), dang_hoat_dong = p_dang_hoat_dong
    where id = v_id and he_sinh_thai_id = p_hst;
    if not found then raise exception 'Không có module này'; end if;
  end if;
  update public.module_buoc set dang_hoat_dong = false
  where module_id = v_id and id::text not in (select coalesce(b ->> 'id', '') from jsonb_array_elements(v_ds) b);
  for v_b in select * from jsonb_array_elements(v_ds) loop
    v_i := v_i + 1;
    if v_b ? 'id' then
      update public.module_buoc set ten = v_b ->> 'ten', loai = v_b ->> 'loai', thu_tu = v_i, dang_hoat_dong = true,
        nhom = v_b ->> 'nhom', chuyen_sang = v_b ->> 'chuyen_sang'
      where id = (v_b ->> 'id')::uuid and module_id = v_id;
      if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
    else
      insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang)
      values (v_id, p_hst, v_b ->> 'ten', coalesce(v_b ->> 'loai', 'thuong'), v_i, v_b ->> 'nhom', v_b ->> 'chuyen_sang');
    end if;
  end loop;
  return v_id;
end $$;

-- ═════════════ 3. Chuyển giai đoạn: cờ chuyển đổi ═════════════
-- như 054, thêm: ghi chuyen_deal_luc / chuyen_khach_luc; đi giữa hai cột 'thang' giữ ngày chốt;
-- cột đích có cờ → ghé cột đó rồi sang cột đầu (không phải huỷ) của pipeline đích.
create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong;
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where module_id = b.module_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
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
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(),
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $$;

insert into public.schema_migrations (ten) values ('056_crm_ba_pipeline');
commit;
