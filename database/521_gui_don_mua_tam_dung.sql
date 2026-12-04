-- 521: KHÔNG GỬI ĐƯỢC ĐƠN MUA NHÁP CÓ VẬT TƯ ĐANG "TẠM DỪNG" / ĐÃ HUỶ (soát Sản xuất 04/12/2026, docs/soat/san-xuat.md CHẶN-2).
--   Lỗi: deal Thua / huỷ / xoá hoặc Sale "Tạm dừng lệnh" (468 / 505) chuyển yêu cầu "chờ mua" → "tạm dừng", kể cả yêu cầu đã nằm trong đơn
--   mua NHÁP. Nhánh gửi của doi_trang_thai_don_mua (thân 492) không kiểm → đơn đi tới nhà cung cấp cho một deal đã dừng; mở lại deal thì yêu cầu
--   về "chờ mua" trong khi đơn đã gửi (trạng thái lệch). 468 chỉ chặn THÊM yêu cầu, không chặn GỬI đơn.
--   Sửa: gửi đơn (nhap → da_gui) bị chặn khi có dòng gắn yêu cầu không còn "chờ mua" (tạm dừng / huỷ / đã đặt / đã về), báo tên vật tư.
--   Người mua bỏ dòng đó ở đơn nháp (luu_don_mua — đã bắt yêu cầu phải "chờ mua") hoặc huỷ đơn, rồi gửi. Dòng không gắn yêu cầu: như cũ.
--   Khoá yêu cầu (for update) trước khi kiểm để không lọt khi deal dừng cùng lúc.
--   Thân 492, chỉ thêm khối kiểm ở nhánh da_gui. Không đổi quyền. Không sửa 5 hàm chung. Hoàn tác: 521_gui_don_mua_tam_dung_rollback.sql.
begin;

-- doi_trang_thai_don_mua: thân 492; 521 thêm khối kiểm "521" ở nhánh da_gui
CREATE OR REPLACE FUNCTION public.doi_trang_thai_don_mua(p_id uuid, p_trang_thai text, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; r record; v_ten text;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  if p_trang_thai = 'da_gui' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để gửi');
    if d.trang_thai <> 'nhap' then raise exception 'Chỉ gửi được đơn nháp'; end if;
    if d.ncc_id is null then raise exception 'Chọn nhà cung cấp trước khi gửi'; end if;
    -- 521: mọi yêu cầu gắn với đơn phải còn "chờ mua" (deal dừng / lệnh tạm dừng → "tạm dừng", không được gửi đi)
    perform 1 from public.yeu_cau_vat_tu where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) for update;
    select string_agg(distinct y.ten, ', ') into v_ten from public.yeu_cau_vat_tu y
    where y.id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and y.trang_thai <> 'cho_mua';
    if v_ten is not null then
      raise exception 'Đơn có vật tư không còn chờ mua (tạm dừng / đã huỷ): % — bỏ dòng đó khỏi đơn nháp rồi gửi', left(v_ten, 300);
    end if;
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
