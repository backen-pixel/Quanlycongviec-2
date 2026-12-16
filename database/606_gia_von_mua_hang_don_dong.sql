-- DOI-AI
-- 606 (T-500, soát bù PR #29: SB29-d1; .team/kiem-duyet/T-soat-bu-29-tong.md mục 2.1): tien_du_an — đơn mua đã đóng chỉ tính chi phí theo số THỰC NHẬN.
--   Lỗi: 562 thêm trạng thái 'dong' (NCC giao thiếu, đóng đơn còn thiếu), nhưng tien_du_an (299) vẫn tính mọi đơn không phải nháp / huỷ theo SỐ ĐẶT (so_luong × don_gia).
--     dong_don_mua trả phần thiếu về yêu cầu 'chờ mua' mới; khi mua lại, phần thiếu bị tính lần hai → tong_chi_phi và lai_gop (ke_toan_lai_gop gọi hàm này) sai.
--   Sửa: đơn 'dong' tính da_nhan × don_gia (phần đã về); đơn chưa đóng (đã gửi / NCC xác nhận / về một phần / về đủ) giữ nguyên theo số đặt (cam kết).
--   Thân = bản 299 của pkmax-bit + CHỈ CHÈN hai mảnh đánh dấu /* 606 */ quanh nguồn 'mua_hang' (case … end). Không đổi chữ ký / quyền / phần doanh thu, phát sinh, phí vận chuyển – lắp đặt.
--   SIẾT số liệu (giá vốn thấp đi về đúng thực chi); không ai thấy thêm gì. Lui: 606_gia_von_mua_hang_don_dong_rollback.sql. Test: database/tests/606_gia_von_mua_hang_don_dong.test.sql.
begin;

-- tien_du_an (thân 299 + 606 chỉ chèn khối, đánh dấu /* 606 */)
create or replace function public.tien_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_the uuid[]; v_dt numeric; v_thue numeric; v_thu numeric; v_cp jsonb; v_tong numeric; v_thieu jsonb;
begin
  b := public.kiem_quyen_tien(p_deal, null);
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Tiền dự án chỉ xem từ deal (thẻ CRM)'; end if;

  -- thẻ Sản xuất / Lắp đặt của chuỗi (chỉ đi qua thẻ hai phần này, cùng hệ sinh thái)
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
    join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id
    join public.module m on m.id = t.module_id and m.ma in ('san_xuat', 'ldvc')
    where c.sau < 4)
  select coalesce(array_agg(distinct id) filter (where sau > 0), '{}') into v_the from c;

  select sum(c.tong_tien), sum(c.tien_thue), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
    into v_dt, v_thue, v_thu
  from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy';

  with dong as (
    select 'mua_hang' nguon, /* 606 */ case when d.trang_thai = 'dong' then round(l.da_nhan * l.don_gia) else /* 606 */ round(l.so_luong * l.don_gia) /* 606 */ end /* 606 */ so_tien, public.co_quyen(d.cong_ty_id, 'thu_mua.xem') duoc
    from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua d on d.id = l.don_mua_id
    where (y.ban_ghi_id = any (v_the) or y.ban_ghi_id = p_deal) and d.trang_thai not in ('nhap', 'huy')   -- 299: gồm yêu cầu gửi mua sớm trên deal
    union all
    select 'phat_sinh', ps.so_tien, public.co_quyen_ban_ghi(ps.ban_ghi_id, 'xem_nhay_cam')
    from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = any (v_the) and ps.co_phi
    union all   -- 298: phí vận chuyển – lắp đặt = giá trị thẻ Lắp đặt (263)
    select 'phi_vc_ld', nc.gia_tri, public.co_quyen_ban_ghi(t.id, 'xem_nhay_cam')
    from public.ban_ghi t join public.module m on m.id = t.module_id and m.ma = 'ldvc'
    join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = t.id
    where t.id = any (v_the) and nc.gia_tri is not null
  ), nguon as (
    select n.nguon, n.thu_tu, sum(d.so_tien) filter (where d.duoc) so_tien, count(*) filter (where d.duoc) so_dong,
           coalesce(bool_or(not d.duoc), false) bi_an
    from (values ('dat_xuong', 1), ('mua_hang', 2), ('phi_vc_ld', 3), ('phat_sinh', 4)) n(nguon, thu_tu)
    left join dong d on d.nguon = n.nguon group by n.nguon, n.thu_tu)
  select jsonb_agg(jsonb_build_object('nguon', nguon, 'so_tien', so_tien, 'so_dong', so_dong, 'co_du_lieu', so_dong > 0, 'bi_an', bi_an) order by thu_tu),
         sum(so_tien),
         coalesce(jsonb_agg(nguon order by thu_tu) filter (where so_dong = 0 or bi_an), '[]')
    into v_cp, v_tong, v_thieu from nguon;
  if v_dt is null then v_thieu := '["hoa_don"]'::jsonb || v_thieu; end if;

  return jsonb_build_object(
    'doanh_thu', v_dt, 'tien_thue', v_thue, 'doanh_thu_truoc_thue', v_dt - v_thue, 'da_thu', v_thu, 'con_phai_thu', v_dt - v_thu,
    'dot', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
        'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
        from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_deal), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('ngay', k.ngay, 'so_tien', k.so_tien, 'hinh_thuc', k.hinh_thuc,
        'hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'dot', d.ten) order by k.ngay, k.tao_luc)
        from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
        where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy'), '[]'),
    'chi_phi', v_cp, 'tong_chi_phi', v_tong, 'lai_gop', v_dt - v_thue - v_tong, 'thieu_nguon', v_thieu);
end $$;

revoke execute on function public.tien_du_an(uuid) from public, anon;
grant execute on function public.tien_du_an(uuid) to authenticated;


insert into public.schema_migrations (ten) values ('606_gia_von_mua_hang_don_dong');

commit;
