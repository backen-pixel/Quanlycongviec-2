-- 612: PM ĐỀ NGHỊ XẾP LẠI LỆNH XƯỞNG, XƯỞNG DUYỆT (docs/36 D1, pkmax-bit chốt 15/12: "PM đề nghị, xưởng duyệt").
--   Dùng lại bảng và luồng duyệt của Đề nghị đổi hạn (415) với loại mới 'ngay_xong' = ngày xưởng dự kiến xong (ban_ghi.ngay_xong_kh, 272).
--   · gui_de_nghi_xep_lenh(thẻ SX, ngày, lý do): chỉ Sale điều khiển của deal gốc (sale_dieu_khien_ld 402) mà KHÔNG sửa được thẻ SX.
--     Chặn: thẻ không phải Sản xuất / đã kết thúc, ngày đã qua, trùng ngày đang đặt, sau ngày lấy hàng / lắp (han_xuong 272), lý do < 3 ký tự,
--     đã có đề nghị cùng loại đang chờ. Báo phụ trách thẻ SX.
--   · duyet_de_nghi_doi_han (thân 415, file cuối ghi hàm này): thêm nhánh 'ngay_xong' → dat_ngay_xong_kh với quyền của người duyệt (quyền sửa
--     thẻ SX, như loại han_chot), lý do vào nhật ký (app.ly_do). Tin báo ghi đúng tên loại.
--   KHÔNG NỚI quyền: Sale chỉ gửi đề nghị (dữ liệu hai bên đã thấy: tên thẻ, ngày); người đổi ngày vẫn là người của xưởng, qua hàm cũ.
--   Không sửa 5 hàm chung. Hoàn tác: 612_de_nghi_xep_lenh_xuong_rollback.sql.
alter table public.de_nghi_doi_han drop constraint de_nghi_doi_han_loai_check;
alter table public.de_nghi_doi_han add constraint de_nghi_doi_han_loai_check check (loai in ('han_chot', 'ngay_lap', 'ngay_xong'));

create function public.gui_de_nghi_xep_lenh(p_the uuid, p_ngay date, p_ly_do text) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ly text := trim(coalesce(p_ly_do, '')); v_id uuid; v_han date;
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select x.* into b from public.ban_ghi x join public.module m on m.id = x.module_id
  where x.id = p_the and x.da_xoa_luc is null and m.ma = 'san_xuat';
  if not found then raise exception 'Đề nghị xếp lại lệnh gửi cho thẻ Sản xuất' using errcode = '42501'; end if;
  if not public.sale_dieu_khien_ld(p_the) then raise exception 'Chỉ người giữ deal gốc gửi được đề nghị này' using errcode = '42501'; end if;
  if public.co_quyen_ban_ghi(p_the, 'sua') then raise exception 'Bạn sửa được thẻ này — xếp thẳng ở Kế hoạch sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if p_ngay is null then raise exception 'Chọn ngày xưởng xong'; end if;
  if p_ngay < v_hom then raise exception 'Ngày % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY'); end if;
  if p_ngay is not distinct from b.ngay_xong_kh then raise exception 'Ngày mới trùng ngày xưởng đang xếp'; end if;
  v_han := public.han_xuong(p_the);
  if v_han is not null and p_ngay > v_han then
    raise exception 'Ngày xong % sau ngày % (%) — dời ngày lắp ở deal trước', to_char(p_ngay, 'DD/MM/YYYY'),
      case when public.the_ldvc_cua(p_the) is not null then 'lấy hàng' else 'lắp' end, to_char(v_han, 'DD/MM/YYYY');
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do (từ 3 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  begin
    insert into public.de_nghi_doi_han (he_sinh_thai_id, ban_ghi_id, the_gui, loai, han_cu, han_moi, ly_do, nguoi_gui)
    values (b.he_sinh_thai_id, b.id, public.the_deal_goc(p_the), 'ngay_xong', b.ngay_xong_kh, p_ngay, v_ly, v_toi)
    returning id into v_id;
  exception when unique_violation then
    raise exception 'Thẻ này đã có đề nghị xếp lại lệnh đang chờ duyệt';
  end;
  if b.phu_trach_id is distinct from v_toi then
    perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id, left(
      (select ho_ten from public.nhan_vien where id = v_toi) || ' đề nghị xếp lại ngày xong ' || public.nhan_ban_ghi(b) || ': '
      || coalesce(to_char(b.ngay_xong_kh, 'DD/MM/YYYY'), 'chưa xếp') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY') || ' — ' || v_ly
      || '. Duyệt ở chuông thông báo.', 500), b.id);
  end if;
  return v_id;
