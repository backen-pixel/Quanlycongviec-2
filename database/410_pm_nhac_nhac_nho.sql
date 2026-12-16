-- 410: NHẮC NHỞ CHO PM (báo cáo "Chức năng quản lý dự án ERP" nhóm 4: 4.2, 4.4, 4.5, 4.6). Không mở thêm dữ liệu, không nới quyền.
--   Tất cả nằm trong nhac_han_crm (thân 404 + các nhánh mới), thợ chạy nền đã gọi 5 phút một lần; chống trùng bằng nhac_da_gui.
--   · 4.2 pm_the_sap_han: thẻ Sản xuất / Lắp đặt hạn hôm nay / ngày mai → phụ trách deal gốc (PM), mở deal. Mỗi hạn một lần.
--   · 4.4 leo_thang: thẻ CRM / SX / LĐ hoặc việc quá hạn từ module.leo_thang_ngay (mặc định 2) ngày → quản lý (thanh_vien.quan_ly_id)
--         của người phụ trách / người làm, CHỈ khi quản lý đang làm ở công ty chủ thẻ. Mỗi hạn một lần.
--   · 4.5 chua_tiep_nhan / pm_chua_tiep_nhan: thẻ SX / LĐ chưa tiếp nhận (tiep_nhan_luc trống) sau module.tiep_nhan_gio (mặc định 24) giờ
--         kể từ bàn giao (tao_luc) → phụ trách thẻ và PM. Mỗi lần bàn giao một lần.
--   · 4.6 tom_tat_pm: từ 7:00 giờ VN, mỗi PM một tin/ngày: số thẻ quá hạn, sắp hạn, chờ tiếp nhận (chỉ số, không tên thẻ).
--   Tin chỉ mang tên thẻ, tên dự án, ngày (leo thang thêm tên người phụ trách — quản lý trực tiếp của họ, cùng công ty).
--   dat_nguong_nhac(module, ngày leo thang, giờ tiếp nhận): quản trị HST (như dat_cham_soc_ngay 081).
--   Không sửa 5 hàm chung. Hoàn tác: 410_pm_nhac_nhac_nho_rollback.sql (thân 404).
begin;

alter table public.module
  add column leo_thang_ngay int not null default 2 check (leo_thang_ngay between 1 and 60),
  add column tiep_nhan_gio int not null default 24 check (tiep_nhan_gio between 1 and 720);

alter table public.nhac_da_gui drop constraint nhac_da_gui_loai_check;
alter table public.nhac_da_gui add constraint nhac_da_gui_loai_check
  check (loai in ('the_sap_han', 'the_qua_han', 'viec_sap_han', 'viec_qua_han', 'cham_soc', 'pm_the_qua_han',
                  'pm_the_sap_han', 'leo_thang', 'chua_tiep_nhan', 'pm_chua_tiep_nhan', 'tom_tat_pm'));

create function public.dat_nguong_nhac(p_module uuid, p_leo_thang_ngay int, p_tiep_nhan_gio int) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_leo_thang_ngay is null or p_leo_thang_ngay not between 1 and 60 then raise exception 'Số ngày báo quản lý từ 1 đến 60'; end if;
  if p_tiep_nhan_gio is null or p_tiep_nhan_gio not between 1 and 720 then raise exception 'Số giờ chờ tiếp nhận từ 1 đến 720'; end if;
  update public.module set leo_thang_ngay = p_leo_thang_ngay, tiep_nhan_gio = p_tiep_nhan_gio where id = p_module;
end $$;
revoke execute on function public.dat_nguong_nhac(uuid, int, int) from public, anon;
grant execute on function public.dat_nguong_nhac(uuid, int, int) to authenticated;

CREATE OR REPLACE FUNCTION public.nhac_han_crm()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_gio time := (now() at time zone 'Asia/Ho_Chi_Minh')::time;
  v_so int := 0; r record;
