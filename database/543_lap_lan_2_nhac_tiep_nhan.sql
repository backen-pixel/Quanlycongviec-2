-- 543: LẦN LẮP 2 KHÔNG BỊ QUÊN + NHẮC TIẾP NHẬN CHO QUẢN LÝ ([pkmax-bit 07/12], thử vai vòng 7 —
--   docs/nghien-cuu/thu-vai/vong-7/bao-cao-tong-hop.md mục 3 và 6.1 việc 4, 6, 7, 11, 12).
--   · viec_mo_lap: đơn làm lại có ngày lắp riêng (lần 2) đã xong ở xưởng vẫn nằm ở "Đơn làm lại đang chờ" của thẻ Lắp đặt tới khi nghiệm thu
--     (vòng 7: #27 xong là rơi khỏi danh sách, không ai nhắc lắp lần 2); trả thêm da_xong, ngay_lap_2. Thân chép từ 495.
--   · bao_lap_lan_2 (trigger hoãn tới cuối giao dịch): thẻ Sản xuất mới có ngày lắp riêng mà không tạo từ sự cố (đường "Đơn phát sinh") → báo Sale
--     của deal và đội / điều phối của thẻ Lắp đặt đang lắp hàng gốc. Đường sự cố (tao_don_lam_lai) đã tự báo nên bỏ qua.
--   · tao_don_lam_lai(sự cố, tên, ngày lắp 2, hạng mục): thêm danh sách hạng mục làm lại (tên, số lượng…) chuyển cho tao_sx_con (491) — vòng 7
--     #28 tạo từ sự cố không có hạng mục. Đổi chữ ký nên drop + create. Thân chép từ 535.
--   · dat_ngay_lap_rieng: tin đổi ngày lắp đưa ngày mới + lý do lên đầu (tin dài bị cắt khi hiển thị). Thân chép từ 531.
--   · nhac_tiep_nhan_quan_ly(): thẻ Sản xuất / Lắp đặt chờ tiếp nhận quá tiep_nhan_gio mà người phụ trách không phải người quản lý module
--     (vd Sale đang giữ) → báo người quản lý module của công ty thẻ (quản đốc / điều phối), mỗi thẻ một lần. Thợ chạy nền gọi (service_role).
--   Không mở thêm quyền xem: tin chỉ có tên thẻ / ngày, gửi người cùng công ty với thẻ hoặc Sale của deal (như 535, 531).
--   Không sửa 5 hàm chung, gop_doi_tac, tao_sx_con. Hoàn tác: 543_lap_lan_2_nhac_tiep_nhan_rollback.sql.
begin;

create or replace function public.viec_mo_lap(p_ld uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'don_cho', coalesce((select jsonb_agg(public.tom_tat_the(c.id) || jsonb_build_object('kieu', split_part(lk.canh_id, ':', 2), 'ngay_xong_kh', c.ngay_xong_kh,
                                            'da_xong', c.ket_thuc_luc is not null, 'ngay_lap_2', case when c.lap_rieng then c.ngay_lap end)
                                          order by lk.tao_luc)
      from public.ban_ghi_lien_ket lk join public.ban_ghi c on c.id = lk.dich_id
      where lk.nguon_id = public.the_sx_cua_ld(p_ld) and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%')
        and c.da_xoa_luc is null and public.the_ldvc_cua(c.id) is null
        -- 543: đơn làm lại có ngày lắp riêng (lần 2) xong ở xưởng vẫn "đang chờ" cho tới khi thẻ Lắp đặt nghiệm thu (đó là hàng chờ lắp lần 2);
        --      đơn khác như cũ: chỉ đơn chưa xong
        and (c.ket_thuc_luc is null
             or (c.lap_rieng and lk.canh_id like 'tay:phat_sinh:%'
                 and exists (select 1 from public.module_buoc mb where mb.id = c.buoc_id and mb.loai = 'thang')))), '[]'),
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
      perform public.gui_thong_bao(d.he_sinh_thai_id, n, left('Ngày lắp đổi ' || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY')
        || ' — ' || v_nhan || ' — ' || public.nhan_ban_ghi(d), 500), d.id);
    end loop;
  end loop;
  -- Sale của deal gốc biết lần lắp 2 đổi (tin gắn deal, Sale mở được)
  select phu_trach_id into n from public.ban_ghi where id = dl;
  if n is not null and n is distinct from public.toi() then
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Ngày lắp lần 2 đổi ' || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY')
      || ' — ' || v_ly || ' — đơn làm lại "' || b.tieu_de || '"', 500), dl);
  end if;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
