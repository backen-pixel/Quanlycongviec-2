-- 562: MUA HÀNG — PHIẾU NHẬN, ĐÓNG ĐƠN CÒN THIẾU, NHẬT KÝ ĐIỂM CHỐT, KHÔNG XUẤT KHO CHO THẺ ĐÃ KẾT THÚC
--   (đặc tả modules/thu-mua-kho.md: Đợt 0 V1, V2 + TM4, TM5; bản vẽ Stitch TM3, TM4 ở docs/33).
--   · TM4 phiếu nhận: mỗi lần nhận hàng là một phiếu (ngày nhận thật, số phiếu giao / hoá đơn của NCC, ghi chú, kho, người nhận).
--     Mỗi dòng ghi số ĐẠT (vào kho, cộng "đã nhận" như cũ) và số LỖI (ghi riêng, không vào kho, không tính đã nhận — NCC giao bù sau).
--     Có hàng lỗi thì bắt ghi tình trạng. nhan_hang_don_mua đổi chữ ký: thêm p_phieu (mặc định '{}'), bỏ bản 3 tham số.
--   · TM5 đóng đơn còn thiếu: dong_don_mua(đơn, lý do) — chỉ đơn "về một phần", quyền duyệt đơn mua. Đơn sang "dong" (Đã đóng, thiếu).
--     Yêu cầu chưa nhận gì → "chờ mua"; nhận một phần → dòng gốc "đã về", phần thiếu thành yêu cầu "chờ mua" mới cùng thẻ, cùng người tạo
--     (không chép nguon_dong_id vì chỉ mục duy nhất 268). Báo người tạo yêu cầu + người nhận của thẻ (như huỷ đơn 492).
--   · V1 (TM15): gửi / NCC xác nhận / huỷ (doi_trang_thai_don_mua, thân 521), sửa nhà cung cấp, sửa kho (luu_ncc, luu_kho, thân 264),
--     nhận hàng, đóng đơn: ghi nhật ký cùng giao dịch.
--   · V2 (TM7, H7): xuat_kho (thân 264) chặn thẻ Sản xuất đã kết thúc.
--   · chi_tiet_don_mua (thân 264) trả thêm phiếu nhận (không giá), lý do đóng.
--   Không đụng giá vốn dự án (H2, H3 chờ Q-TM5), không sửa tien_du_an, không sửa 5 hàm chung. SIẾT, không ai thấy thêm gì.
--   Hoàn tác: 562_mua_hang_phieu_nhan_dong_don_rollback.sql (chỉ khi chưa có đơn "dong").
begin;

-- trạng thái "dong" của đơn mua (tìm ràng buộc theo nội dung như 468)
do $$ declare v text; begin
  select conname into v from pg_constraint
  where conrelid = 'public.don_mua'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%ve_mot_phan%';
  execute format('alter table public.don_mua drop constraint %I', v);
end $$;
alter table public.don_mua add constraint don_mua_trang_thai_check
  check (trang_thai in ('nhap', 'da_gui', 'ncc_xac_nhan', 've_mot_phan', 'da_ve', 'dong', 'huy'));
alter table public.don_mua add column ly_do_dong text check (length(ly_do_dong) <= 500), add column dong_luc timestamptz;

create table public.phieu_nhan (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  don_mua_id uuid not null references public.don_mua(id),
  kho_id uuid references public.kho(id),
  ngay_nhan date not null,
  so_chung_tu text check (length(so_chung_tu) <= 100),
  ghi_chu text check (length(ghi_chu) <= 500),
  nguoi_nhan uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now()
);
create index phieu_nhan_don_idx on public.phieu_nhan (don_mua_id);
create table public.phieu_nhan_dong (
  id uuid primary key default gen_random_uuid(),
  phieu_id uuid not null references public.phieu_nhan(id),
  don_mua_dong_id uuid not null references public.don_mua_dong(id),
  so_luong numeric not null check (so_luong >= 0 and so_luong < 1e9),
  so_loi numeric not null default 0 check (so_loi >= 0 and so_loi < 1e9),
  check (so_luong + so_loi > 0)
);
create index phieu_nhan_dong_phieu_idx on public.phieu_nhan_dong (phieu_id);
-- phiếu nhận chỉ ghi thêm (như sổ kho)
create trigger chan_sua_phieu_nhan before update or delete on public.phieu_nhan for each row execute function public.chan_sua_so_kho();
create trigger chan_sua_phieu_nhan_dong before update or delete on public.phieu_nhan_dong for each row execute function public.chan_sua_so_kho();
alter table public.phieu_nhan enable row level security;
alter table public.phieu_nhan_dong enable row level security;
revoke all on public.phieu_nhan, public.phieu_nhan_dong from anon, authenticated;

