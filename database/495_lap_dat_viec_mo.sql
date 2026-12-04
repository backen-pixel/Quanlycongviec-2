-- 495: LẮP ĐẶT — VIỆC CÒN MỞ TRƯỚC NGHIỆM THU, SỰ CỐ → ĐƠN LÀM LẠI, GIAO KHÔNG THÀNH (bai-hoc.md mục 5.1 #5, #11, #12; ca 5, 6, 7).
--   #5  Nghiệm thu (kéo thẻ Lắp đặt vào cột "thắng") khi còn đơn làm lại / đặt xưởng khác chưa xong (đơn con của thẻ Sản xuất nguồn,
--       chưa có thẻ Lắp đặt riêng) hoặc sự cố chưa đóng → CHẶN MỀM: trigger chan_nghiem_thu_mo (before update of buoc_id — mọi đường đổi cột,
--       KHÔNG sửa chuyen_buoc). Vẫn nghiệm thu được qua nghiem_thu_co_ly_do(thẻ, cột, lý do ≥ 10 ký tự): lý do vào nhật ký thẻ, báo Sale deal gốc,
--       phụ trách các đơn đang chờ, điều phối. Câu lỗi bắt đầu "Còn việc chưa xong trước nghiệm thu" → giao diện mở hộp lý do.
--       tinh_hinh_lap(thẻ Lắp đặt): đơn làm lại đang chờ (tom_tat_the — cùng loại dữ liệu thong_tin_lenh đã trả), sự cố mở, các lần giao không thành.
--   #11 Sự cố → đơn làm lại: cột ban_ghi_phat_sinh.don_lam_lai_id. su_co_cho_xuong(thẻ SX): sự cố "thiếu / sai hàng" chưa đóng, chưa có đơn,
--       trên thẻ Lắp đặt của thẻ SX đó (xưởng đã nhận tin 471 với cùng nội dung). tao_don_lam_lai(sự cố, tên): người có quyền
--       "Đơn phát sinh / Đặt xưởng khác" của thẻ SX bấm xác nhận → gọi tao_sx_con (KHÔNG sửa hàm đó) kiểu phat_sinh, nối sự cố → đơn,
--       báo điều phối + đội + Sale. Tạo sẵn = điền sẵn tên + ghi chú từ sự cố; không tự tạo khi chưa ai bấm.
--   #12 Giao không thành: giao_khong_thanh(thẻ, hàng về xưởng | kho đội, lý do, ngày lấy mới?) — bảng giao_khong_thanh (đếm lần giao),
--       xoá ngày + giờ lấy cũ (đặt ngày mới nếu có, không quá khứ, không sau ngày lắp), lùi thẻ về cột ngay trước Cổng giao hàng (đi lại thì
--       cổng kiểm lại — như ca 6 điều phối kéo tay), báo Sale + điều phối + đội, thêm xưởng khi hàng về xưởng. Tin không số tiền.
--       Hạn ghi thiếu / trầy: cột ban_ghi_phat_sinh.sau_han_nhan — sự cố "thiếu / sai hàng" ghi sau 2 giờ kể từ giờ lấy hàng (chưa giờ: 17:00)
--       được đánh dấu để xưởng / điều phối thấy. CHỈ ĐÁNH DẤU: "quá hạn coi như đủ" (ai chịu) gắn với biên bản giao nhận → TRÌNH anh Hùng.
--       Số 2 giờ là [đề xuất] của vai xưởng + đội lắp (tranh-luan.md), chưa ai duyệt.
--   SIẾT (thêm chặn mềm, thêm tin). Không ai thấy thêm gì ngoài đơn con / sự cố của chính chuỗi thẻ mình đã thấy. Không sửa 5 hàm chung,
--   chuyen_buoc, tao_sx_con, ghi_phat_sinh, su_co_truoc_them, thong_tin_lenh.
--   Hoàn tác: 495_lap_dat_viec_mo_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh
  add column don_lam_lai_id uuid references public.ban_ghi(id) on delete set null,
  add column sau_han_nhan boolean;

create table public.giao_khong_thanh (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  ngay_giao_cu date,
  gio_giao_cu time,
  ngay_giao_moi date,
  hang_ve text not null check (hang_ve in ('xuong', 'kho_doi')),
  ly_do text not null check (length(ly_do) between 3 and 500),
  nguoi_id uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now()
);
create index giao_khong_thanh_the on public.giao_khong_thanh (ban_ghi_id);
alter table public.giao_khong_thanh enable row level security;
revoke all on public.giao_khong_thanh from public, anon, authenticated;   -- chỉ đọc / ghi qua hàm

