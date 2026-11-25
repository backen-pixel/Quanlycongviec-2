-- 160: BÁO CÁO QUẢN TRỊ SÂU (kế hoạch CRM #14; chuyển từ CRMReports / CrmStaffLeadDealReport / CrmOrgOverviewReport / rủi ro Lead-Deal của QLCV1).
--   Mọi hàm giữ đúng luật của 053: chỉ đếm thẻ người xem thấy (pham_vi_ban_ghi … '.xem'); tiền chỉ cộng thẻ được xem tiền
--   ('.xem_nhay_cam'); thấy tiền thì ghi nhật ký XEM. Kỳ [p_tu, p_den] theo giờ Việt Nam, tối đa 366 ngày.
--   · bqt_the (nội bộ): mỗi thẻ dính tới kỳ hoặc đang mở + cờ. Trong kỳ: lead_nhan = tạo, chuyen_deal / chuyen_khach = lần đầu vào
--       Deal / Khách (056), chot = kết thúc ở 'thang', thua = 'huy'. Tỉ lệ đi theo LỨA lead nhận trong kỳ: len_deal / len_khach =
--       lead nhận trong kỳ đã từng lên Deal / Khách (tới nay) — nên không vượt 100%.
--   · bao_cao_nhan_vien: mỗi người phụ trách (hiện tại) một dòng + dòng tổng.
--   · bao_cao_ds_the: danh sách thẻ của một ô (drill) — chỉ số × người, tối đa 500 thẻ.
--   · bao_cao_to_chuc: mọi công ty trong HST mà người xem có quyền xem module — bảng công ty, phễu Lead → Deal → Khách, đang mở theo nhóm.
--   · bao_cao_rui_ro: thẻ đứng lâu ở giai đoạn (quá han_ngay 054, giai đoạn không đặt hạn thì quá p_dung_ngay), deal sắp / đã quá hạn
--       (hạn như 082: sớm hơn giữa han_chot và ngày vào giai đoạn + han_ngay) xếp theo giá trị, thẻ chưa giao, lead chưa liên hệ
--       (đã giao, quá 24 giờ, chưa bình luận, chưa xong việc nào, chưa đổi giai đoạn).
--   · bao_cao_module (053, dựng lại từ thân trên DB): thêm 'theo_giai_doan' — gộp giai đoạn hiện tại theo ma_chuan (110) để công ty có
--       nhiều pipeline khu vực thấy một bảng; tên lấy theo pipeline mặc định của HST.
--   Hoàn tác: 160_bao_cao_quan_tri_rollback.sql.
begin;

-- ═════════════ 1. Hàm phụ nội bộ (người gọi đã kiểm quyền module) ═════════════
create function public.bqt_the(p_cong_ty uuid, p_module uuid, p_ma text, p_tu date, p_den date)
returns table (id uuid, so int, tieu_de text, buoc text, nhom text, phu_trach_id uuid, ho_ten text, khu_vuc text,
               tao_luc timestamptz, ket_thuc_luc timestamptz, duoc_tien boolean, gia_tri numeric,
               lead_nhan boolean, chuyen_deal boolean, chuyen_khach boolean, chot boolean, thua boolean,
               len_deal boolean, len_khach boolean, dang_mo boolean)
language sql stable security definer set search_path = '' as $$
  with k as (select p_tu::timestamp at time zone 'Asia/Ho_Chi_Minh' tu, (p_den + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh' den)
  select x.id, x.so, x.tieu_de, x.buoc, x.nhom, x.phu_trach_id, x.ho_ten, x.khu_vuc, x.tao_luc, x.ket_thuc_luc,
         x.duoc_tien, case when x.duoc_tien then nc.gia_tri end,
         x.lead_nhan, coalesce(x.chuyen_deal_luc >= k.tu and x.chuyen_deal_luc < k.den, false),
         coalesce(x.chuyen_khach_luc >= k.tu and x.chuyen_khach_luc < k.den, false),
         x.loai = 'thang' and coalesce(x.ket_thuc_luc >= k.tu and x.ket_thuc_luc < k.den, false),
         x.loai = 'huy' and coalesce(x.ket_thuc_luc >= k.tu and x.ket_thuc_luc < k.den, false),
         x.lead_nhan and x.chuyen_deal_luc is not null, x.lead_nhan and x.chuyen_khach_luc is not null,
         x.ket_thuc_luc is null
  from k cross join lateral (
    select b.id, b.so, b.tieu_de, mb.ten buoc, mb.nhom, mb.loai, b.phu_trach_id, nv.ho_ten, kv.ten khu_vuc,
           b.tao_luc, b.ket_thuc_luc, b.chuyen_deal_luc, b.chuyen_khach_luc, b.tao_luc >= k.tu and b.tao_luc < k.den lead_nhan,
           public.pham_vi_ban_ghi(b.cong_ty_id, p_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
    from public.ban_ghi b
    join public.module_buoc mb on mb.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    left join public.khu_vuc kv on kv.id = b.khu_vuc_id
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module
      and (b.ket_thuc_luc is null or (b.ket_thuc_luc >= k.tu and b.ket_thuc_luc < k.den) or (b.tao_luc >= k.tu and b.tao_luc < k.den)
           or (b.chuyen_deal_luc >= k.tu and b.chuyen_deal_luc < k.den) or (b.chuyen_khach_luc >= k.tu and b.chuyen_khach_luc < k.den))
      and public.pham_vi_ban_ghi(b.cong_ty_id, p_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id
$$;
revoke execute on function public.bqt_the(uuid, uuid, text, date, date) from public, anon, authenticated;

-- Kiểm kỳ + quyền xem module ở một công ty, trả mã module (dùng chung cho các hàm dưới)
create function public.bqt_kiem(p_cong_ty uuid, p_module uuid, p_tu date, p_den date) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text;
begin
  if p_tu is null or p_den is null or p_tu > p_den then raise exception 'Kỳ báo cáo không hợp lệ'; end if;
  if p_den - p_tu >= 366 then raise exception 'Kỳ báo cáo tối đa 366 ngày'; end if;
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  return v_ma;
end $$;
revoke execute on function public.bqt_kiem(uuid, uuid, date, date) from public, anon, authenticated;

create function public.bqt_ghi_xem(p_cong_ty uuid, p_ma text, p_cho text) returns void
language sql security definer set search_path = '' as $$
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || p_ma || ':' || p_cho, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty
$$;
revoke execute on function public.bqt_ghi_xem(uuid, text, text) from public, anon, authenticated;

-- ═════════════ 2. Nhân viên Lead / Deal ═════════════
create function public.bao_cao_nhan_vien(p_cong_ty uuid, p_module uuid, p_tu date, p_den date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text := public.bqt_kiem(p_cong_ty, p_module, p_tu, p_den); kq jsonb;
begin
  with t as materialized (select * from public.bqt_the(p_cong_ty, p_module, v_ma, p_tu, p_den)),
  n as (
    select grouping(t.phu_trach_id) = 1 la_tong, t.phu_trach_id id, coalesce(min(t.ho_ten), 'Chưa giao') ten,
           count(*) filter (where t.lead_nhan) lead_nhan, count(*) filter (where t.chuyen_deal) chuyen_deal,
           count(*) filter (where t.chuyen_khach) chuyen_khach, count(*) filter (where t.chot) chot, count(*) filter (where t.thua) thua,
           sum(t.gia_tri) filter (where t.chot) gia_tri, count(*) filter (where t.dang_mo) dang_mo,
           round(100.0 * count(*) filter (where t.len_deal) / nullif(count(*) filter (where t.lead_nhan), 0)) ti_le_deal,
           round(100.0 * count(*) filter (where t.len_khach) / nullif(count(*) filter (where t.len_deal), 0)) ti_le_khach
    from t group by grouping sets ((t.phu_trach_id), ()))
  select jsonb_build_object('tu', p_tu, 'den', p_den,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from t),
    'tong', coalesce((select to_jsonb(n) - 'la_tong' - 'id' - 'ten' from n where la_tong),
                     '{"lead_nhan":0,"chuyen_deal":0,"chuyen_khach":0,"chot":0,"thua":0,"dang_mo":0}'),
    'nguoi', (select coalesce(jsonb_agg(to_jsonb(n) - 'la_tong' order by n.chot desc, n.chuyen_deal desc, n.lead_nhan desc, n.ten), '[]') from n where not la_tong))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'bao_cao'); end if;
  return kq;
end $$;

-- ═════════════ 3. Drill: thẻ của một ô ═════════════
--   p_chi_so: lead_nhan | chuyen_deal | chuyen_khach | chot | thua | dang_mo | len_deal | len_khach. p_nguoi: null = mọi người, 'chua_giao', hoặc id nhân viên.
create function public.bao_cao_ds_the(p_cong_ty uuid, p_module uuid, p_tu date, p_den date, p_chi_so text, p_nguoi text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text := public.bqt_kiem(p_cong_ty, p_module, p_tu, p_den); kq jsonb;
begin
  if p_chi_so is null or p_chi_so not in ('lead_nhan', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua', 'dang_mo', 'len_deal', 'len_khach') then
    raise exception 'Chỉ số không hợp lệ'; end if;
  with t as materialized (
    select * from public.bqt_the(p_cong_ty, p_module, v_ma, p_tu, p_den) x
    where case p_chi_so when 'lead_nhan' then x.lead_nhan when 'chuyen_deal' then x.chuyen_deal when 'chuyen_khach' then x.chuyen_khach
            when 'chot' then x.chot when 'thua' then x.thua when 'dang_mo' then x.dang_mo when 'len_deal' then x.len_deal else x.len_khach end
      and (p_nguoi is null or (p_nguoi = 'chua_giao' and x.phu_trach_id is null) or x.phu_trach_id::text = p_nguoi))
  select jsonb_build_object('so_the', (select count(*) from t),
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'the', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'so', so, 'tieu_de', tieu_de, 'buoc', buoc, 'nhom', nhom,
                       'phu_trach', ho_ten, 'khu_vuc', khu_vuc, 'tao_luc', tao_luc, 'ket_thuc_luc', ket_thuc_luc, 'gia_tri', gia_tri)
                     order by tao_luc desc), '[]')
            from (select * from t order by tao_luc desc limit 500) y))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'bao_cao'); end if;
  return kq;
end $$;

-- ═════════════ 4. Tổng quan tổ chức (mọi công ty trong HST người xem được xem module) ═════════════
create function public.bao_cao_to_chuc(p_module uuid, p_tu date, p_den date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_ma text; v_hst uuid; kq jsonb;
begin
  if p_tu is null or p_den is null or p_tu > p_den then raise exception 'Kỳ báo cáo không hợp lệ'; end if;
  if p_den - p_tu >= 366 then raise exception 'Kỳ báo cáo tối đa 366 ngày'; end if;
  select ma, he_sinh_thai_id into v_ma, v_hst from public.module where id = p_module;
  if v_ma is null or not exists (select 1 from public.cong_ty c where c.he_sinh_thai_id = v_hst and public.co_quyen(c.id, v_ma || '.xem')) then
    raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  with ct as (select c.id, c.ten from public.cong_ty c
              where c.he_sinh_thai_id = v_hst and c.dang_hoat_dong and public.co_quyen(c.id, v_ma || '.xem')),
  t as materialized (select ct.id cong_ty_id, ct.ten cong_ty, x.* from ct cross join lateral public.bqt_the(ct.id, p_module, v_ma, p_tu, p_den) x),
  n as (
    select ct.id, ct.ten,
           count(t.id) filter (where t.lead_nhan) lead_nhan, count(t.id) filter (where t.chuyen_deal) chuyen_deal,
           count(t.id) filter (where t.chuyen_khach) chuyen_khach, count(t.id) filter (where t.chot) chot, count(t.id) filter (where t.thua) thua,
           sum(t.gia_tri) filter (where t.chot) gia_tri, count(t.id) filter (where t.dang_mo) dang_mo,
           round(100.0 * count(t.id) filter (where t.len_deal) / nullif(count(t.id) filter (where t.lead_nhan), 0)) ti_le_deal,
           round(100.0 * count(t.id) filter (where t.len_khach) / nullif(count(t.id) filter (where t.len_deal), 0)) ti_le_khach,
           coalesce(bool_or(t.duoc_tien), false) xem_tien
    from ct left join t on t.cong_ty_id = ct.id group by ct.id, ct.ten)
  select jsonb_build_object('tu', p_tu, 'den', p_den,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from t),
    'cong_ty', (select coalesce(jsonb_agg(to_jsonb(n) order by n.chot desc, n.lead_nhan desc, n.ten), '[]') from n),
    'tong', (select jsonb_build_object('lead_nhan', count(*) filter (where lead_nhan), 'chuyen_deal', count(*) filter (where chuyen_deal),
               'chuyen_khach', count(*) filter (where chuyen_khach), 'chot', count(*) filter (where chot), 'thua', count(*) filter (where thua),
               'gia_tri', sum(gia_tri) filter (where chot), 'dang_mo', count(*) filter (where dang_mo)) from t),
    -- phễu theo lứa lead nhận trong kỳ (mọi công ty gộp): nhận → đã lên Deal → đã lên Khách
    'pheu', (select jsonb_build_object('lead_nhan', count(*) filter (where lead_nhan), 'len_deal', count(*) filter (where len_deal),
               'len_khach', count(*) filter (where len_khach)) from t),
    'dang_mo_theo_nhom', (select coalesce(jsonb_object_agg(coalesce(nhom, 'khac'), so), '{}')
                          from (select nhom, count(*) so from t where dang_mo group by nhom) g))
  into kq;
  -- ghi nhật ký XEM ở từng công ty có thẻ được xem tiền
  perform public.bqt_ghi_xem(x.id, v_ma, 'to_chuc') from jsonb_to_recordset(kq -> 'cong_ty') x(id uuid, xem_tien boolean) where x.xem_tien;
  return kq;
end $$;

-- ═════════════ 5. Rủi ro ═════════════
create function public.bao_cao_rui_ro(p_cong_ty uuid, p_module uuid, p_dung_ngay int default 14, p_sap int default 3, p_gia_tri_tu numeric default 0) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
        v_ma text := public.bqt_kiem(p_cong_ty, p_module, v_nay, v_nay); kq jsonb;
begin
  if p_dung_ngay is null or p_dung_ngay not between 1 and 365 then raise exception 'Số ngày đứng yên từ 1 đến 365'; end if;
  if p_sap is null or p_sap not between 0 and 60 then raise exception 'Số ngày sắp hạn từ 0 đến 60'; end if;
  if p_gia_tri_tu is null or p_gia_tri_tu < 0 then raise exception 'Giá trị tối thiểu không hợp lệ'; end if;

  with t as materialized (
    select b.id, b.so, b.tieu_de, mb.ten buoc, mb.nhom, b.phu_trach_id, nv.ho_ten phu_trach, b.khu_vuc_id, kv.ten khu_vuc, b.tao_luc,
           coalesce(nk.luc, b.tao_luc) vao_buoc_luc, nk.luc is not null doi_buoc,
           v_nay - (coalesce(nk.luc, b.tao_luc) at time zone 'Asia/Ho_Chi_Minh')::date so_ngay,
           coalesce(mb.han_ngay, p_dung_ngay) nguong,
           least(b.han_chot, (coalesce(nk.luc, b.tao_luc) at time zone 'Asia/Ho_Chi_Minh')::date + mb.han_ngay) han,
           tn.duoc_tien, case when tn.duoc_tien then nc.gia_tri end gia_tri
    from public.ban_ghi b
    join public.module_buoc mb on mb.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    left join public.khu_vuc kv on kv.id = b.khu_vuc_id
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
    -- lần đổi giai đoạn gần nhất (bỏ dòng tạo thẻ) — như 082
    cross join lateral (select max(k.luc) luc from public.nhat_ky k where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and k.truoc is not null
                          and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')) nk
    cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien) tn
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.ket_thuc_luc is null
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)),
  m as (select to_jsonb(t) - 'duoc_tien' - 'doi_buoc' j, t.* from t)
  select jsonb_build_object('dung_ngay', p_dung_ngay, 'sap', p_sap, 'gia_tri_tu', p_gia_tri_tu,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'dung_lau', (select coalesce(jsonb_agg(j order by so_ngay - nguong desc, so), '[]') from
                   (select * from m where so_ngay > nguong order by so_ngay - nguong desc, so limit 200) x),
    'deal_sap_han', (select coalesce(jsonb_agg(j order by gia_tri desc nulls last, han, so), '[]') from
                   (select * from m where nhom = 'deal' and han <= v_nay + p_sap and (p_gia_tri_tu = 0 or gia_tri >= p_gia_tri_tu)
                    order by gia_tri desc nulls last, han, so limit 200) x),
    'chua_giao', (select coalesce(jsonb_agg(j order by tao_luc, so), '[]') from
                   (select * from m where phu_trach_id is null order by tao_luc, so limit 200) x),
    'chua_lien_he', (select coalesce(jsonb_agg(j order by tao_luc, so), '[]') from
                   (select * from m where coalesce(nhom, 'lead') = 'lead' and phu_trach_id is not null and not doi_buoc
                      and tao_luc < now() - interval '1 day'
                      and not exists (select 1 from public.ban_ghi_binh_luan l where l.ban_ghi_id = m.id)
                      and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = m.id and v.xong_luc is not null)
                    order by tao_luc, so limit 200) x))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'rui_ro'); end if;
  return kq;