drop function public.nhan_hang_don_mua(uuid, uuid, jsonb);
create function public.nhan_hang_don_mua(p_id uuid, p_kho uuid, p_ds jsonb, p_phieu jsonb default '{}') returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; v jsonb; l public.don_mua_dong; y public.yeu_cau_vat_tu; n uuid; v_sl numeric;
  v_loi numeric; v_phieu uuid; v_so_dong int := 0; v_tong_loi numeric := 0;
  v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_ngay date; v_ct text := nullif(trim(coalesce(p_phieu ->> 'so_chung_tu', '')), ''); v_gc text := nullif(trim(coalesce(p_phieu ->> 'ghi_chu', '')), '');
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho để nhận hàng');
  if d.trang_thai not in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') then raise exception 'Đơn chưa gửi hoặc đã nhận đủ / huỷ'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) = 0 then raise exception 'Chọn dòng nhận hàng'; end if;
  if p_kho is not null and not exists (select 1 from public.kho where id = p_kho and cong_ty_id = d.cong_ty_id and dang_dung) then raise exception 'Kho không hợp lệ'; end if;
  -- 562 (TM4): phiếu nhận — ngày nhận thật (không sau hôm nay, không trước ngày đơn), số phiếu giao / hoá đơn của NCC
  v_ngay := coalesce(nullif(p_phieu ->> 'ngay_nhan', '')::date, v_nay);
  if v_ngay > v_nay then raise exception 'Ngày nhận không được sau hôm nay'; end if;
  if v_ngay < d.ngay then raise exception 'Ngày nhận không được trước ngày lập đơn'; end if;
  if length(v_ct) > 100 then raise exception 'Số chứng từ NCC tối đa 100 ký tự'; end if;
  if length(v_gc) > 500 then raise exception 'Ghi chú tối đa 500 ký tự'; end if;
  insert into public.phieu_nhan (he_sinh_thai_id, cong_ty_id, don_mua_id, kho_id, ngay_nhan, so_chung_tu, ghi_chu, nguoi_nhan)
  values (d.he_sinh_thai_id, d.cong_ty_id, d.id, coalesce(p_kho, d.kho_id), v_ngay, v_ct, v_gc, public.toi()) returning id into v_phieu;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_sl := coalesce((v ->> 'so_luong')::numeric, 0); v_loi := coalesce((v ->> 'so_loi')::numeric, 0);
    continue when v_sl = 0 and v_loi = 0;
    if v_loi < 0 then raise exception 'Số lỗi không âm'; end if;
    select * into l from public.don_mua_dong where id = (v ->> 'dong_id')::uuid and don_mua_id = d.id for update;
    if not found then raise exception 'Dòng không thuộc đơn này'; end if;
    if v_sl < 0 or l.da_nhan + v_sl > l.so_luong then raise exception 'Nhận quá số lượng đặt ở dòng "%"', l.ten; end if;
    if l.hang_hoa_id is not null and v_sl > 0 then
      if coalesce(p_kho, d.kho_id) is null then raise exception 'Chọn kho nhận hàng'; end if;
      insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, don_mua_dong_id, ghi_chu, nguoi_tao)
      values (d.he_sinh_thai_id, d.cong_ty_id, coalesce(p_kho, d.kho_id), l.hang_hoa_id, 'nhap', v_sl, l.don_gia, l.id, left('Nhận hàng ' || public.ma_don_mua(d.so) || coalesce(' · ' || v_ct, ''), 500), public.toi());
    end if;
    update public.don_mua_dong set da_nhan = da_nhan + v_sl where id = l.id;
    -- 562: hàng lỗi ghi riêng trên phiếu, không vào kho, không tính đã nhận
    insert into public.phieu_nhan_dong (phieu_id, don_mua_dong_id, so_luong, so_loi) values (v_phieu, l.id, v_sl, v_loi);
    v_so_dong := v_so_dong + 1; v_tong_loi := v_tong_loi + v_loi;
    if l.da_nhan + v_sl = l.so_luong and l.yeu_cau_id is not null then
      update public.yeu_cau_vat_tu set trang_thai = 'da_ve', cap_nhat_luc = now() where id = l.yeu_cau_id returning * into y;
      foreach n in array array(select y.nguoi_tao union select public.nguoi_nhan_the_sx(y.ban_ghi_id)) loop
        continue when n is null or n = public.toi();
        perform public.gui_thong_bao(d.he_sinh_thai_id, n, 'Vật tư "' || l.ten || '" đã về (đơn ' || public.ma_don_mua(d.so) || ')', y.ban_ghi_id);
      end loop;
    end if;
  end loop;
  if v_so_dong = 0 then raise exception 'Nhập số đạt hoặc số lỗi của ít nhất một dòng'; end if;
  if v_tong_loi > 0 and length(coalesce(v_gc, '')) < 3 then raise exception 'Có hàng lỗi — ghi tình trạng ở ô Ghi chú'; end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'phieu_nhan', v_phieu::text, 'INSERT', jsonb_build_object('don_mua', d.id, 'ma', public.ma_don_mua(d.so), 'ngay_nhan', v_ngay,
          'so_chung_tu', v_ct, 'so_dong', v_so_dong, 'so_loi', v_tong_loi), d.cong_ty_id, d.he_sinh_thai_id);
  update public.don_mua set trang_thai = case when not exists (select 1 from public.don_mua_dong where don_mua_id = d.id and da_nhan < so_luong) then 'da_ve' else 've_mot_phan' end,
    kho_id = coalesce(p_kho, kho_id), cap_nhat_luc = now() where id = d.id;