end $function$;
revoke execute on function public.gui_de_nghi_xep_lenh(uuid, date, text) from public, anon;
grant execute on function public.gui_de_nghi_xep_lenh(uuid, date, text) to authenticated;

create or replace function public.duyet_de_nghi_doi_han(p_id uuid, p_dong_y boolean, p_tra_loi text) returns void
language plpgsql security definer set search_path to '' as $function$
declare r public.de_nghi_doi_han; b public.ban_ghi; v_toi uuid := public.toi(); v_tra text := nullif(trim(coalesce(p_tra_loi, '')), ''); v_ly text; v_tin text;
  v_ly_cu text;
begin
  select * into r from public.de_nghi_doi_han where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(r.ban_ghi_id, case r.loai when 'ngay_lap' then 'ban_giao' else 'sua' end) then
    raise exception 'Không có quyền duyệt đề nghị này' using errcode = '42501';
  end if;
  if r.trang_thai <> 'cho' then raise exception 'Đề nghị đã được xử lý'; end if;
  if length(v_tra) > 300 then raise exception 'Trả lời tối đa 300 ký tự'; end if;
  if p_dong_y then
    v_ly := left('Đề nghị của ' || (select ho_ten from public.nhan_vien where id = r.nguoi_gui) || ': ' || r.ly_do, 500);
    if r.loai = 'ngay_lap' then
      perform public.dat_ngay_lap(r.ban_ghi_id, r.han_moi, v_ly, r.ben_tre);
    elsif r.loai = 'ngay_xong' then
      -- 612: xưởng duyệt → hàm xếp lịch cũ (272) với quyền của người duyệt; lý do vào nhật ký
      v_ly_cu := current_setting('app.ly_do', true);
      perform set_config('app.ly_do', v_ly, true);
      perform public.dat_ngay_xong_kh(r.ban_ghi_id, r.han_moi);
      perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
    else
      perform public.sua_ban_ghi(r.ban_ghi_id, jsonb_build_object('han_chot', r.han_moi, 'ly_do', v_ly) || jsonb_strip_nulls(jsonb_build_object('ben_tre', r.ben_tre)));
    end if;
  elsif v_tra is null then
    raise exception 'Ghi lý do từ chối';
  end if;
  update public.de_nghi_doi_han set trang_thai = case when p_dong_y then 'duyet' else 'tu_choi' end, nguoi_duyet = v_toi, tra_loi = v_tra, xu_ly_luc = now()
  where id = p_id;
  select * into b from public.ban_ghi where id = r.ban_ghi_id;
  v_tin := left('Đề nghị ' || case r.loai when 'ngay_lap' then 'dời ngày lắp ' when 'ngay_xong' then 'xếp lại ngày xong ' else 'đổi hạn ' end
    || public.nhan_ban_ghi(b) || ' '
    || coalesce(to_char(r.han_cu, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(r.han_moi, 'DD/MM/YYYY')
    || case when p_dong_y then ': đã duyệt' else ': bị từ chối' end || ' bởi ' || (select ho_ten from public.nhan_vien where id = v_toi)
    || coalesce(' — ' || v_tra, ''), 500);
  perform public.gui_thong_bao(r.he_sinh_thai_id, r.nguoi_gui, v_tin, r.the_gui);
  if b.phu_trach_id is distinct from v_toi and b.phu_trach_id is distinct from r.nguoi_gui then
    perform public.gui_thong_bao(r.he_sinh_thai_id, b.phu_trach_id, v_tin, b.id);
  end if;
end $function$;
