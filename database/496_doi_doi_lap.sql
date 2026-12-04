-- 496: ĐỔI ĐỘI LẮP SẠCH + LỊCH ĐỘI KHI HẸN NGÀY LẮP + ĐIỀU PHỐI ĐẶT GIỜ LẮP (bai-hoc.md mục 5.1 #7, #8; ca 8).
--   #7 Trigger doi_doi_lap (after update of phu_trach_id, mọi đường: bảng điều phối, chi tiết thẻ, hàng loạt — KHÔNG sửa sua_ban_ghi):
--      thẻ Lắp đặt đang mở, đã có đội, đổi người phụ trách (= đội) trong cùng công ty → gỡ người phụ trách cũ và mọi người "tham gia" của thẻ (đội cũ; vai theo dõi giữ nguyên),
--      báo từng người bị gỡ "không còn đi", báo người mới kèm ngày lấy hàng / ngày lắp (tin này thay tin chung "Bạn được giao…" của 187).
--      Người đi cùng đội mới: thêm ở khối Thành viên của thẻ như cũ. Đổi sang người công ty khác: sua_ban_ghi vẫn chặn như cũ.
--   #8 doi_lap_ngay(deal, ngày): với từng thẻ Lắp đặt đang mở của deal (cách 2–3 bước, như 475) đã có đội → số đơn KHÁC của đội đó trùng
--      ngày lắp (lắp nhiều ngày tính cả khoảng), chia sáng (< 12:00) / chiều / chưa giờ. Chỉ số đơn + tên đội (đã thấy ở xem trước 416),
--      không tên khách, không số thẻ của chuỗi khác. Cùng quyền với xem_truoc_ngay_lap ("Bàn giao" của deal). Không sửa xem_truoc_ngay_lap.
--      dat_gio_lap_the(thẻ Lắp đặt, giờ): điều phối (quyền sửa thẻ) đặt giờ lắp của thẻ để chia sáng / chiều; báo Sale deal gốc + đội.
--      Sale đổi giờ ở deal (dat_lich_lap 279) thì thẻ nhận theo giờ của deal như cũ.
--   Trùng lịch xét buổi: ở giao diện (frontend/src/lib/dieuPhoiLap.js).
--   Ít quyền hơn (gỡ đội cũ). Không sửa 5 hàm chung, sua_ban_ghi, chuyen_buoc, xem_truoc_ngay_lap, dat_ngay_lap.
--   Hoàn tác: 496_doi_doi_lap_rollback.sql.
begin;

-- Thẻ Lắp đặt đang mở của deal: cách 2 hoặc 3 bước liên kết (deal → SX → LĐ; deal → SX → đơn con → LĐ) — cùng tập với 475
create function public.ld_cua_deal(p_deal uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select x.id from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null
    and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_deal
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_deal)
$$;

-- Một dòng lịch của thẻ Lắp đặt cho tin: "lấy hàng 18/12 08:00, lắp 23/12 14:00"
create function public.lich_the_lap(b public.ban_ghi) returns text
language sql stable set search_path = '' as $$
  select nullif(concat_ws(', ', 'lấy hàng ' || to_char(b.ngay_giao, 'DD/MM/YYYY') || coalesce(' ' || to_char(b.gio_giao, 'HH24:MI'), ''),
                                'lắp ' || to_char(b.ngay_lap, 'DD/MM/YYYY') || coalesce(' ' || to_char(b.gio_lap, 'HH24:MI'), '')), '')
$$;

create function public.doi_doi_lap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_go uuid[]; n uuid; v_moi text; v_lich text;
begin
  -- chỉ đổi đội thật: đã có đội cũ, cùng công ty (đổi đơn vị lắp 402 / chuyển công ty 244 tự gỡ người và tự báo)
  if old.phu_trach_id is null or new.cong_ty_id is distinct from old.cong_ty_id or new.ket_thuc_luc is not null or new.da_xoa_luc is not null
     or (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then
    return null;
  end if;
  with xoa as (delete from public.ban_ghi_nguoi where ban_ghi_id = new.id and vai = 'tham_gia' and nhan_vien_id is distinct from new.phu_trach_id
               returning nhan_vien_id)
  select array_agg(nhan_vien_id) into v_go from xoa;
  v_go := array(select distinct x from unnest(coalesce(v_go, '{}') || old.phu_trach_id) x where x is not null and x is distinct from new.phu_trach_id);
  v_moi := coalesce((select ho_ten from public.nhan_vien where id = new.phu_trach_id), 'chưa giao đội');
  v_lich := public.lich_the_lap(new);
  foreach n in array v_go loop
    continue when n = public.toi();
    perform public.gui_thong_bao(new.he_sinh_thai_id, n, left('Bạn không còn đi ' || public.nhan_ban_ghi(new) || ' — đã chuyển cho ' || v_moi
      || coalesce(' (' || v_lich || ')', ''), 500), new.id);
  end loop;
  if new.phu_trach_id is not null and new.phu_trach_id is distinct from public.toi() then
    perform public.gui_thong_bao(new.he_sinh_thai_id, new.phu_trach_id, left('Bạn được giao đội lắp ' || public.nhan_ban_ghi(new)
      || coalesce(' — ' || v_lich, '') || coalesce(' (thay ' || (select ho_ten from public.nhan_vien where id = old.phu_trach_id) || ')', ''), 500), new.id);
  end if;
  return null;
end $$;
create trigger doi_doi_lap after update of phu_trach_id on public.ban_ghi
  for each row when (old.phu_trach_id is distinct from new.phu_trach_id) execute function public.doi_doi_lap();

-- #8: đội của các thẻ Lắp đặt của deal đã có bao nhiêu đơn khác vào ngày (khoảng) lắp p_ngay
create function public.doi_lap_ngay(p_deal uuid, p_ngay date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_den date;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if p_ngay is null then return '[]'; end if;
  v_den := p_ngay + coalesce(b.so_ngay_lap, 1) - 1;
  return coalesce((
    select jsonb_agg(jsonb_build_object('so', l.so, 'doi', nv.ho_ten, 'cong_ty', c.ten,
             'so_don', k.n, 'sang', k.sang, 'chieu', k.chieu, 'chua_gio', k.n - k.sang - k.chieu) order by l.so)
    from public.ban_ghi l join public.nhan_vien nv on nv.id = l.phu_trach_id join public.cong_ty c on c.id = l.cong_ty_id
    cross join lateral (
      select count(*)::int n, count(*) filter (where x.gio_lap < time '12:00')::int sang, count(*) filter (where x.gio_lap >= time '12:00')::int chieu
      from public.ban_ghi x join public.module m on m.id = x.module_id and m.ma = 'ldvc'
      where x.phu_trach_id = l.phu_trach_id and x.ket_thuc_luc is null and x.da_xoa_luc is null
        and x.id not in (select public.ld_cua_deal(p_deal))
        and x.ngay_lap <= v_den and x.ngay_lap + coalesce(x.so_ngay_lap, 1) - 1 >= p_ngay) k
    where l.id in (select public.ld_cua_deal(p_deal))), '[]');
end $$;

-- #8: điều phối đặt giờ lắp của thẻ Lắp đặt (chia sáng / chiều)
create function public.dat_gio_lap_the(p_the uuid, p_gio time) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; r record; v_tin text;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  if not found or not public.co_quyen_ban_ghi(p_the, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt để đặt giờ lắp' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Giờ lắp của đội đặt ở thẻ Lắp đặt (giờ hẹn khách đặt ở deal)'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if b.gio_lap is not distinct from p_gio then return; end if;
  update public.ban_ghi set gio_lap = p_gio, cap_nhat_luc = now() where id = p_the;
  v_tin := left('Giờ lắp của ' || public.nhan_ban_ghi(b) || coalesce(' ngày ' || to_char(b.ngay_lap, 'DD/MM/YYYY'), '') || ': '
    || coalesce(to_char(b.gio_lap, 'HH24:MI'), 'chưa có') || ' → ' || coalesce(to_char(p_gio, 'HH24:MI'), 'bỏ giờ') || ' (điều phối đặt)', 500);
  for r in
    select distinct on (x.nv) x.nv, x.the, x.hst from (
      select b.phu_trach_id nv, b.id the, b.he_sinh_thai_id hst, 1 uu
      union all select n.nhan_vien_id, b.id, b.he_sinh_thai_id, 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = b.id
      union all select d.phu_trach_id, d.id, d.he_sinh_thai_id, 2 from public.ban_ghi d where d.id = public.the_deal_goc(p_the)
    ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
  loop
    perform public.gui_thong_bao(r.hst, r.nv, v_tin, r.the);
  end loop;
end $$;

revoke execute on function public.ld_cua_deal(uuid), public.lich_the_lap(public.ban_ghi), public.doi_doi_lap() from public, anon, authenticated;
revoke execute on function public.doi_lap_ngay(uuid, date), public.dat_gio_lap_the(uuid, time) from public, anon;
grant execute on function public.doi_lap_ngay(uuid, date), public.dat_gio_lap_the(uuid, time) to authenticated;

insert into public.schema_migrations (ten) values ('496_doi_doi_lap');

commit;