end $function$;

create function public.dong_don_mua(p_id uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_mua; l record; r record; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_con numeric; v_tach int := 0;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để đóng đơn');
  if d.trang_thai <> 've_mot_phan' then raise exception 'Chỉ đóng được đơn đã về một phần (chưa nhận gì thì huỷ đơn)'; end if;
  if length(coalesce(v_ly, '')) < 3 then raise exception 'Ghi lý do đóng đơn (NCC hết hàng, giao thiếu…)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  -- phần chưa về của từng yêu cầu: dòng gốc giữ phần đã về ("đã về"), phần thiếu thành một yêu cầu "chờ mua" mới cùng thẻ, cùng người tạo
  for l in select dl.*, y.so_luong yc_so_luong from public.don_mua_dong dl join public.yeu_cau_vat_tu y on y.id = dl.yeu_cau_id
           where dl.don_mua_id = d.id and dl.da_nhan < dl.so_luong and y.trang_thai = 'da_dat' for update of y loop
    v_con := l.yc_so_luong - l.da_nhan;
    if l.da_nhan = 0 then
      update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where id = l.yeu_cau_id;
    else
      update public.yeu_cau_vat_tu set trang_thai = 'da_ve', cap_nhat_luc = now() where id = l.yeu_cau_id;
      if v_con > 0 then
        insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, can_ngay, ghi_chu, loai_mua, nguoi_tao)
        select y.he_sinh_thai_id, y.cong_ty_id, y.ban_ghi_id, y.hang_hoa_id, y.ten, y.don_vi, v_con, y.can_ngay,
               left('Phần còn thiếu của đơn ' || public.ma_don_mua(d.so) || coalesce(' · ' || y.ghi_chu, ''), 1000), y.loai_mua, y.nguoi_tao
        from public.yeu_cau_vat_tu y where y.id = l.yeu_cau_id;
      end if;
    end if;
    v_tach := v_tach + 1;
  end loop;
  update public.don_mua set trang_thai = 'dong', ly_do_dong = left(v_ly, 500), dong_luc = now(), cap_nhat_luc = now() where id = d.id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'don_mua', d.id::text, 'UPDATE', jsonb_build_object('trang_thai', d.trang_thai),
          jsonb_build_object('trang_thai', 'dong', 'ma', public.ma_don_mua(d.so), 'ly_do', v_ly, 'yeu_cau_tro_lai', v_tach), d.cong_ty_id, d.he_sinh_thai_id);
  if v_tach > 0 then
    for r in select * from public.nguoi_nhan_don_mua(d.id) loop
      continue when r.nhan_vien_id is not distinct from public.toi();
      perform public.gui_thong_bao(d.he_sinh_thai_id, r.nhan_vien_id, left('Đơn mua ' || public.ma_don_mua(d.so) || ' đã đóng còn thiếu: ' || v_ly
        || ' — phần chưa về của vật tư ' || coalesce(public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = r.ban_ghi_id)), 'thẻ')
        || ' trở lại "Chờ mua".', 500), r.ban_ghi_id);
    end loop;
  end if;
end $$;

revoke execute on function public.nhan_hang_don_mua(uuid, uuid, jsonb, jsonb), public.dong_don_mua(uuid, text) from public, anon;
grant execute on function public.nhan_hang_don_mua(uuid, uuid, jsonb, jsonb), public.dong_don_mua(uuid, text) to authenticated;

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
  -- 562 (TM15): trạng thái + nhật ký cùng giao dịch
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'don_mua', d.id::text, 'UPDATE', jsonb_build_object('trang_thai', d.trang_thai),
          jsonb_build_object('trang_thai', p_trang_thai, 'ma', public.ma_don_mua(d.so)) || coalesce(jsonb_build_object('ly_do', nullif(trim(p_ly_do), '')), '{}'),
          d.cong_ty_id, d.he_sinh_thai_id);