-- Thẻ Sản xuất nguồn của thẻ Lắp đặt (như thong_tin_lenh)
create function public.the_sx_cua_ld(p_ld uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select lk.nguon_id from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id
  join public.module m on m.id = s.module_id and m.ma = 'san_xuat' where lk.dich_id = p_ld order by lk.tao_luc limit 1
$$;

-- Việc còn mở của thẻ Lắp đặt (nội bộ, không kiểm quyền): đơn con của thẻ SX nguồn chưa xong và chưa có thẻ Lắp đặt riêng; sự cố chưa đóng.
create function public.viec_mo_lap(p_ld uuid) returns jsonb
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

-- Một câu tóm tắt việc mở (null = không còn gì)
create function public.viec_mo_lap_chu(v jsonb) returns text
language sql immutable set search_path = '' as $$
  select nullif(concat_ws(', ',
    case when jsonb_array_length(v -> 'don_cho') > 0 then jsonb_array_length(v -> 'don_cho') || ' đơn làm lại / xưởng khác chưa xong ('
      || (select string_agg('#' || (e ->> 'so'), ' ') from jsonb_array_elements(v -> 'don_cho') e) || ')' end,
    case when jsonb_array_length(v -> 'su_co_mo') > 0 then jsonb_array_length(v -> 'su_co_mo') || ' sự cố chưa đóng' end), '')
$$;

-- #5: mọi đường đổi cột vào cột "thắng" của Lắp đặt (nghiệm thu) đều kiểm; nghiem_thu_co_ly_do bỏ qua đúng thẻ đó.
create function public.chan_nghiem_thu_mo() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_chu text;
begin
  if new.buoc_id is not distinct from old.buoc_id or coalesce(current_setting('app.nghiem_thu', true), '') = new.id::text then return new; end if;
  if not exists (select 1 from public.module_buoc g join public.module m on m.id = g.module_id
                 where g.id = new.buoc_id and g.loai = 'thang' and m.ma = 'ldvc') then return new; end if;
  v_chu := public.viec_mo_lap_chu(public.viec_mo_lap(new.id));
  if v_chu is not null then
    raise exception 'Còn việc chưa xong trước nghiệm thu: %. Ghi lý do (ít nhất 10 ký tự) để vẫn nghiệm thu', v_chu;
  end if;
  return new;
end $$;
create trigger chan_nghiem_thu_mo before update of buoc_id on public.ban_ghi for each row execute function public.chan_nghiem_thu_mo();

create function public.nghiem_thu_co_ly_do(p_id uuid, p_buoc uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; v_chu text; v_ly text := trim(coalesce(p_ly_do, '')); v_tin text; r record;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt' using errcode = '42501'; end if;
  if not exists (select 1 from public.module_buoc g join public.module m on m.id = g.module_id
                 where g.id = p_buoc and g.module_id = b.module_id and g.loai = 'thang' and m.ma = 'ldvc') then
    raise exception 'Chỉ dùng khi nghiệm thu thẻ Lắp đặt';
  end if;
  if length(v_ly) < 10 then raise exception 'Ghi lý do nghiệm thu khi còn việc mở (ít nhất 10 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  v := public.viec_mo_lap(p_id);
  v_chu := public.viec_mo_lap_chu(v);
  perform set_config('app.nghiem_thu', p_id::text, true);
  perform public.chuyen_buoc(p_id, p_buoc, left('Nghiệm thu khi còn việc mở' || coalesce(' (' || v_chu || ')', '') || ': ' || v_ly, 500));
  perform set_config('app.nghiem_thu', '', true);
  if v_chu is null then return; end if;
  v_tin := left('Nghiệm thu ' || public.nhan_ban_ghi(b) || ' khi còn ' || v_chu || '. Lý do: ' || v_ly, 500);
  for r in
    select distinct on (x.nv) x.nv, x.the, x.hst from (
      select d.phu_trach_id nv, d.id the, d.he_sinh_thai_id hst, 1 uu from public.ban_ghi d where d.id = public.the_deal_goc(p_id)
      union all select c.phu_trach_id, c.id, c.he_sinh_thai_id, 2 from jsonb_array_elements(v -> 'don_cho') e join public.ban_ghi c on c.id = (e ->> 'id')::uuid
      union all select y, b.id, b.he_sinh_thai_id, 3 from public.nguoi_theo_vai(b.cong_ty_id, 'dieu_phoi_vc') y
    ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
  loop
    perform public.gui_thong_bao(r.hst, r.nv, v_tin, r.the);
  end loop;
end $$;

-- Thẻ Lắp đặt: việc còn mở + các lần giao không thành. Cùng quyền xem thẻ.
create function public.tinh_hinh_lap(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_the) or not public.co_quyen_ban_ghi(p_the, 'xem') then
    raise exception 'Không có quyền xem thẻ này' using errcode = '42501';
  end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_the) <> 'ldvc' then
    raise exception 'Chỉ có ở thẻ Lắp đặt';
  end if;
  return public.viec_mo_lap(p_the) || jsonb_build_object('giao_khong_thanh', coalesce((
    select jsonb_agg(jsonb_build_object('lan', g.lan, 'ngay_giao_cu', g.ngay_giao_cu, 'hang_ve', g.hang_ve, 'ly_do', g.ly_do,
                                        'nguoi', nv.ho_ten, 'tao_luc', g.tao_luc) order by g.lan)
    from (select x.*, row_number() over (order by x.tao_luc) lan from public.giao_khong_thanh x where x.ban_ghi_id = p_the) g
    left join public.nhan_vien nv on nv.id = g.nguoi_id), '[]'));
end $$;

-- #11: sự cố thiếu / sai hàng chờ xưởng tạo đơn làm lại (cùng quyền xem thẻ SX)
create function public.su_co_cho_xuong(p_sx uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_sx) or not public.co_quyen_ban_ghi(p_sx, 'xem') then
    raise exception 'Không có quyền xem thẻ này' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'ghi_chu', coalesce(p.ghi_chu, p.loai_ten), 'tao_luc', p.tao_luc,
                                                       'the', public.nhan_ban_ghi(l), 'sau_han_nhan', p.sau_han_nhan,
                                                       'tao_duoc', public.co_quyen_ban_ghi(p_sx, 'dat_xuong')) order by p.tao_luc)
    from public.ban_ghi_lien_ket lk join public.ban_ghi l on l.id = lk.dich_id and l.da_xoa_luc is null
    join public.module m on m.id = l.module_id and m.ma = 'ldvc'
    join public.ban_ghi_phat_sinh p on p.ban_ghi_id = l.id
    where lk.nguon_id = p_sx and p.su_co = 'thieu_hang' and p.dong_luc is null and p.don_lam_lai_id is null), '[]');
