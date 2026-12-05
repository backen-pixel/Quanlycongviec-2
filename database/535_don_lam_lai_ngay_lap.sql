-- 535: NÚT "TẠO ĐƠN LÀM LẠI" TỪ SỰ CỐ NHẬN NGÀY LẮP LẦN 2 (thử vai vòng 6, đội lắp L4; báo cáo tổng hợp mục 4).
--   Trước: tao_don_lam_lai(sự cố, tên) (495) tạo đơn không có ngày lắp riêng → đơn theo ngày lắp deal; bàn giao Lắp đặt cho đơn đó với
--   ngày lấy hàng sau ngày lắp deal bị chặn, đội lắp phải nhờ Sale dời ngày lắp deal hoặc xưởng đi đường "Đơn phát sinh".
--   Nay: thêm tham số p_ngay_lap (trống = như cũ, theo deal). Có ngày thì chuyển nguyên cho tao_sx_con (491 / 520): ngày không ở quá khứ,
--   thẻ mới được đánh dấu ngày lắp riêng (lap_rieng), hạn = lắp − 2 lùi ngày nghỉ, không dời theo deal, sửa sau bằng dat_ngay_lap_rieng (531).
--   Thân lấy từ 495 (file số lớn nhất định nghĩa hàm này); chỉ thêm tham số và khoá 'ngay_lap' trong dữ liệu gửi tao_sx_con.
--   Đổi chữ ký nên phải drop + create (để hai bản cùng tên thì gọi 2 tham số thành mơ hồ). Quyền y như 495: "Đơn phát sinh / Đặt xưởng khác"
--   của thẻ Sản xuất. Không ai thấy hay làm thêm gì ngoài ô ngày. Không sửa tao_sx_con, 5 hàm chung. Hoàn tác: 535_don_lam_lai_ngay_lap_rollback.sql.
begin;

drop function public.tao_don_lam_lai(uuid, text);
create function public.tao_don_lam_lai(p_su_co uuid, p_tieu_de text default null, p_ngay_lap date default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; l public.ban_ghi; v_sx uuid; v_id uuid; v_noi text; v_tin text; r record;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_su_co for update;
  if not found or p.su_co is null then raise exception 'Không có sự cố này'; end if;
  select * into l from public.ban_ghi where id = p.ban_ghi_id;
  v_sx := public.the_sx_cua_ld(l.id);
  if v_sx is null or not public.co_quyen_ban_ghi(v_sx, 'dat_xuong') then
    raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501';
  end if;
  if p.don_lam_lai_id is not null then raise exception 'Sự cố này đã có đơn làm lại'; end if;
  if p.dong_luc is not null then raise exception 'Sự cố đã đóng'; end if;
  v_noi := coalesce(p.ghi_chu, p.loai_ten);
  v_id := public.tao_sx_con(v_sx, 'phat_sinh', jsonb_strip_nulls(jsonb_build_object(
    'tieu_de', coalesce(nullif(trim(coalesce(p_tieu_de, '')), ''), left('Làm lại — ' || v_noi, 300)),
    'ghi_chu', 'Từ sự cố ở ' || public.nhan_ban_ghi(l) || ': ' || v_noi,
    'ngay_lap', p_ngay_lap)));   -- 535
  update public.ban_ghi_phat_sinh set don_lam_lai_id = v_id where id = p_su_co;
  v_tin := left('Đã tạo đơn làm lại ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' cho sự cố ở '
    || public.nhan_ban_ghi(l) || ': ' || v_noi || coalesce('. Ngày lắp lần 2: ' || to_char(p_ngay_lap, 'DD/MM/YYYY'), ''), 500);   -- 535: kèm ngày lắp lần 2
  for r in
    select distinct on (x.nv) x.nv, x.the, x.hst from (
      select l.phu_trach_id nv, l.id the, l.he_sinh_thai_id hst, 1 uu
      union all select y, l.id, l.he_sinh_thai_id, 1 from public.nguoi_theo_vai(l.cong_ty_id, 'dieu_phoi_vc') y
      union all select n.nhan_vien_id, l.id, l.he_sinh_thai_id, 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = l.id
      union all select d.phu_trach_id, d.id, d.he_sinh_thai_id, 2 from public.ban_ghi d where d.id = public.the_deal_goc(l.id)
    ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
  loop
    perform public.gui_thong_bao(r.hst, r.nv, v_tin, r.the);
  end loop;
  return v_id;
end $$;
revoke execute on function public.tao_don_lam_lai(uuid, text, date) from public, anon;
grant execute on function public.tao_don_lam_lai(uuid, text, date) to authenticated;

insert into public.schema_migrations (ten) values ('535_don_lam_lai_ngay_lap');
commit;
