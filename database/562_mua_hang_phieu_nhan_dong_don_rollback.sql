-- Hoàn tác 562. Chỉ chạy khi chưa có đơn "dong" (ràng buộc cũ không nhận trạng thái này). Phiếu nhận bị bỏ cùng bảng.
begin;
do $$ begin
  if exists (select 1 from public.don_mua where trang_thai = 'dong') then raise exception 'Đã có đơn mua đóng còn thiếu — không hoàn tác 562 được'; end if;
end $$;
drop function public.dong_don_mua(uuid, text);
drop function public.nhan_hang_don_mua(uuid, uuid, jsonb, jsonb);
create function public.nhan_hang_don_mua(p_id uuid, p_kho uuid, p_ds jsonb) returns void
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
revoke execute on function public.nhan_hang_don_mua(uuid, uuid, jsonb) from public, anon;
grant execute on function public.nhan_hang_don_mua(uuid, uuid, jsonb) to authenticated;
drop table public.phieu_nhan_dong;
drop table public.phieu_nhan;
alter table public.don_mua drop column ly_do_dong, drop column dong_luc;
alter table public.don_mua drop constraint don_mua_trang_thai_check;
alter table public.don_mua add constraint don_mua_trang_thai_check check (trang_thai in ('nhap', 'da_gui', 'ncc_xac_nhan', 've_mot_phan', 'da_ve', 'huy'));
create or replace function public.doi_trang_thai_don_mua(p_id uuid, p_trang_thai text, p_ly_do text default null) returns void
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

create or replace function public.luu_ncc(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.tao', 'Cần quyền lập đơn mua để sửa nhà cung cấp');
  if p_id is null then
    insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten, sdt, email, ma_so_thue, dia_chi, ghi_chu, tao_boi)
    select c.he_sinh_thai_id, p_cong_ty, trim(p_du_lieu ->> 'ten'), nullif(p_du_lieu ->> 'sdt', ''), nullif(p_du_lieu ->> 'email', ''),
           nullif(p_du_lieu ->> 'ma_so_thue', ''), nullif(p_du_lieu ->> 'dia_chi', ''), nullif(p_du_lieu ->> 'ghi_chu', ''), public.toi()
    from public.cong_ty c where c.id = p_cong_ty returning id into v_id;
  else
    update public.nha_cung_cap set ten = coalesce(trim(p_du_lieu ->> 'ten'), ten),
      sdt = case when p_du_lieu ? 'sdt' then nullif(p_du_lieu ->> 'sdt', '') else sdt end,
      email = case when p_du_lieu ? 'email' then nullif(p_du_lieu ->> 'email', '') else email end,
      ma_so_thue = case when p_du_lieu ? 'ma_so_thue' then nullif(p_du_lieu ->> 'ma_so_thue', '') else ma_so_thue end,
      dia_chi = case when p_du_lieu ? 'dia_chi' then nullif(p_du_lieu ->> 'dia_chi', '') else dia_chi end,
      ghi_chu = case when p_du_lieu ? 'ghi_chu' then nullif(p_du_lieu ->> 'ghi_chu', '') else ghi_chu end,
      dang_dung = coalesce((p_du_lieu ->> 'dang_dung')::boolean, dang_dung)
    where id = p_id and cong_ty_id = p_cong_ty returning id into v_id;
    if v_id is null then raise exception 'Không có nhà cung cấp này'; end if;
  end if;
  return v_id;
end $function$;

create or replace function public.luu_kho(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'kho.kiem_ke', 'Cần quyền kiểm kê / quản lý kho');
  if p_id is null then
    insert into public.kho (he_sinh_thai_id, cong_ty_id, ten, dia_chi) select c.he_sinh_thai_id, p_cong_ty, trim(p_du_lieu ->> 'ten'), nullif(p_du_lieu ->> 'dia_chi', '')
    from public.cong_ty c where c.id = p_cong_ty returning id into v_id;
  else
    update public.kho set ten = coalesce(trim(p_du_lieu ->> 'ten'), ten),
      dia_chi = case when p_du_lieu ? 'dia_chi' then nullif(p_du_lieu ->> 'dia_chi', '') else dia_chi end,
      dang_dung = coalesce((p_du_lieu ->> 'dang_dung')::boolean, dang_dung)
    where id = p_id and cong_ty_id = p_cong_ty returning id into v_id;
    if v_id is null then raise exception 'Không có kho này'; end if;
  end if;
  return v_id;