end $$;

revoke execute on function public.bao_cao_nhan_vien(uuid, uuid, date, date) from public, anon;
revoke execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text) from public, anon;
revoke execute on function public.bao_cao_to_chuc(uuid, date, date) from public, anon;
revoke execute on function public.bao_cao_rui_ro(uuid, uuid, int, int, numeric) from public, anon;
grant execute on function public.bao_cao_nhan_vien(uuid, uuid, date, date) to authenticated;
grant execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text) to authenticated;
grant execute on function public.bao_cao_to_chuc(uuid, date, date) to authenticated;
grant execute on function public.bao_cao_rui_ro(uuid, uuid, int, int, numeric) to authenticated;

-- ═════════════ 6. bao_cao_module (053) + theo_giai_doan theo ma_chuan ═════════════
CREATE OR REPLACE FUNCTION public.bao_cao_module(p_cong_ty uuid, p_module uuid, p_tu date, p_den date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ma text; kq jsonb;
        v_tu timestamptz := p_tu::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (p_den + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh';   -- hết ngày p_den (mốc loại trừ)
        v_homnay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if p_tu is null or p_den is null or p_tu > p_den then raise exception 'Kỳ báo cáo không hợp lệ'; end if;
  if p_den - p_tu >= 366 then raise exception 'Kỳ báo cáo tối đa 366 ngày'; end if;
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  with the as materialized (
    -- mỗi thẻ một dòng kèm cờ: vào kỳ khi tạo trong kỳ, kết thúc trong kỳ, hoặc đang mở — lọc trước khi kiểm phạm vi
    select x.*, case when x.duoc_tien then nc.gia_tri end gia_tri,
           x.tao_luc >= v_tu and x.tao_luc < v_den as la_moi,
           x.ket_thuc_luc is null as la_mo,
           x.ket_thuc_luc is null and x.han_chot < v_homnay as la_qua_han,
           x.loai = 'thang' and x.ket_thuc_luc >= v_tu and x.ket_thuc_luc < v_den as la_chot,
           x.loai = 'huy' and x.ket_thuc_luc >= v_tu and x.ket_thuc_luc < v_den as la_thua
    from (
      select b.id, mb.loai, b.phu_trach_id, nv.ho_ten, b.khu_vuc_id, kv.ten khu_vuc, b.han_chot, b.tao_luc, b.ket_thuc_luc,
             coalesce(nullif(d.nguon, ''), 'khac') nguon,
             -- 160: giai đoạn gộp theo ma_chuan; tên / thứ tự theo pipeline mặc định của HST (không có thì của chính bước)
             mb.ma_chuan, coalesce(gd.ten, mb.ten) gd_ten, coalesce(gd.thu_tu, mb.thu_tu) gd_thu_tu,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join lateral (select d0.ten, d0.thu_tu from public.module_buoc d0 join public.module_pipeline p0 on p0.id = d0.pipeline_id
                         where d0.module_id = p_module and d0.ma_chuan = mb.ma_chuan and p0.cong_ty_id is null and p0.khu_vuc_id is null
                         order by d0.dang_hoat_dong desc limit 1) gd on true
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
      left join public.khu_vuc kv on kv.id = b.khu_vuc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        and (b.ket_thuc_luc is null or (b.ket_thuc_luc >= v_tu and b.ket_thuc_luc < v_den) or (b.tao_luc >= v_tu and b.tao_luc < v_den))
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id),
  -- cùng một bộ cột cho bốn cách nhóm: mỗi thẻ góp vào đúng một dòng của mỗi nhóm
  nhom as (
    select n.nhom, n.id, n.ten, min(n.thu_tu) thu_tu,
           count(*) filter (where la_moi) moi, count(*) filter (where la_mo) dang_mo,
           count(*) filter (where la_chot) chot, sum(gia_tri) filter (where la_chot) gia_tri,
           count(*) filter (where la_thua) thua, count(*) filter (where la_qua_han) qua_han,
           round(100.0 * count(*) filter (where la_chot) / nullif(count(*) filter (where la_chot or la_thua), 0)) ti_le_chot
    from the t
    cross join lateral (values ('nguoi', t.phu_trach_id::text, coalesce(t.ho_ten, 'Chưa giao'), null::int),
                               ('khu_vuc', t.khu_vuc_id::text, coalesce(t.khu_vuc, 'Chưa gán khu vực'), null),
                               ('nguon', t.nguon, t.nguon, null),
                               ('giai_doan', t.ma_chuan, t.gd_ten, t.gd_thu_tu)) n(nhom, id, ten, thu_tu)
    group by 1, 2, 3)
  select jsonb_build_object(
    'tu', p_tu, 'den', p_den,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from the),
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from the),
    'tong', (select jsonb_build_object('moi', count(*) filter (where la_moi), 'dang_mo', count(*) filter (where la_mo),
               'chot', count(*) filter (where la_chot), 'gia_tri', sum(gia_tri) filter (where la_chot),
               'thua', count(*) filter (where la_thua), 'qua_han', count(*) filter (where la_qua_han),
               'ti_le_chot', round(100.0 * count(*) filter (where la_chot) / nullif(count(*) filter (where la_chot or la_thua), 0)))
             from the),
    'theo_nguoi', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguoi'),
    'theo_khu_vuc', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'khu_vuc'),
    'theo_nguon', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by chot desc, moi desc, ten), '[]') from nhom x where x.nhom = 'nguon'),
    'theo_giai_doan', (select coalesce(jsonb_agg(to_jsonb(x) - 'nhom' - 'thu_tu' order by thu_tu, ten), '[]') from nhom x where x.nhom = 'giai_doan'),
    -- mỗi ngày trong kỳ một dòng (kể cả ngày 0) cho biểu đồ; quét lại CTE theo ngày — kỳ ≤ 366 ngày nên đủ nhanh
    'theo_ngay', (select jsonb_agg(jsonb_build_object('ngay', g.ngay::date, 'moi', s.moi, 'chot', s.chot) order by g.ngay)
                  from generate_series(p_tu, p_den, interval '1 day') g(ngay)
                  cross join lateral (select count(*) filter (where la_moi and (tao_luc at time zone 'Asia/Ho_Chi_Minh')::date = g.ngay::date) moi,
                                             count(*) filter (where la_chot and (ket_thuc_luc at time zone 'Asia/Ho_Chi_Minh')::date = g.ngay::date) chot
                                      from the) s)
  ) into kq;

  if (kq ->> 'xem_tien')::boolean then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma || ':bao_cao', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return kq;
end $function$;

insert into public.schema_migrations (ten) values ('160_bao_cao_quan_tri');
commit;