end $$;

create function public.tao_don_lam_lai(p_su_co uuid, p_tieu_de text default null) returns uuid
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
  v_id := public.tao_sx_con(v_sx, 'phat_sinh', jsonb_build_object(
    'tieu_de', coalesce(nullif(trim(coalesce(p_tieu_de, '')), ''), left('Làm lại — ' || v_noi, 300)),
    'ghi_chu', 'Từ sự cố ở ' || public.nhan_ban_ghi(l) || ': ' || v_noi));
  update public.ban_ghi_phat_sinh set don_lam_lai_id = v_id where id = p_su_co;
  v_tin := left('Đã tạo đơn làm lại ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' cho sự cố ở '
    || public.nhan_ban_ghi(l) || ': ' || v_noi, 500);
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

-- #12: sự cố thiếu / sai hàng ghi sau hạn nhận hàng (2 giờ sau giờ lấy hàng) → đánh dấu. Chạy sau su_co_truoc_them (tên trigger xếp sau).
create function public.su_co_xet_han_nhan() returns trigger
language plpgsql set search_path = '' as $$
declare b public.ban_ghi;
begin
  if new.su_co is distinct from 'thieu_hang' then return new; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  if b.ngay_giao is not null then
    new.sau_han_nhan := now() > ((b.ngay_giao + coalesce(b.gio_giao, time '17:00')) at time zone 'Asia/Ho_Chi_Minh') + interval '2 hours';
  end if;
  return new;
end $$;
create trigger su_co_xet_han_nhan before insert on public.ban_ghi_phat_sinh for each row execute function public.su_co_xet_han_nhan();