end $function$;

create or replace function public.luu_ncc(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid; v_cu jsonb;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.tao', 'Cần quyền lập đơn mua để sửa nhà cung cấp');
  if p_id is not null then select to_jsonb(n) - 'he_sinh_thai_id' - 'cong_ty_id' into v_cu from public.nha_cung_cap n where n.id = p_id and n.cong_ty_id = p_cong_ty; end if;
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
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'nha_cung_cap', v_id::text, case when p_id is null then 'INSERT' else 'UPDATE' end, v_cu, (select to_jsonb(n) - 'he_sinh_thai_id' - 'cong_ty_id' from public.nha_cung_cap n where n.id = v_id), c.id, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;   -- 562 (TM15)
  return v_id;
end $function$;

create or replace function public.luu_kho(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid; v_cu jsonb;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'kho.kiem_ke', 'Cần quyền kiểm kê / quản lý kho');
  if p_id is not null then select to_jsonb(k) - 'he_sinh_thai_id' - 'cong_ty_id' into v_cu from public.kho k where k.id = p_id and k.cong_ty_id = p_cong_ty; end if;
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
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'kho', v_id::text, case when p_id is null then 'INSERT' else 'UPDATE' end, v_cu, (select to_jsonb(k) - 'he_sinh_thai_id' - 'cong_ty_id' from public.kho k where k.id = v_id), c.id, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;   -- 562 (TM15)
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
  -- 562 (TM7, H7): không xuất cho thẻ Sản xuất đã kết thúc
  if p_ban_ghi is not null and exists (select 1 from public.ban_ghi where id = p_ban_ghi and ket_thuc_luc is not null) then
    raise exception 'Thẻ Sản xuất đã kết thúc — không xuất kho cho thẻ này';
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
    'ghi_chu', d.ghi_chu, 'ly_do_huy', d.ly_do_huy, 'ly_do_dong', d.ly_do_dong, 'dong_luc', d.dong_luc,
    -- 562 (TM4): các phiếu nhận, không giá
    'phieu_nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'ngay_nhan', p.ngay_nhan, 'so_chung_tu', p.so_chung_tu, 'ghi_chu', p.ghi_chu,
        'kho', (select ten from public.kho where id = p.kho_id), 'nguoi', (select ho_ten from public.nhan_vien where id = p.nguoi_nhan), 'luc', p.tao_luc,
        'dong', (select jsonb_agg(jsonb_build_object('ten', l.ten, 'don_vi', l.don_vi, 'so_luong', pd.so_luong, 'so_loi', pd.so_loi) order by l.thu_tu)
                 from public.phieu_nhan_dong pd join public.don_mua_dong l on l.id = pd.don_mua_dong_id where pd.phieu_id = p.id))
        order by p.tao_luc), '[]') from public.phieu_nhan p where p.don_mua_id = d.id), 'ncc_id', d.ncc_id, 'kho_id', d.kho_id, 'xem_gia', v_gia,
    'ncc', (select jsonb_build_object('ten', n.ten, 'sdt', n.sdt, 'email', n.email, 'ma_so_thue', n.ma_so_thue, 'dia_chi', n.dia_chi) from public.nha_cung_cap n where n.id = d.ncc_id),
    'kho', (select ten from public.kho where id = d.kho_id), 'nguoi_tao', (select ho_ten from public.nhan_vien where id = d.nguoi_tao),
    'cong_ty', (select ten from public.cong_ty where id = d.cong_ty_id),
    'tong', case when v_gia then (select coalesce(sum(so_luong * don_gia), 0) from public.don_mua_dong where don_mua_id = d.id) end,
    'dong', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'hang_hoa_id', l.hang_hoa_id, 'ma', h.ma, 'ten', l.ten, 'don_vi', l.don_vi, 'so_luong', l.so_luong,
        'da_nhan', l.da_nhan, 'yeu_cau_id', l.yeu_cau_id, 'the', (select '#' || b.so || ' ' || b.tieu_de from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id where y.id = l.yeu_cau_id))
        || case when v_gia then jsonb_build_object('don_gia', l.don_gia) else '{}' end order by l.thu_tu), '[]')
      from public.don_mua_dong l left join public.hang_hoa h on h.id = l.hang_hoa_id where l.don_mua_id = d.id));
end $function$;

insert into public.schema_migrations (ten) values ('562_mua_hang_phieu_nhan_dong_don');
commit;
