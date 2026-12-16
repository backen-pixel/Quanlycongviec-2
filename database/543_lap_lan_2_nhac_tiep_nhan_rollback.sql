-- Hoàn tác 543: viec_mo_lap về 495, dat_ngay_lap_rieng về 531, tao_don_lam_lai về 535 (3 tham số), bỏ trigger báo lần lắp 2 và
--   nhac_tiep_nhan_quan_ly. Tin đã gửi, đơn đã tạo giữ nguyên.
begin;
drop trigger bao_lap_lan_2 on public.ban_ghi;
drop function public.bao_lap_lan_2();
drop function public.nhac_tiep_nhan_quan_ly();
drop function public.tao_don_lam_lai(uuid, text, date, jsonb);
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

create or replace function public.viec_mo_lap(p_ld uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'don_cho', coalesce((select jsonb_agg(public.tom_tat_the(c.id) || jsonb_build_object('kieu', split_part(lk.canh_id, ':', 2), 'ngay_xong_kh', c.ngay_xong_kh)
                                          order by lk.tao_luc)
      from public.ban_ghi_lien_ket lk join public.ban_ghi c on c.id = lk.dich_id
      where lk.nguon_id = public.the_sx_cua_ld(p_ld) and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%')
        and c.ket_thuc_luc is null and c.da_xoa_luc is null and public.the_ldvc_cua(c.id) is null), '[]'),
    'su_co_mo', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'muc', p.su_co, 'ghi_chu', coalesce(p.ghi_chu, p.loai_ten),
                                            'sau_han_nhan', p.sau_han_nhan, 'don_lam_lai', (select so from public.ban_ghi where id = p.don_lam_lai_id))
                                          order by p.tao_luc)
      from public.ban_ghi_phat_sinh p where p.ban_ghi_id = p_ld and p.su_co is not null and p.dong_luc is null), '[]'))
$$;

create or replace function public.dat_ngay_lap_rieng(p_id uuid, p_ngay date, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.ban_ghi; dl uuid; v_giao date; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_nhan text; v_ly_cu text; n uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  dl := public.the_deal_goc(p_id);
  if b.id is null or not (public.co_quyen_ban_ghi(p_id, 'dat_xuong') or (dl is not null and public.co_quyen_ban_ghi(dl, 'ban_giao'))) then
    raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ hoặc quyền "Bàn giao" của deal để đổi ngày lắp riêng' using errcode = '42501';
  end if;
  if not coalesce(b.lap_rieng, false) or (select ma from public.module where id = b.module_id) <> 'san_xuat' then
    raise exception 'Thẻ này theo ngày lắp của deal — đổi ngày lắp ở deal';
  end if;
  if b.ket_thuc_luc is not null or b.da_xoa_luc is not null then raise exception 'Thẻ đã đóng'; end if;
  if p_ngay is null then raise exception 'Chọn ngày lắp'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  if p_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY'); end if;
  if length(coalesce(v_ly, '')) < 3 then raise exception 'Đổi ngày lắp cần ghi lý do (từ 3 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null
    and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id);
  if p_ngay < v_giao then
    raise exception 'Ngày lắp % trước ngày lấy hàng % của thẻ Lắp đặt — đổi ngày lấy hàng trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(v_giao, 'DD/MM/YYYY');
  end if;
  v_nhan := case when p_ngay < b.ngay_lap then 'Lắp lần 2 sớm hơn' else 'Dời ngày lắp lần 2' end || ': ' || v_ly;
  v_ly_cu := current_setting('app.ly_do', true);
  perform set_config('app.ly_do', left(v_nhan, 500), true);
  -- chính thẻ + thẻ Lắp đặt con trực tiếp đang mở (the_lap_rieng 520); đơn con Sản xuất của nó giữ ngày, sửa riêng từng thẻ
  for d in select x.* from public.ban_ghi x join public.module m on m.id = x.module_id
           where x.id = p_id or (m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null
                                 and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id)) loop
    update public.ban_ghi x set ngay_lap = p_ngay, cap_nhat_luc = now(), ngay_xong_kh = mm.ngay_xong, han_chot = mm.han
    from public.moc_the_theo_lap(d, b.ngay_lap, p_ngay) mm
    where x.id = d.id;
    foreach n in array array(select distinct x from unnest(array[d.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = d.id)) x
                             where x is not null and x is distinct from public.toi()) loop
      perform public.gui_thong_bao(d.he_sinh_thai_id, n, left('Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
        || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY') || ' — ' || v_nhan, 500), d.id);
    end loop;
  end loop;
  -- Sale của deal gốc biết lần lắp 2 đổi (tin gắn deal, Sale mở được)
  select phu_trach_id into n from public.ban_ghi where id = dl;
  if n is not null and n is distinct from public.toi() then
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Ngày lắp lần 2 của đơn làm lại "' || b.tieu_de || '" đổi: '
      || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY') || ' — ' || v_ly, 500), dl);
  end if;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
end $$;

delete from public.schema_migrations where ten = '543_lap_lan_2_nhac_tiep_nhan';
commit;
