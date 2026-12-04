-- Hoàn tác 521: doi_trang_thai_don_mua về thân 492 (gửi được đơn nháp có vật tư tạm dừng — lỗi CHẶN-2).
begin;

CREATE OR REPLACE FUNCTION public.doi_trang_thai_don_mua(p_id uuid, p_trang_thai text, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; r record;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  if p_trang_thai = 'da_gui' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để gửi');
    if d.trang_thai <> 'nhap' then raise exception 'Chỉ gửi được đơn nháp'; end if;
    if d.ncc_id is null then raise exception 'Chọn nhà cung cấp trước khi gửi'; end if;
    update public.yeu_cau_vat_tu set trang_thai = 'da_dat', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'cho_mua';
    -- 492: người tạo yêu cầu + người nhận của thẻ (phụ trách / quản lý Sản xuất), kèm thẻ
    for r in select * from public.nguoi_nhan_don_mua(d.id) loop
      continue when r.nhan_vien_id is not distinct from public.toi();
      perform public.gui_thong_bao(d.he_sinh_thai_id, r.nhan_vien_id, 'Vật tư của ' || coalesce(public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = r.ban_ghi_id)), 'thẻ')
        || ' đã đặt mua — đơn ' || public.ma_don_mua(d.so) || coalesce(', hẹn giao ' || to_char(d.ngay_hen_giao, 'DD/MM/YYYY'), ''), r.ban_ghi_id);
    end loop;
  elsif p_trang_thai = 'ncc_xac_nhan' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.tao', 'Cần quyền lập đơn mua');
    if d.trang_thai <> 'da_gui' then raise exception 'Chỉ ghi NCC xác nhận cho đơn đã gửi'; end if;
  elsif p_trang_thai = 'huy' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để huỷ');
    if d.trang_thai not in ('nhap', 'da_gui', 'ncc_xac_nhan') then raise exception 'Đơn đã nhận hàng không huỷ được'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
    -- 492 (#9): yêu cầu đã đặt → "tạm dừng" (không về "chờ mua" để khỏi bị mua lại), báo người tạo + người nhận của thẻ
    update public.yeu_cau_vat_tu set trang_thai = 'tam_dung', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'da_dat';
    if d.trang_thai <> 'nhap' then
      for r in select * from public.nguoi_nhan_don_mua(d.id) loop
        continue when r.nhan_vien_id is not distinct from public.toi();
        perform public.gui_thong_bao(d.he_sinh_thai_id, r.nhan_vien_id, left('Đơn mua ' || public.ma_don_mua(d.so) || ' đã huỷ: ' || trim(p_ly_do)
          || ' — vật tư của ' || coalesce(public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = r.ban_ghi_id)), 'thẻ')
          || ' chuyển "Tạm dừng". Vẫn cần thì bấm "Mua tiếp", không cần thì huỷ yêu cầu.', 500), r.ban_ghi_id);
      end loop;
    end if;
    update public.don_mua set ly_do_huy = left(trim(p_ly_do), 500) where id = d.id;
  else
    raise exception 'Trạng thái không hợp lệ';
  end if;
  update public.don_mua set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = d.id;
end $function$;

commit;