end $$;

drop function public.tao_don_lam_lai(uuid, text, date);
create function public.tao_don_lam_lai(p_su_co uuid, p_tieu_de text default null, p_ngay_lap date default null, p_hang_muc jsonb default null) returns uuid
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
revoke execute on function public.tao_don_lam_lai(uuid, text, date, jsonb) from public, anon;
grant execute on function public.tao_don_lam_lai(uuid, text, date, jsonb) to authenticated;

create function public.bao_lap_lan_2() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_deal uuid; v_goc uuid; v_ld uuid; v_tin text; n uuid;
begin
  select * into b from public.ban_ghi where id = new.id;
  if b.id is null or not coalesce(b.lap_rieng, false) or b.ngay_lap is null or b.da_xoa_luc is not null then return null; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then return null; end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where don_lam_lai_id = b.id) then return null; end if;   -- đường sự cố đã báo (535)
  v_deal := public.the_deal_goc(b.id);
  select lk.nguon_id into v_goc from public.ban_ghi_lien_ket lk where lk.dich_id = b.id limit 1;
  v_ld := public.the_ldvc_cua(v_goc);
  v_tin := left('Ngày lắp lần 2: ' || to_char(b.ngay_lap, 'DD/MM/YYYY') || ' (không theo ngày lắp deal) — đơn ' || public.nhan_ban_ghi(b)
    || coalesce(' · lắp cùng ' || (select public.nhan_ban_ghi(l) from public.ban_ghi l where l.id = v_ld), ''), 500);
  for n in select distinct x from (
      select phu_trach_id x from public.ban_ghi where id = v_deal
      union all select phu_trach_id from public.ban_ghi where id = v_ld
      union all select y from public.nguoi_theo_vai((select cong_ty_id from public.ban_ghi where id = v_ld), 'dieu_phoi_vc') y where v_ld is not null) z
    where x is not null and x is distinct from public.toi()
  loop
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_tin, coalesce(case when n = (select phu_trach_id from public.ban_ghi where id = v_deal) then v_deal end, v_ld, b.id));
  end loop;
  return null;
end $$;
revoke execute on function public.bao_lap_lan_2() from public, anon, authenticated;
create constraint trigger bao_lap_lan_2 after insert on public.ban_ghi deferrable initially deferred
  for each row when (new.lap_rieng) execute function public.bao_lap_lan_2();

create function public.nhac_tiep_nhan_quan_ly() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0;
begin
  for r in
    select b.id, b.he_sinh_thai_id hst, q.x ql, m.ten mten, m.tiep_nhan_gio gio, b.tao_luc
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
    cross join lateral public.nguoi_quan_ly_module(b.cong_ty_id, m.ma) q(x)
    where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.tiep_nhan_luc is null
      and b.tao_luc <= now() - make_interval(hours => m.tiep_nhan_gio) and b.tao_luc >= now() - interval '14 days'
      and (b.phu_trach_id is null or b.phu_trach_id not in (select y from public.nguoi_quan_ly_module(b.cong_ty_id, m.ma) y))
      and q.x is not null
      and not exists (select 1 from public.thong_bao t where t.ban_ghi_id = b.id and t.nhan_vien_id = q.x and t.noi_dung like 'Chưa ai tiếp nhận%')
  loop
    perform public.gui_thong_bao(r.hst, r.ql, left('Chưa ai tiếp nhận thẻ ' || r.mten || ' sau ' || r.gio || ' giờ (bàn giao '
      || to_char(r.tao_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM') || ') — ' || (select public.nhan_ban_ghi(b) from public.ban_ghi b where b.id = r.id), 500), r.id);
    n := n + 1;
  end loop;
  return n;
end $$;
revoke execute on function public.nhac_tiep_nhan_quan_ly() from public, anon, authenticated;
grant execute on function public.nhac_tiep_nhan_quan_ly() to service_role;


insert into public.schema_migrations (ten) values ('543_lap_lan_2_nhac_tiep_nhan');
commit;