end $function$;

create or replace function public.xuat_kho(p_kho uuid, p_ds jsonb, p_ban_ghi uuid, p_ghi_chu text) returns void
language plpgsql security definer set search_path to '' as $function$
declare k public.kho; v jsonb; t record; v_sl numeric; v_hang uuid;
begin
  select * into k from public.kho where id = p_kho;
  if not found then raise exception 'Không có kho này'; end if;
  perform public.kiem_quyen_ct(k.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho');
  if p_ban_ghi is not null and not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id
      where b.id = p_ban_ghi and b.cong_ty_id = k.cong_ty_id and m.ma = 'san_xuat' and b.da_xoa_luc is null) then
    raise exception 'Thẻ Sản xuất không thuộc công ty của kho';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) not between 1 and 100 then raise exception 'Cần 1–100 dòng xuất'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_hang := (v ->> 'hang_hoa_id')::uuid; v_sl := (v ->> 'so_luong')::numeric;
    if coalesce(v_sl, 0) <= 0 then raise exception 'Số lượng xuất phải > 0'; end if;
    perform pg_advisory_xact_lock(hashtext(p_kho::text || v_hang::text));
    select * into t from public.ton_mot(p_kho, v_hang);
    if t.so_luong < v_sl then
      raise exception 'Không đủ tồn "%": còn %', (select ten from public.hang_hoa where id = v_hang), trim(to_char(t.so_luong, 'FM999999990.###'));
    end if;
    insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, ban_ghi_id, ghi_chu, nguoi_tao)
    values (k.he_sinh_thai_id, k.cong_ty_id, p_kho, v_hang, 'xuat', v_sl, case when t.so_luong > 0 then round(t.gia_tri / t.so_luong, 4) else 0 end,
            p_ban_ghi, nullif(left(trim(p_ghi_chu), 500), ''), public.toi());
  end loop;
end $function$;

create or replace function public.chi_tiet_don_mua(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare d public.don_mua; v_gia boolean;
begin
  select * into d from public.don_mua where id = p_id;
  if not found or not (public.co_quyen(d.cong_ty_id, 'thu_mua.xem') or public.co_quyen(d.cong_ty_id, 'kho.xem')) then
    raise exception 'Không có quyền xem đơn mua này' using errcode = '42501';
  end if;
  v_gia := public.co_quyen(d.cong_ty_id, 'thu_mua.xem');
  return jsonb_build_object('id', d.id, 'so', d.so, 'ma', public.ma_don_mua(d.so), 'trang_thai', d.trang_thai, 'ngay', d.ngay, 'ngay_hen_giao', d.ngay_hen_giao,
    'ghi_chu', d.ghi_chu, 'ly_do_huy', d.ly_do_huy, 'ncc_id', d.ncc_id, 'kho_id', d.kho_id, 'xem_gia', v_gia,
    'ncc', (select jsonb_build_object('ten', n.ten, 'sdt', n.sdt, 'email', n.email, 'ma_so_thue', n.ma_so_thue, 'dia_chi', n.dia_chi) from public.nha_cung_cap n where n.id = d.ncc_id),
    'kho', (select ten from public.kho where id = d.kho_id), 'nguoi_tao', (select ho_ten from public.nhan_vien where id = d.nguoi_tao),
    'cong_ty', (select ten from public.cong_ty where id = d.cong_ty_id),
    'tong', case when v_gia then (select coalesce(sum(so_luong * don_gia), 0) from public.don_mua_dong where don_mua_id = d.id) end,
    'dong', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'hang_hoa_id', l.hang_hoa_id, 'ma', h.ma, 'ten', l.ten, 'don_vi', l.don_vi, 'so_luong', l.so_luong,
        'da_nhan', l.da_nhan, 'yeu_cau_id', l.yeu_cau_id, 'the', (select '#' || b.so || ' ' || b.tieu_de from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id where y.id = l.yeu_cau_id))
        || case when v_gia then jsonb_build_object('don_gia', l.don_gia) else '{}' end order by l.thu_tu), '[]')
      from public.don_mua_dong l left join public.hang_hoa h on h.id = l.hang_hoa_id where l.don_mua_id = d.id));
end $function$;

delete from public.schema_migrations where ten = '562_mua_hang_phieu_nhan_dong_don';
commit;
