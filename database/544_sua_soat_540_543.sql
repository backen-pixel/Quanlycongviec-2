-- 544: SỬA SAU SOÁT 540–543 ([pkmax-bit 07/12], soát phiên mới — 3 CHẶN + 3 NÊN SỬA). 540–543 đã chạy trên dev nên sửa bằng file mới.
--   CHẶN 1 · the_trong_du_an (542): trả mọi thẻ cùng công ty với deal kèm tên → người công ty khác xem được một thẻ trong chuỗi là đọc được tên
--     deal / thẻ SX của công ty A. Nay chỉ trả thẻ người gọi có quyền xem (co_quyen_ban_ghi 'xem'); test chéo công ty.
--   CHẶN 2 · viec_mo_lap_chu (495): 543 để đơn làm lại đã xong (chờ lắp lần 2) ở don_cho → chặn nghiệm thu Lắp đặt mãi mãi (kể cả khi lần 2 đã lắp),
--     bắt lý do và gửi tin sai. Nay đơn da_xong chỉ hiện ở danh sách, không tính là việc mở.
--   CHẶN 3 · doi_cong_ty_xoa_gia (540): xoá giá công ty cũ không để dấu vết (bảng giá không có trigger nhật ký). Nay ghi một dòng nhat_ky
--     (giá cũ, công ty cũ, lý do từ app.ly_do của hàm gọi) trước khi xoá.
--   NÊN SỬA · them_o_phat_sinh: câu lỗi trùng ô chỉ ghi số thẻ, không tên deal. · ps_the_dich: thẻ chọn (app.ps_the_chon) phải thuộc chuỗi
--     dự án ngay trong hàm. · tao_don_lam_lai: p_hang_muc phải là mảng ≤ 50 dòng.
--   Thân hàm chép từ 542 / 543 / 495 / 540 (bản mới nhất), chỉ đổi phần ghi 544. SIẾT, không mở thêm gì. Không sửa 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 544_sua_soat_540_543_rollback.sql.
begin;

create or replace function public.the_trong_du_an(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_deal uuid; v_ct uuid;
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  v_deal := coalesce(public.the_deal_goc(p_the), p_the);
  select cong_ty_id into v_ct from public.ban_ghi where id = v_deal;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'nhan', public.nhan_ban_ghi(b), 'ma', m.ma, 'con_mo', public.ps_the_con_mo(b.id))
                   order by m.ma, b.so), '[]')
          from public.ban_ghi b join public.module m on m.id = b.module_id
          where b.id in (select public.ps_chuoi_du_an(v_deal)) and b.cong_ty_id = v_ct and b.da_xoa_luc is null
            and public.co_quyen_ban_ghi(b.id, 'xem'));   -- 544: chỉ thẻ người gọi xem được (không lộ tên thẻ / deal sang công ty khác)
end $$;

create or replace function public.viec_mo_lap_chu(v jsonb) returns text
language sql immutable set search_path = '' as $$
  select nullif(concat_ws(', ',
    -- 544: đơn đã xong ở xưởng (chờ lắp lần 2, 543) chỉ hiện ở danh sách, không tính là việc mở chặn nghiệm thu
    (select count(*) || ' đơn làm lại / xưởng khác chưa xong (' || string_agg('#' || (e ->> 'so'), ' ') || ')'
       from jsonb_array_elements(v -> 'don_cho') e where not coalesce((e ->> 'da_xong')::boolean, false) having count(*) > 0),
    case when jsonb_array_length(v -> 'su_co_mo') > 0 then jsonb_array_length(v -> 'su_co_mo') || ' sự cố chưa đóng' end), '')
$$;

create or replace function public.doi_cong_ty_xoa_gia() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select ma from public.module where id = new.module_id) in ('san_xuat', 'ldvc') then
    -- 544: ghi nhật ký giá cũ trước khi xoá (bảng giá không có trigger nhật ký); dòng ghi theo công ty cũ
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
    select auth.uid(), 'ban_ghi_nhay_cam', new.id::text, 'DELETE', jsonb_build_object('gia_tri', n.gia_tri, 'cong_ty_id', old.cong_ty_id),
           jsonb_build_object('cong_ty_id', new.cong_ty_id), old.cong_ty_id, new.he_sinh_thai_id,
           left(coalesce(nullif(current_setting('app.ly_do', true), ''), 'Đổi công ty: bỏ giá của công ty cũ'), 500)
    from public.ban_ghi_nhay_cam n where n.ban_ghi_id = new.id and n.gia_tri is not null;
    delete from public.ban_ghi_nhay_cam where ban_ghi_id = new.id;
  end if;
  return null;
end $$;

