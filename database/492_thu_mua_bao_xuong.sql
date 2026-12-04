-- 492: THU MUA — TIN TỚI ĐÚNG NGƯỜI CỦA XƯỞNG, HUỶ ĐƠN MUA → "TẠM DỪNG", ĐỔI NGÀY HẸN GIAO, XƯỞNG XEM TRẠNG THÁI ĐƠN MUA
--   (thử vai: bai-hoc-2.md 5.1 #6 — ca 16, 29, 13; #9 — ca 20, 23, 16).
--   1. #6: tin "đã đặt mua" (gửi đơn) và "đã về" (nhận đủ) trước chỉ tới người tạo yêu cầu — yêu cầu tự tạo lúc bàn giao đứng tên Sale,
--      người không mở được thẻ Sản xuất ở công ty khác. Nay gửi thêm người nhận của thẻ (nguoi_nhan_the_sx 490: phụ trách; chưa có thì
--      quản lý Sản xuất của xưởng), kèm liên kết thẻ. Không đổi tên người tạo.
--      Tin "đổi ngày lắp" (dat_ngay_lap 475) chỉ tới phụ trách + thành viên thẻ → thẻ Sản xuất CHƯA có phụ trách: trigger báo quản lý
--      Sản xuất của xưởng (ca 29). Không sửa dat_ngay_lap.
--   2. #9: người mua huỷ đơn đã gửi → yêu cầu "đã đặt" về "tạm dừng" (468) thay vì "chờ mua" (dễ bị mua lại), báo người tạo + người nhận
--      của thẻ. tiep_tuc_yeu_cau_vat_tu: "tạm dừng" → "chờ mua" (người sửa được thẻ, không phải thành viên chéo, hoặc người lập đơn mua),
--      báo người mua; thẻ đang khoá do deal huỷ / xoá (468) thì không cho.
--      doi_ngay_hen_giao: người lập đơn mua (thu_mua.tao) đổi ngày hẹn giao của đơn ĐÃ GỬI (đã gửi / NCC xác nhận / về một phần), bắt
--      lý do, ghi nhật ký, báo người tạo yêu cầu + người nhận của thẻ. Đơn nháp vẫn sửa ở luu_don_mua.
--      ds_yeu_cau_vat_tu (xem thẻ) trả thêm TRẠNG THÁI + ngày hẹn giao của đơn mua (không giá, không nhà cung cấp) — chỉ cho người cùng
--      công ty với thẻ (thành viên chéo công ty không thấy thêm). Mã đơn đã có từ 264.
--   Thay thân: doi_trang_thai_don_mua, nhan_hang_don_mua (264), ds_yeu_cau_vat_tu (268). Không đụng luu_don_mua, huy_yeu_cau_vat_tu (468),
--   5 hàm chung. NỚI một chỗ: người xem được thẻ Sản xuất (cùng công ty) thấy trạng thái + ngày hẹn giao đơn mua của yêu cầu thẻ đó
--   (bai-hoc-2 #9 / #15: trạng thái không giá = làm ngay). Hoàn tác: 492_thu_mua_bao_xuong_rollback.sql.
begin;

-- Người nhận tin của các yêu cầu trong một đơn mua: (người tạo yêu cầu ∪ người nhận của thẻ) theo từng thẻ. Hàm nội bộ.
create function public.nguoi_nhan_don_mua(p_don uuid) returns table (nhan_vien_id uuid, ban_ghi_id uuid)
language sql stable security definer set search_path = '' as $$
  select distinct n, y.ban_ghi_id from public.don_mua_dong l join public.yeu_cau_vat_tu y on y.id = l.yeu_cau_id
  cross join lateral (select y.nguoi_tao union select public.nguoi_nhan_the_sx(y.ban_ghi_id)) x(n)
  where l.don_mua_id = p_don and n is not null
$$;
revoke execute on function public.nguoi_nhan_don_mua(uuid) from public, anon, authenticated;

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

-- p_ds = [{ dong_id, so_luong }] (thân 264). 492: tin "đã về" tới người tạo yêu cầu + người nhận của thẻ.
CREATE OR REPLACE FUNCTION public.nhan_hang_don_mua(p_id uuid, p_kho uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; v jsonb; l public.don_mua_dong; y public.yeu_cau_vat_tu; n uuid; v_sl numeric;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho để nhận hàng');
  if d.trang_thai not in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') then raise exception 'Đơn chưa gửi hoặc đã nhận đủ / huỷ'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) = 0 then raise exception 'Chọn dòng nhận hàng'; end if;
  if p_kho is not null and not exists (select 1 from public.kho where id = p_kho and cong_ty_id = d.cong_ty_id and dang_dung) then raise exception 'Kho không hợp lệ'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_sl := (v ->> 'so_luong')::numeric;
    continue when coalesce(v_sl, 0) = 0;
    select * into l from public.don_mua_dong where id = (v ->> 'dong_id')::uuid and don_mua_id = d.id for update;
    if not found then raise exception 'Dòng không thuộc đơn này'; end if;
    if v_sl < 0 or l.da_nhan + v_sl > l.so_luong then raise exception 'Nhận quá số lượng đặt ở dòng "%"', l.ten; end if;
    if l.hang_hoa_id is not null then
      if coalesce(p_kho, d.kho_id) is null then raise exception 'Chọn kho nhận hàng'; end if;
      insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, don_mua_dong_id, ghi_chu, nguoi_tao)
      values (d.he_sinh_thai_id, d.cong_ty_id, coalesce(p_kho, d.kho_id), l.hang_hoa_id, 'nhap', v_sl, l.don_gia, l.id, 'Nhận hàng ' || public.ma_don_mua(d.so), public.toi());
    end if;
    update public.don_mua_dong set da_nhan = da_nhan + v_sl where id = l.id;
    if l.da_nhan + v_sl = l.so_luong and l.yeu_cau_id is not null then
      update public.yeu_cau_vat_tu set trang_thai = 'da_ve', cap_nhat_luc = now() where id = l.yeu_cau_id returning * into y;
      foreach n in array array(select y.nguoi_tao union select public.nguoi_nhan_the_sx(y.ban_ghi_id)) loop
        continue when n is null or n = public.toi();
        perform public.gui_thong_bao(d.he_sinh_thai_id, n, 'Vật tư "' || l.ten || '" đã về (đơn ' || public.ma_don_mua(d.so) || ')', y.ban_ghi_id);
      end loop;
    end if;
  end loop;
  update public.don_mua set trang_thai = case when not exists (select 1 from public.don_mua_dong where don_mua_id = d.id and da_nhan < so_luong) then 'da_ve' else 've_mot_phan' end,
    kho_id = coalesce(p_kho, kho_id), cap_nhat_luc = now() where id = d.id;
end $function$;

-- Vật tư của thẻ (thân 268). 492: + trạng thái / ngày hẹn giao của đơn mua (không giá, không NCC) cho người cùng công ty với thẻ.
CREATE OR REPLACE FUNCTION public.ds_yeu_cau_vat_tu(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_cung boolean;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  v_cung := not public.toi_la_thanh_vien_cheo(p_ban_ghi);
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong, 'can_ngay', y.can_ngay,
      'ghi_chu', y.ghi_chu, 'loai_mua', y.loai_mua, 'trang_thai', y.trang_thai, 'ly_do_huy', y.ly_do_huy, 'tao_luc', y.tao_luc, 'nguoi_tao', nv.ho_ten,
      'don_mua', public.ma_don_mua(dm.so))
      || case when v_cung and dm.id is not null then jsonb_build_object('don_mua_trang_thai', dm.trang_thai, 'ngay_hen_giao', dm.ngay_hen_giao) else '{}' end
    order by y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y left join public.nhan_vien nv on nv.id = y.nguoi_tao
    left join lateral (select d.* from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id
                       where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' limit 1) dm on true
    where y.ban_ghi_id = p_ban_ghi);
end $function$;

-- "Tạm dừng" → "chờ mua" (sau khi đơn mua bị huỷ mà vẫn cần mua). Cùng người được huỷ yêu cầu (468).
create function public.tiep_tuc_yeu_cau_vat_tu(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare y public.yeu_cau_vat_tu; b public.ban_ghi; n uuid;
begin
  select * into y from public.yeu_cau_vat_tu where id = p_id for update;
  if not found or not ((public.co_quyen_ban_ghi(y.ban_ghi_id, 'sua') and not public.toi_la_thanh_vien_cheo(y.ban_ghi_id)) or public.co_quyen(y.cong_ty_id, 'thu_mua.tao')) then
    raise exception 'Không có quyền với yêu cầu này' using errcode = '42501';
  end if;
  if y.trang_thai <> 'tam_dung' then raise exception 'Chỉ mua tiếp được yêu cầu đang tạm dừng'; end if;
  if public.the_khoa_do_deal(y.ban_ghi_id) is not null then raise exception 'Deal gốc đã huỷ / bị xoá — thẻ đang khoá, không mua tiếp'; end if;
  update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where id = p_id;
  select * into b from public.ban_ghi where id = y.ban_ghi_id;
  for n in select public.nguoi_co_quyen(y.cong_ty_id, 'thu_mua.tao') loop
    continue when n is not distinct from public.toi();
    perform public.gui_thong_bao(y.he_sinh_thai_id, n, left('Vật tư "' || y.ten || '" của ' || public.nhan_ban_ghi(b) || ' chờ mua lại (đơn trước đã huỷ)', 500), y.ban_ghi_id);
  end loop;
end $$;
revoke execute on function public.tiep_tuc_yeu_cau_vat_tu(uuid) from public, anon;
grant execute on function public.tiep_tuc_yeu_cau_vat_tu(uuid) to authenticated;

-- Đổi ngày hẹn giao của đơn đã gửi (NCC hẹn lại). Bắt lý do, ghi nhật ký, báo người tạo yêu cầu + người nhận của thẻ.
create function public.doi_ngay_hen_giao(p_id uuid, p_ngay date, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_mua; r record; v_ly text := trim(coalesce(p_ly_do, ''));
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.tao', 'Cần quyền lập đơn mua');
  if d.trang_thai not in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') then raise exception 'Chỉ đổi ngày hẹn giao của đơn đã gửi, chưa nhận đủ (đơn nháp sửa ở đơn)'; end if;
  if p_ngay is null then raise exception 'Chọn ngày hẹn giao mới'; end if;
  if p_ngay < d.ngay then raise exception 'Ngày hẹn giao trước ngày đặt đơn'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi ngày hẹn giao (từ 3 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  if d.ngay_hen_giao is not distinct from p_ngay then return; end if;
  update public.don_mua set ngay_hen_giao = p_ngay, cap_nhat_luc = now() where id = d.id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'don_mua', d.id::text, 'UPDATE', jsonb_build_object('ngay_hen_giao', d.ngay_hen_giao),
          jsonb_build_object('ngay_hen_giao', p_ngay, 'ly_do', v_ly), d.cong_ty_id, d.he_sinh_thai_id);
  for r in select * from public.nguoi_nhan_don_mua(d.id) loop
    continue when r.nhan_vien_id is not distinct from public.toi();
    perform public.gui_thong_bao(d.he_sinh_thai_id, r.nhan_vien_id, left('Đơn mua ' || public.ma_don_mua(d.so) || ' (vật tư của '
      || coalesce(public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = r.ban_ghi_id)), 'thẻ') || ') đổi ngày hẹn giao: '
      || coalesce(to_char(d.ngay_hen_giao, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY') || ' — ' || v_ly, 500), r.ban_ghi_id);
  end loop;
end $$;
revoke execute on function public.doi_ngay_hen_giao(uuid, date, text) from public, anon;
grant execute on function public.doi_ngay_hen_giao(uuid, date, text) to authenticated;

-- #6: ngày lắp của thẻ Sản xuất CHƯA có phụ trách đổi → báo quản lý Sản xuất (dat_ngay_lap chỉ báo phụ trách + thành viên).
create function public.bao_doi_ngay_lap_chua_phu_trach() returns trigger
language plpgsql security definer set search_path = '' as $$
declare n uuid; v_ly text := nullif(current_setting('app.ly_do', true), '');
begin
  if (select ma from public.module where id = new.module_id) <> 'san_xuat' then return null; end if;
  foreach n in array array(select public.nguoi_quan_ly_module(new.cong_ty_id, 'san_xuat')) loop
    continue when n is not distinct from public.toi()
      or exists (select 1 from public.ban_ghi_nguoi g where g.ban_ghi_id = new.id and g.nhan_vien_id = n);   -- thành viên đã nhận tin 475
    perform public.gui_thong_bao(new.he_sinh_thai_id, n, left('Ngày lắp của ' || public.nhan_ban_ghi(new) || ' đổi: '
      || to_char(old.ngay_lap, 'DD/MM/YYYY') || ' → ' || coalesce(to_char(new.ngay_lap, 'DD/MM/YYYY'), 'bỏ ngày') || coalesce(' — ' || v_ly, '')
      || '. Lệnh chưa có người phụ trách — giao người.', 500), new.id);
  end loop;
  return null;
end $$;
create trigger bao_doi_ngay_lap_chua_phu_trach after update of ngay_lap on public.ban_ghi
  for each row when (old.ngay_lap is not null and old.ngay_lap is distinct from new.ngay_lap and new.phu_trach_id is null
                     and new.ket_thuc_luc is null and new.da_xoa_luc is null)
  execute function public.bao_doi_ngay_lap_chua_phu_trach();
revoke execute on function public.bao_doi_ngay_lap_chua_phu_trach() from public, anon, authenticated;

commit;
