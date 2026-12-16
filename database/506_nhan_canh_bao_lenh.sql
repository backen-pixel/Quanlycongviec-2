-- 506: NHÃN "CHƯA QUA CỔNG" VÀ "TẠM DỪNG" TRÊN THẺ, LỊCH LẮP, BẢNG ĐIỀU PHỐI (danh-muc.md C-13 phần nhãn, C-14 nhãn Kanban; Đợt 1).
--   canh_bao_the(thẻ) — nội bộ, trả null hoặc {tam_dung?, chua_qua_cong?}:
--     · tam_dung: deal đang tạm dừng lệnh (505) — trên chính deal, hoặc trên thẻ Sản xuất / Lắp đặt đang làm CÙNG CÔNG TY với deal gốc.
--       Thẻ ở công ty khác không có nhãn (khoá / báo thẻ công ty khác là TRÌNH anh Hùng).
--     · chua_qua_cong: thẻ Lắp đặt đang làm, ngày lấy hàng ≤ ngày mai (từ hôm trước ngày lấy hàng, kể cả đã quá), còn đứng TRƯỚC cột
--       "Cổng giao hàng" của pipeline, và thieu_thanh_toan(thẻ) ≠ null (chuyển qua cổng lúc này sẽ bị chặn). Chỉ cờ: không lý do, không số tiền.
--   canh_bao_lenh(ids) — cho Kanban: { id: cảnh báo } với thẻ người gọi xem được (co_quyen_ban_ghi 'xem'), tối đa 500 thẻ.
--   tra_lap_dat (thân 298) thêm trường canh_bao — lịch lắp tuần và bảng điều phối dùng chung.
--   Xin – duyệt mở cổng, người duyệt, hạn 2 giờ: TRÌNH (phiếu 3.2) — không làm. Không sửa thieu_thanh_toan / cổng (phiên tiền giữ), 5 hàm chung.
--   Không NỚI: chỉ thêm cờ trên thẻ người gọi đã thấy; cờ cổng không lộ số tiền hay đợt (đã lộ sẵn trong câu chặn khi kéo thẻ qua cổng).
--   Hoàn tác: 506_nhan_canh_bao_lenh_rollback.sql.
begin;

create function public.canh_bao_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare x public.ban_ghi; v_ma text; v_deal uuid; t public.tam_dung_lenh; v_cong boolean := false;
begin
  select * into x from public.ban_ghi where id = p_the;
  if not found or x.da_xoa_luc is not null then return null; end if;
  v_ma := (select ma from public.module where id = x.module_id);
  if v_ma = 'crm' then v_deal := x.id;
  elsif v_ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null then
    v_deal := public.the_deal_goc(x.id);
    if (select d.cong_ty_id from public.ban_ghi d where d.id = v_deal) is distinct from x.cong_ty_id then v_deal := null; end if;
  else return null;
  end if;
  select * into t from public.tam_dung_lenh where deal_id = v_deal and mo_luc is null;
  if v_ma = 'ldvc' and x.ngay_giao <= (now() at time zone 'Asia/Ho_Chi_Minh')::date + 1 then
    v_cong := exists (select 1 from public.module_buoc c join public.module_buoc g on g.pipeline_id = c.pipeline_id
                      where c.id = x.buoc_id and c.loai <> 'huy' and g.cong_giao_hang and g.dang_hoat_dong and g.thu_tu > c.thu_tu)
              and public.thieu_thanh_toan(x.id) is not null;
  end if;
  if t.id is null and not v_cong then return null; end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'tam_dung', case when t.id is not null then jsonb_build_object('ly_do', t.ly_do, 'ten', public.ten_ly_do_dung(t.ly_do), 'ghi_chu', t.ghi_chu,
      'luc', t.dung_luc, 'nguoi', (select ho_ten from public.nhan_vien where id = t.dung_boi)) end,
    'chua_qua_cong', case when v_cong then true end));
end $$;
revoke execute on function public.canh_bao_the(uuid) from public, anon, authenticated;

create function public.canh_bao_lenh(p_ids uuid[]) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(s.id, s.c), '{}') from (
    select i id, public.canh_bao_the(i) c from (select distinct unnest(p_ids[1:500]) i) u
    where exists (select 1 from public.ban_ghi where id = u.i) and public.co_quyen_ban_ghi(u.i, 'xem')) s
  where s.c is not null
$$;
revoke execute on function public.canh_bao_lenh(uuid[]) from public, anon;
grant execute on function public.canh_bao_lenh(uuid[]) to authenticated;

-- Lịch lắp / điều phối (thân 298) — 506: thêm canh_bao
create or replace function public.tra_lap_dat(p_tu date, p_den date) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(j order by k), '[]') from (
    select least(coalesce(b.ngay_giao, b.ngay_lap), coalesce(b.ngay_lap, b.ngay_giao)) k, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
      'cong_ty', c.ten, 'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
      'phu_trach', nv.ho_ten, 'da_tiep_nhan', b.tiep_nhan_luc is not null,
      -- 298: lịch lắp tuần (lắp nhiều ngày, giờ, lọc theo người tham gia)
      'cong_ty_id', b.cong_ty_id, 'buoc_id', b.buoc_id, 'gio_giao', to_char(b.gio_giao, 'HH24:MI'), 'gio_lap', to_char(b.gio_lap, 'HH24:MI'),
      'so_ngay_lap', coalesce(b.so_ngay_lap, 1),
      'nguoi_tham_gia', (select jsonb_agg(x.ho_ten) from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.ban_ghi_id = b.id),
      'canh_bao', public.canh_bao_the(b.id)) j   -- 506: nhãn Chưa qua cổng / Tạm dừng
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'ldvc'
    join public.cong_ty c on c.id = b.cong_ty_id
    join public.module_buoc g on g.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.da_xoa_luc is null and (b.ngay_giao between p_tu and p_den
      or (b.ngay_lap <= p_den and b.ngay_lap + coalesce(b.so_ngay_lap, 1) - 1 >= p_tu))   -- 298: lắp nhiều ngày bắt đầu trước khoảng
      and b.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                           union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      and public.pham_vi_ban_ghi(b.cong_ty_id, 'ldvc.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    limit 200) x
$function$;

commit;