begin
  for r in
    with ung as (
      -- 241: hạn có giờ — hôm nay đã qua giờ hạn tính là quá hạn (lần nhắc "quá hạn" riêng với "đến hạn hôm nay")
      select b.id as doi_tuong_id, case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'the_qua_han' else 'the_sap_han' end as loai,
             b.han_chot as ngay, b.he_sinh_thai_id as hst, b.phu_trach_id as nv, b.id as bg,
             case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'Thẻ quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                  when b.han_chot = v_nay then 'Thẻ đến hạn hôm nay' else 'Thẻ đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(b.han_gio, 'HH24:MI'), '') || ': ' || public.nhan_ban_ghi(b) as nd
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('crm', 'san_xuat', 'ldvc')   -- 404: thêm thẻ Sản xuất / Lắp đặt
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.phu_trach_id is not null and b.han_chot between v_nay - 7 and v_nay + 1
      union all
      -- 404: thẻ Sản xuất / Lắp đặt quá hạn → báo PM (phụ trách deal gốc), mở deal; chỉ tên thẻ + ngày, không việc, không khách
      select b.id, 'pm_the_qua_han', b.han_chot, b.he_sinh_thai_id, d.phu_trach_id, d.id,
             'Dự án ' || public.nhan_ban_ghi(d) || ': thẻ ' || m.ten || ' quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY') || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      join public.ban_ghi d on d.id = public.the_deal_goc(b.id)
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and d.da_xoa_luc is null and d.phu_trach_id is not null
        and d.phu_trach_id is distinct from b.phu_trach_id
        and (b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio)) and b.han_chot >= v_nay - 7
      union all
      -- 410 (4.2): thẻ Sản xuất / Lắp đặt SẮP hạn (hôm nay chưa qua giờ hạn, ngày mai) → báo PM, mở deal; cùng trường dữ liệu với pm_the_qua_han
      select b.id, 'pm_the_sap_han', b.han_chot, b.he_sinh_thai_id, d.phu_trach_id, d.id,
             'Dự án ' || public.nhan_ban_ghi(d) || ': thẻ ' || m.ten || case when b.han_chot = v_nay then ' đến hạn hôm nay' else ' đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(b.han_gio, 'HH24:MI'), '') || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      join public.ban_ghi d on d.id = public.the_deal_goc(b.id)
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and d.da_xoa_luc is null and d.phu_trach_id is not null
        and d.phu_trach_id is distinct from b.phu_trach_id
        and b.han_chot between v_nay and v_nay + 1 and not (b.han_chot = v_nay and b.han_gio < v_gio)
      union all
      -- 410 (4.4): thẻ quá hạn từ module.leo_thang_ngay ngày → báo quản lý (thanh_vien.quan_ly_id) của người phụ trách,
      --   chỉ khi quản lý đang làm ở CÙNG công ty chủ thẻ (không nới quyền chéo công ty). Như 185: chỉ xét 7 ngày sau ngưỡng.
      select b.id, 'leo_thang', b.han_chot, b.he_sinh_thai_id, ql.id, b.id,
             'Báo quản lý: thẻ của ' || nv.ho_ten || ' quá hạn ' || (v_nay - b.han_chot) || ' ngày (hạn ' || to_char(b.han_chot, 'DD/MM/YYYY') || '): '
               || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('crm', 'san_xuat', 'ldvc')
      join public.nhan_vien nv on nv.id = b.phu_trach_id
      cross join lateral (select tv.quan_ly_id as id from public.thanh_vien tv
        where tv.nhan_vien_id = b.phu_trach_id and tv.cong_ty_id = b.cong_ty_id and tv.quan_ly_id is not null
          and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)
          and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = b.cong_ty_id
                      and q.tu_ngay <= v_nay and (q.den_ngay is null or q.den_ngay >= v_nay))
        limit 1) ql
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.han_chot between v_nay - m.leo_thang_ngay - 7 and v_nay - m.leo_thang_ngay
      union all
      -- 410 (4.4): việc quá hạn từ ngưỡng của module thẻ → quản lý của người làm chính, cùng công ty chủ thẻ
      -- shortcut: người cùng làm (ban_ghi_viec_nguoi) không leo thang — thêm nếu quản lý cần
      select v.id, 'leo_thang', v.han, b.he_sinh_thai_id, ql.id, b.id,
             'Báo quản lý: việc của ' || nv.ho_ten || ' quá hạn ' || (v_nay - v.han) || ' ngày (hạn ' || to_char(v.han, 'DD/MM/YYYY') || '): '
               || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id join public.module m on m.id = b.module_id
      join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      cross join lateral (select tv.quan_ly_id as id from public.thanh_vien tv
        where tv.nhan_vien_id = v.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id and tv.quan_ly_id is not null
          and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)
          and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = b.cong_ty_id
                      and q.tu_ngay <= v_nay and (q.den_ngay is null or q.den_ngay >= v_nay))
        limit 1) ql
      where v.xong_luc is null and b.ket_thuc_luc is null and b.da_xoa_luc is null
        and v.han between v_nay - m.leo_thang_ngay - 7 and v_nay - m.leo_thang_ngay and public.viec_dung_bo(b.id, v.ma_chuan, v.ps_nguon)
      union all
      -- 410 (4.5): thẻ Sản xuất / Lắp đặt chưa tiếp nhận sau module.tiep_nhan_gio giờ kể từ bàn giao (tao_luc) → phụ trách thẻ và PM.
      --   Mỗi lần bàn giao nhắc một lần (ngày = ngày bàn giao); thẻ bàn giao quá 14 ngày thì bỏ (lần chạy đầu không dội).
      select b.id, 'chua_tiep_nhan', (b.tao_luc at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Thẻ chờ tiếp nhận từ ' || to_char(b.tao_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') || ': ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.tiep_nhan_luc is null and b.phu_trach_id is not null
        and b.tao_luc <= now() - make_interval(hours => m.tiep_nhan_gio) and b.tao_luc >= now() - interval '14 days'
      union all
      select b.id, 'pm_chua_tiep_nhan', (b.tao_luc at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, d.phu_trach_id, d.id,
             'Dự án ' || public.nhan_ban_ghi(d) || ': thẻ ' || m.ten || ' chưa được tiếp nhận sau ' || m.tiep_nhan_gio || ' giờ — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      join public.ban_ghi d on d.id = public.the_deal_goc(b.id)
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.tiep_nhan_luc is null and d.da_xoa_luc is null and d.phu_trach_id is not null
        and d.phu_trach_id is distinct from b.phu_trach_id
        and b.tao_luc <= now() - make_interval(hours => m.tiep_nhan_gio) and b.tao_luc >= now() - interval '14 days'
      union all
      -- 410 (4.6): từ 7:00 mỗi sáng, một tin gom cho mỗi PM: số thẻ Sản xuất / Lắp đặt đang mở của các deal mình quá hạn, sắp hạn
      --   (hôm nay, ngày mai), chờ tiếp nhận. Chỉ số đếm, không tên thẻ; không gửi khi cả ba bằng 0. Đối tượng = chính PM, mỗi ngày một lần.
      select x.nv, 'tom_tat_pm', v_nay, x.hst, x.nv, null::uuid,
             'Tóm tắt sáng ' || to_char(v_nay, 'DD/MM/YYYY') || ' — các dự án của bạn: '
               || concat_ws(', ', x.qua || ' thẻ quá hạn', x.sap || ' thẻ sắp hạn', x.cho || ' thẻ chờ tiếp nhận')
      from (select d.he_sinh_thai_id as hst, d.phu_trach_id as nv,
                   nullif(count(*) filter (where b.han_chot < v_nay), 0) as qua,
                   nullif(count(*) filter (where b.han_chot between v_nay and v_nay + 1), 0) as sap,
                   nullif(count(*) filter (where b.tiep_nhan_luc is null), 0) as cho
            from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
            join public.ban_ghi d on d.id = public.the_deal_goc(b.id)
            where v_gio >= time '07:00' and b.ket_thuc_luc is null and b.da_xoa_luc is null and d.da_xoa_luc is null and d.phu_trach_id is not null
            group by 1, 2) x
      where coalesce(x.qua, x.sap, x.cho) is not null
      union all
      -- người làm chính (doi_tuong_id = việc) và từng người cùng làm (doi_tuong_id = dòng ban_ghi_viec_nguoi của họ)
      select coalesce(n.id, v.id), case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id,
             coalesce(n.nhan_vien_id, v.nguoi_lam_id), b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(v.han_gio, 'HH24:MI'), '')
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      cross join lateral (select null::uuid as id, null::uuid as nhan_vien_id
                          union all select x.id, x.nhan_vien_id from public.ban_ghi_viec_nguoi x where x.viec_id = v.id) n
      where v.xong_luc is null and b.ket_thuc_luc is null and b.da_xoa_luc is null and v.han between v_nay - 7 and v_nay + 1
        and coalesce(n.nhan_vien_id, v.nguoi_lam_id) is not null and public.viec_dung_bo(b.id, v.ma_chuan, v.ps_nguon)   -- 253
      union all
      -- như ds_cham_soc (081): hoạt động cuối = muộn nhất của (cập nhật thẻ, vào Khách, lần chăm sóc, bình luận)
      select b.id, 'cham_soc', (x.cuoi at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Khách cần chăm sóc (' || floor(extract(epoch from now() - x.cuoi) / 86400)::int || ' ngày chưa có hoạt động): ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b
      join public.module m on m.id = b.module_id
      join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
      cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc,
        (select max(c.luc) from public.ban_ghi_cham_soc c where c.ban_ghi_id = b.id),
        (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
      where b.phu_trach_id is not null and b.da_xoa_luc is null and x.cuoi <= now() - make_interval(days => m.cham_soc_ngay)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

revoke execute on function public.nhac_han_crm() from public, anon, authenticated;
grant execute on function public.nhac_han_crm() to service_role;

commit;