create function public.giao_khong_thanh(p_the uuid, p_hang_ve text, p_ly_do text, p_ngay_moi date default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; dl public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); v_lap date; v_cong int; v_lui uuid; v_lan int;
        v_ly_cu text; v_tin text; v_sx uuid; r record;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  if not found or not public.co_quyen_ban_ghi(p_the, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Giao không thành ghi ở thẻ Lắp đặt'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if p_hang_ve is null or p_hang_ve not in ('xuong', 'kho_doi') then raise exception 'Chọn hàng về đâu (xưởng / kho đội)'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do giao không thành (ít nhất 3 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_the);
  v_lap := coalesce(dl.ngay_lap, b.ngay_lap);
  if p_ngay_moi < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(p_ngay_moi, 'DD/MM/YYYY'); end if;
  if p_ngay_moi > v_lap then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — xin Sale dời ngày lắp trước, hoặc để trống ngày lấy hàng', to_char(p_ngay_moi, 'DD/MM/YYYY'), to_char(v_lap, 'DD/MM/YYYY');
  end if;
  insert into public.giao_khong_thanh (ban_ghi_id, ngay_giao_cu, gio_giao_cu, ngay_giao_moi, hang_ve, ly_do, nguoi_id)
  values (p_the, b.ngay_giao, b.gio_giao, p_ngay_moi, p_hang_ve, v_ly, public.toi());
  select count(*) into v_lan from public.giao_khong_thanh where ban_ghi_id = p_the;
  v_tin := left('Giao không thành lần ' || v_lan || ' ở ' || public.nhan_ban_ghi(b) || ': ' || v_ly || '. Hàng về '
    || case p_hang_ve when 'xuong' then 'xưởng' else 'kho đội lắp' end || '. '
    || coalesce('Ngày lấy hàng mới ' || to_char(p_ngay_moi, 'DD/MM/YYYY') || '.', 'Chưa có ngày lấy hàng mới — điều phối đặt lại.'), 500);
  v_ly_cu := current_setting('app.ly_do', true);
  perform set_config('app.ly_do', v_tin, true);
  update public.ban_ghi set ngay_giao = p_ngay_moi, gio_giao = null, cap_nhat_luc = now() where id = p_the;
  -- thẻ đã ở / qua cột Cổng giao hàng → lùi về cột ngay trước cổng (đi lại thì cổng kiểm lại)
  select min(g.thu_tu) into v_cong from public.module_buoc g join public.module_buoc c on c.id = b.buoc_id and c.pipeline_id = g.pipeline_id
  where g.cong_giao_hang and g.dang_hoat_dong and g.thu_tu <= c.thu_tu;
  if v_cong is not null then
    select g.id into v_lui from public.module_buoc g join public.module_buoc c on c.id = b.buoc_id and c.pipeline_id = g.pipeline_id
    where g.dang_hoat_dong and g.loai <> 'huy' and g.thu_tu < v_cong order by g.thu_tu desc limit 1;
    if v_lui is not null then perform public.chuyen_buoc(p_the, v_lui, v_tin); end if;
  end if;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
  v_sx := public.the_sx_cua_ld(p_the);
  for r in
    select distinct on (x.nv) x.nv, x.the, x.hst from (
      select b.phu_trach_id nv, b.id the, b.he_sinh_thai_id hst, 1 uu
      union all select y, b.id, b.he_sinh_thai_id, 1 from public.nguoi_theo_vai(b.cong_ty_id, 'dieu_phoi_vc') y
      union all select n.nhan_vien_id, b.id, b.he_sinh_thai_id, 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = b.id
      union all select dl.phu_trach_id, dl.id, dl.he_sinh_thai_id, 2 where dl.id is not null
      union all select y.nv, s.id, s.he_sinh_thai_id, 3 from public.ban_ghi s
        cross join lateral (select s.phu_trach_id nv union select v from public.nguoi_theo_vai(s.cong_ty_id, 'quan_doc_xuong') v) y
        where p_hang_ve = 'xuong' and s.id = v_sx
    ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
  loop
    perform public.gui_thong_bao(r.hst, r.nv, v_tin, r.the);
  end loop;
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;
end $$;

revoke execute on function public.the_sx_cua_ld(uuid), public.viec_mo_lap(uuid), public.viec_mo_lap_chu(jsonb),
  public.chan_nghiem_thu_mo(), public.su_co_xet_han_nhan() from public, anon, authenticated;
revoke execute on function public.nghiem_thu_co_ly_do(uuid, uuid, text), public.tinh_hinh_lap(uuid), public.su_co_cho_xuong(uuid),
  public.tao_don_lam_lai(uuid, text), public.giao_khong_thanh(uuid, text, text, date) from public, anon;
grant execute on function public.nghiem_thu_co_ly_do(uuid, uuid, text), public.tinh_hinh_lap(uuid), public.su_co_cho_xuong(uuid),
  public.tao_don_lam_lai(uuid, text), public.giao_khong_thanh(uuid, text, text, date) to authenticated;

insert into public.schema_migrations (ten) values ('495_lap_dat_viec_mo');

commit;
