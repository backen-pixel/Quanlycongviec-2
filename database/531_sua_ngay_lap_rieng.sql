-- 531: SỬA "NGÀY LẮP RIÊNG" CỦA ĐƠN LÀM LẠI SAU KHI TẠO (thử vai vòng 6, chỗ chặn #3; 520 ghi "chưa có đường").
--   Trước: ngày lắp lần 2 chỉ nhập được lúc tạo đơn (491); khách hẹn lại lần 2 thì không sửa được, dat_ngay_lap (520) cũng bỏ qua thẻ này.
--   Nay: dat_ngay_lap_rieng(thẻ Sản xuất có ngày riêng, ngày mới, lý do) đổi ngày của chính thẻ đó + thẻ Lắp đặt con trực tiếp đang mở,
--   tính lại ngày hoàn thiện / hạn bằng moc_the_theo_lap (466) như dat_ngay_lap, báo phụ trách + người tham gia các thẻ đó và Sale của deal gốc.
--   Quyền: KHÔNG thêm quyền mới — đúng những người tạo được đơn đó với ngày đó (491): quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ,
--   hoặc quyền "Bàn giao" của deal gốc. Luôn bắt lý do (≥ 3 ký tự, như 416). Không đổi mô hình nhiều lần lắp (vẫn TRÌNH anh Hùng).
--   Không sửa dat_ngay_lap, tao_sx_con, 5 hàm chung. Hoàn tác: 531_sua_ngay_lap_rieng_rollback.sql.
begin;

create function public.dat_ngay_lap_rieng(p_id uuid, p_ngay date, p_ly_do text) returns void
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
revoke execute on function public.dat_ngay_lap_rieng(uuid, date, text) from public, anon;
grant execute on function public.dat_ngay_lap_rieng(uuid, date, text) to authenticated;

insert into public.schema_migrations (ten) values ('531_sua_ngay_lap_rieng');
commit;
