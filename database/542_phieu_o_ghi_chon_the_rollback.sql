-- Hoàn tác 542: them_o_phat_sinh về 2 tham số (538), ps_the_dich về 541, tao_o_phat_sinh / ps_the_doi về 538, bỏ the_trong_du_an,
--   ps_chuoi_du_an. Ô đã tạo giữ nguyên (cả mô tả và thẻ đã chọn).
begin;
drop function public.them_o_phat_sinh(uuid, text, uuid, text);
create function public.them_o_phat_sinh(p_ps uuid, p_vai text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; v uuid;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_ps;
  if not found or not public.co_quyen_ban_ghi(p.ban_ghi_id, 'sua') then raise exception 'Cần quyền sửa thẻ của phát sinh' using errcode = '42501'; end if;
  if p_vai is null or p_vai not in ('sale_y_khach', 'ke_toan', 'xuong', 'lich_lap', 'sale_gia_han', 'sale_bao_khach') then raise exception 'Vai không hợp lệ'; end if;
  v := public.tao_o_phat_sinh(p_ps, p_vai);
  if v is null then raise exception 'Không có thẻ của phần này trong cùng công ty với deal — báo trực tiếp bên đó'; end if;
  return v;
end $$;
revoke execute on function public.them_o_phat_sinh(uuid, text) from public, anon;
grant execute on function public.them_o_phat_sinh(uuid, text) to authenticated;

create or replace function public.ps_the_dich(p public.ban_ghi_phat_sinh, p_vai text) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_ct uuid; v_the uuid;
begin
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

create or replace function public.tao_o_phat_sinh(p_ps uuid, p_vai text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; t public.ban_ghi; v_ma text; v_the uuid; v_id uuid; v_nguoi uuid; v_han date; c public.phat_sinh_cau_hinh;
        l public.module_phat_sinh_loai; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_ten text; v_n int;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_ps;
  if not found then return null; end if;
  select id into v_id from public.ban_ghi_viec where phat_sinh_id = p_ps and ps_vai = p_vai and xong_luc is null limit 1;
  if v_id is not null then return v_id; end if;
  v_the := public.ps_the_dich(p, p_vai);
  if v_the is null then return null; end if;
  select * into t from public.ban_ghi where id = v_the;
  select ma into v_ma from public.module where id = t.module_id;
  c := public.ps_cau_hinh(t.cong_ty_id);
  -- nhiều người chốt tiền / quản lý: ưu tiên người khác người đang ghi (một người giữ ô, cố định theo id)
  v_nguoi := coalesce(case when p_vai = 'ke_toan' then (select x from public.nguoi_quan_ly_module(t.cong_ty_id, 'crm') x
                                                         order by x is not distinct from public.toi(), x limit 1) else t.phu_trach_id end,
                      (select x from public.nguoi_quan_ly_module(t.cong_ty_id, v_ma) x order by x is not distinct from public.toi(), x limit 1));
  select * into l from public.module_phat_sinh_loai where id = p.loai_id;
  -- PS12 kiểu hạn theo loại; không có thì số ngày của loại (245); không có nữa thì số của vai (PS9). Kế toán theo hạn hoá đơn nếu có.
  v_n := case p_vai when 'ke_toan' then c.han_ke_toan when 'xuong' then c.han_xuong when 'lich_lap' then c.han_lich_lap else c.han_sale end;
  v_han := case when p_vai = 'ke_toan' and (select han from public.chung_tu where id = p.hoa_don_id) is not null
                  then (select han from public.chung_tu where id = p.hoa_don_id)
                when l.kieu_han = 'trong_ngay' then v_nay
                when l.kieu_han = 'chot_gio' then case when (now() at time zone 'Asia/Ho_Chi_Minh')::time < l.gio_chot then v_nay
                                                       else public.cong_ngay_lam(t.cong_ty_id, v_nay, 1) end
                when l.kieu_han = 'ngay_lam_viec' or l.han_ngay is not null then public.cong_ngay_lam(t.cong_ty_id, v_nay, coalesce(l.han_ngay, v_n))
                else public.cong_ngay_lam(t.cong_ty_id, v_nay, v_n) end;
  -- tiêu đề không có số tiền; ô ngoài deal không chép ghi chú (có thể chứa tiền / tên khách)
  v_ten := case p_vai
    when 'sale_y_khach' then 'Lấy ý khách: '
    when 'ke_toan' then 'Thu tiền phát sinh: '
    when 'xuong' then case when p.dao_id is not null then 'Bỏ phần đã bớt: ' when p.su_co is not null then 'Xử lý sự cố: ' else 'Làm phần phát sinh: ' end
    when 'lich_lap' then 'Xếp lịch lắp cho phát sinh: '
    when 'sale_gia_han' then 'Gia hạn theo phát sinh (+' || p.so_ngay_han || ' ngày): '
    else 'Báo khách sự cố: ' end
    || p.loai_ten || case when v_ma = 'crm' and p.ghi_chu is not null then ' — ' || left(p.ghi_chu, 120) else '' end;
  insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, tao_boi, ps_nguon, ps_khoi, ps_khoi_loi, ps_loai_id, phat_sinh_id, ps_vai)
  values (v_the, left(v_ten, 300), v_nguoi, v_han, coalesce(public.toi(), p.nguoi_tao), coalesce(p.ps_nguon, 'khach'),
          case v_ma when 'crm' then 'crm' when 'san_xuat' then 'san_xuat' else 'lap_dat' end,
          case when p.ps_nguon = 'loi_nv' then p.ps_khoi_loi end,
          case when l.module_id = t.module_id then l.id end, p_ps, p_vai)
  returning id into v_id;
  if v_nguoi is not null and v_nguoi is distinct from public.toi() then
    perform public.gui_thong_bao(t.he_sinh_thai_id, v_nguoi, left('Phát sinh cần bạn xử lý — ' || v_ten || ' · ' || public.nhan_ban_ghi(t)
      || ' · hạn ' || to_char(v_han, 'DD/MM/YYYY'), 500), t.id);
  end if;
  return v_id;
end $$;

create or replace function public.ps_the_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v uuid;
begin
  if new.phat_sinh_id is not null and (tg_op = 'INSERT' or old.phat_sinh_id is distinct from new.phat_sinh_id) then
    perform public.dong_o_phieu(new.phat_sinh_id, 'xuong', 'Đã có đơn phát sinh ' || public.nhan_ban_ghi(new), false);
  end if;
  if tg_op = 'UPDATE' and new.phat_sinh_id is not null
     and ((old.ket_thuc_luc is null and new.ket_thuc_luc is not null) or (old.da_xoa_luc is null and new.da_xoa_luc is not null)) then
    for v in select id from public.ban_ghi_phat_sinh where dao_id = new.phat_sinh_id loop
      perform public.dong_o_phieu(v, 'xuong', 'Đơn SX của phần đã bớt đã dừng', false);
    end loop;
  end if;
  if tg_op = 'UPDATE' and ((old.ngay_giao is distinct from new.ngay_giao and new.ngay_giao is not null) or (old.ket_thuc_luc is null and new.ket_thuc_luc is not null)) then
    update public.ban_ghi_viec set xong_luc = now(),
      dong_ly_do = case when new.ket_thuc_luc is not null then 'Thẻ Lắp đặt đã kết thúc' else 'Đã xếp ngày lấy hàng ' || to_char(new.ngay_giao, 'DD/MM/YYYY') end
    where ban_ghi_id = new.id and ps_vai = 'lich_lap' and xong_luc is null;
  end if;
  return null;
end $$;

drop function public.xem_o_phat_sinh_the(uuid);
drop function public.the_trong_du_an(uuid);
drop function public.ps_chuoi_du_an(uuid);
delete from public.schema_migrations where ten = '542_phieu_o_ghi_chon_the';
commit;