create or replace function public.them_o_phat_sinh(p_ps uuid, p_vai text, p_the uuid default null, p_ghi text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; v uuid; v_cu public.ban_ghi_viec; v_deal uuid;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_ps;
  if not found or not public.co_quyen_ban_ghi(p.ban_ghi_id, 'sua') then raise exception 'Cần quyền sửa thẻ của phát sinh' using errcode = '42501'; end if;
  if p_vai is null or p_vai not in ('sale_y_khach', 'ke_toan', 'xuong', 'lich_lap', 'sale_gia_han', 'sale_bao_khach') then raise exception 'Vai không hợp lệ'; end if;
  if length(coalesce(p_ghi, '')) > 2000 then raise exception 'Lời ghi tối đa 2000 ký tự'; end if;
  if p_the is not null then
    v_deal := coalesce(public.the_deal_goc(p.ban_ghi_id), p.ban_ghi_id);
    if p_the not in (select public.ps_chuoi_du_an(v_deal)) then raise exception 'Thẻ này không thuộc dự án của phát sinh'; end if;
  end if;
  select * into v_cu from public.ban_ghi_viec where phat_sinh_id = p_ps and ps_vai = p_vai and xong_luc is null limit 1;
  if v_cu.id is not null then
    if p_the is not null and v_cu.ban_ghi_id <> p_the then
      raise exception 'Phiếu đã có ô này đang mở ở thẻ #%, đóng ô đó trước', (select b.so from public.ban_ghi b where b.id = v_cu.ban_ghi_id);   -- 544: không ghi tên thẻ
    end if;
    if nullif(trim(coalesce(p_ghi, '')), '') is not null then
      update public.ban_ghi_viec set mo_ta = left(concat_ws(E'\n', mo_ta, trim(p_ghi)), 2000) where id = v_cu.id;
    end if;
    return v_cu.id;
  end if;
  perform set_config('app.ps_the_chon', coalesce(p_the::text, ''), true);
  perform set_config('app.ps_ghi', coalesce(p_ghi, ''), true);
  v := public.tao_o_phat_sinh(p_ps, p_vai);
  perform set_config('app.ps_the_chon', '', true);
  perform set_config('app.ps_ghi', '', true);
  if v is null then
    raise exception '%', case when p_the is not null then 'Thẻ đã chọn không nhận được ô này (khác loại, khác công ty với deal, hoặc đã kết thúc)'
                              else 'Không có thẻ của phần này trong cùng công ty với deal — báo trực tiếp bên đó' end;
  end if;
  return v;
end $$;

create or replace function public.ps_the_dich(p public.ban_ghi_phat_sinh, p_vai text) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_ct uuid; v_the uuid;
begin
  -- 542: "Thêm ô" chọn thẻ cụ thể (them_o_phat_sinh đã kiểm thẻ thuộc dự án): đúng loại thẻ của vai, cùng công ty deal, còn mở thì dùng
  v_the := nullif(current_setting('app.ps_the_chon', true), '')::uuid;
  if v_the is not null then
    select * into b from public.ban_ghi where id = p.ban_ghi_id;
    v_deal := public.the_deal_goc(b.id);
    v_ct := coalesce((select cong_ty_id from public.ban_ghi where id = v_deal), b.cong_ty_id);
    if v_the in (select public.ps_chuoi_du_an(coalesce(v_deal, b.id)))   -- 544: thẻ chọn phải thuộc dự án
       and exists (select 1 from public.ban_ghi x join public.module m on m.id = x.module_id where x.id = v_the and x.cong_ty_id = v_ct
               and m.ma = case p_vai when 'xuong' then 'san_xuat' when 'lich_lap' then 'ldvc' else 'crm' end)
       and public.ps_the_con_mo(v_the) then
      return v_the;
    end if;
    return null;
  end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id;
  select ma into v_ma from public.module where id = b.module_id;
  v_deal := public.the_deal_goc(b.id);
  v_ct := coalesce((select cong_ty_id from public.ban_ghi where id = v_deal), b.cong_ty_id);
  if p_vai in ('sale_y_khach', 'ke_toan', 'sale_gia_han', 'sale_bao_khach') then
    v_the := coalesce(v_deal, case when v_ma = 'crm' then b.id end);
  elsif p_vai = 'xuong' then
    v_the := case when v_ma = 'san_xuat' then b.id
                  when v_ma = 'ldvc' then (select lk.nguon_id from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id
                                           join public.module m on m.id = x.module_id where lk.dich_id = b.id and m.ma = 'san_xuat' limit 1)
                  else public.the_sx_cua_deal(v_deal) end;
  elsif p_vai = 'lich_lap' then
    v_the := case when v_ma = 'ldvc' then b.id
                  when v_ma = 'san_xuat' then coalesce(public.the_ldvc_cua(b.id), (select x from public.ld_cua_deal(v_deal) x limit 1))
                  else (select x from public.ld_cua_deal(v_deal) x limit 1) end;
  end if;
  if v_the is null or not exists (select 1 from public.ban_ghi where id = v_the and cong_ty_id = v_ct) or not public.ps_the_con_mo(v_the) then
    return null;
  end if;
  return v_the;
end $$;

create or replace function public.tao_don_lam_lai(p_su_co uuid, p_tieu_de text default null, p_ngay_lap date default null, p_hang_muc jsonb default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; l public.ban_ghi; v_sx uuid; v_id uuid; v_noi text; v_tin text; r record;
begin
  -- 544: hạng mục làm lại: mảng, tối đa 50 dòng (route đã giới hạn; chặn cả khi gọi thẳng)
  if p_hang_muc is not null and (jsonb_typeof(p_hang_muc) <> 'array' or jsonb_array_length(p_hang_muc) > 50) then
    raise exception 'Hạng mục làm lại phải là danh sách, tối đa 50 dòng';
  end if;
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
    'ngay_lap', p_ngay_lap,
    'dong', case when jsonb_typeof(p_hang_muc) = 'array' and jsonb_array_length(p_hang_muc) > 0 then p_hang_muc end)));   -- 535; 543: hạng mục làm lại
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

insert into public.schema_migrations (ten) values ('544_sua_soat_540_543');
commit;
