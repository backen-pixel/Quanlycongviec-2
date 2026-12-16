-- 538: PHIẾU PHÁT SINH LIÊN VAI — ĐỢT 1 (docs/modules/phat-sinh-lien-vai.md, [pkmax-bit 05/12/2026]: làm trên dev trước khi anh Hùng duyệt
--   đặc tả; số dùng [mặc định]). Phiếu = một dòng ban_ghi_phat_sinh (không bảng phiếu mới). Ô = một việc ban_ghi_viec nối phiếu, nằm trên thẻ
--   của vai đó, có người giữ + hạn; dùng lại Việc của tôi, Quản lý phát sinh, nhắc / leo thang quá hạn của 410.
--   · PS2 tự tạo ô theo loại: chờ khách → Sale "Lấy ý khách"; có hoá đơn → Kế toán "Thu phát sinh"; đảo phát sinh đã có đơn SX nối → Xưởng
--     "Bỏ phần đã bớt"; ảnh hưởng hạn → Sale "Gia hạn"; sự cố cần xưởng → Xưởng; sự cố ảnh hưởng / thiếu hàng → Sale "Báo khách".
--     Người ghi thêm ô bằng them_o_phat_sinh (PS1), đóng ô không cần bằng dong_o_phat_sinh (PS5, lý do ≥ 10 ký tự).
--   · PS4 tự đóng: khách đồng ý; hoá đơn thu đủ / huỷ; đơn SX nối phiếu (ban_ghi.phat_sinh_id) hoặc đơn làm lại từ sự cố; đơn SX của phần bị đảo
--     dừng; thẻ Lắp đặt có ngày lấy hàng mới / kết thúc; đã gia hạn; bình luận "Đã báo khách…"; sự cố đóng.
--   · PS8: xoá / đảo phát sinh → ô đang mở tự đóng, người giữ được báo.
--   · PS6: nhac_phat_sinh() (thợ chạy nền): ô chưa xem sau gio_chua_xem giờ → nhắc người giữ; gấp đôi → báo quản lý (thanh_vien.quan_ly_id).
--     Quá hạn: đã có ở 410 (việc quá hạn, leo thang theo module.leo_thang_ngay).
--   · PS10: chỉ tạo ô trên thẻ CÙNG công ty với deal gốc. PS12 kiểu hạn theo loại; PS13 nguồn / khối gây lỗi trên phiếu; PS14 đơn SX nối phiếu.
--   · Đọc: o_phat_sinh_the(thẻ), phat_sinh_dang_mo(deal) — không trả số tiền; ô của thẻ khác chỉ hiện cho người cùng công ty (Q-PS3, nới nhỏ).
--   Không sửa ghi_phat_sinh, dong_y_phat_sinh, xoa_phat_sinh, tao_sx_con, tao_don_lam_lai, 5 hàm chung, gop_doi_tac, gui_thong_bao (chỉ trigger).
--   Hoàn tác: 538_phieu_phat_sinh_lien_vai_rollback.sql.
begin;

-- ── Dữ liệu ──
alter table public.ban_ghi_viec
  add column phat_sinh_id uuid references public.ban_ghi_phat_sinh(id) on delete set null,
  add column ps_vai text constraint ban_ghi_viec_ps_vai_check
    check (ps_vai in ('sale_y_khach', 'ke_toan', 'xuong', 'lich_lap', 'sale_gia_han', 'sale_bao_khach')),
  add column xem_luc timestamptz,
  add column da_nhac_xem timestamptz,
  add column da_bao_ql_xem timestamptz,
  add column dong_ly_do text constraint ban_ghi_viec_dong_ly_do_check check (length(dong_ly_do) <= 500),
  add constraint ban_ghi_viec_ps_vai_nguon_check check (ps_vai is null or ps_nguon is not null);
create index ban_ghi_viec_phat_sinh_idx on public.ban_ghi_viec (phat_sinh_id) where phat_sinh_id is not null;

alter table public.ban_ghi add column phat_sinh_id uuid references public.ban_ghi_phat_sinh(id) on delete set null;
comment on column public.ban_ghi.phat_sinh_id is '538: đơn phát sinh / đơn làm lại SX nối phiếu phát sinh (PS14). Chỉ ghi qua noi_don_phat_sinh';

alter table public.ban_ghi_phat_sinh
  add column ps_nguon text constraint ban_ghi_phat_sinh_ps_nguon_check check (ps_nguon in ('khach', 'loi_nv')),
  add column ps_khoi_loi text constraint ban_ghi_phat_sinh_ps_khoi_loi_check check (ps_khoi_loi in ('crm', 'san_xuat', 'lap_dat')),
  add constraint ban_ghi_phat_sinh_ps_loi_check check ((ps_khoi_loi is not null) = (ps_nguon is not distinct from 'loi_nv'));

alter table public.module_phat_sinh_loai
  add column kieu_han text constraint module_phat_sinh_loai_kieu_han_check check (kieu_han in ('trong_ngay', 'chot_gio', 'ngay_lam_viec')),
  add column gio_chot time,
  add constraint module_phat_sinh_loai_gio_chot_check check (kieu_han is distinct from 'chot_gio' or gio_chot is not null);

-- Số của từng công ty (PS9) — một dòng / công ty, tạo lần đầu với số [mặc định]; quản trị HST sửa qua dat_cau_hinh_phat_sinh.
create table public.phat_sinh_cau_hinh (
  cong_ty_id uuid primary key,
  he_sinh_thai_id uuid not null,
  han_sale int not null default 2 check (han_sale between 0 and 60),
  han_ke_toan int not null default 7 check (han_ke_toan between 0 and 60),
  han_xuong int not null default 1 check (han_xuong between 0 and 60),
  han_lich_lap int not null default 2 check (han_lich_lap between 0 and 60),
  gio_chua_xem int not null default 24 check (gio_chua_xem between 1 and 240),
  cap_nhat_luc timestamptz not null default now(),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id) on delete cascade
);
alter table public.phat_sinh_cau_hinh enable row level security;
revoke all on public.phat_sinh_cau_hinh from anon, authenticated;

create function public.ps_cau_hinh(p_ct uuid) returns public.phat_sinh_cau_hinh
language plpgsql security definer set search_path = '' as $$
declare c public.phat_sinh_cau_hinh;
begin
  select * into c from public.phat_sinh_cau_hinh where cong_ty_id = p_ct;
  if not found then
    insert into public.phat_sinh_cau_hinh (cong_ty_id, he_sinh_thai_id) select id, he_sinh_thai_id from public.cong_ty where id = p_ct
    on conflict do nothing;
    select * into c from public.phat_sinh_cau_hinh where cong_ty_id = p_ct;
  end if;
  return c;
end $$;

create function public.dat_cau_hinh_phat_sinh(p_ct uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.phat_sinh_cau_hinh := public.ps_cau_hinh(p_ct); d jsonb := coalesce(p_du_lieu, '{}');
begin
  if c.cong_ty_id is null then raise exception 'Không có công ty này'; end if;
  perform public.kiem_quan_tri_hst(c.he_sinh_thai_id);
  begin
    update public.phat_sinh_cau_hinh set
      han_sale = coalesce((d ->> 'han_sale')::int, han_sale), han_ke_toan = coalesce((d ->> 'han_ke_toan')::int, han_ke_toan),
      han_xuong = coalesce((d ->> 'han_xuong')::int, han_xuong), han_lich_lap = coalesce((d ->> 'han_lich_lap')::int, han_lich_lap),
      gio_chua_xem = coalesce((d ->> 'gio_chua_xem')::int, gio_chua_xem), cap_nhat_luc = now()
    where cong_ty_id = p_ct;
  exception when check_violation or invalid_text_representation then
    raise exception 'Hạn 0–60 ngày, giờ chưa xem 1–240';
  end;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'phat_sinh_cau_hinh', p_ct::text, 'UPDATE', to_jsonb(c),
          (select to_jsonb(x) from public.phat_sinh_cau_hinh x where x.cong_ty_id = p_ct), p_ct, c.he_sinh_thai_id);
end $$;

-- Cộng n ngày làm việc (bỏ ngày nghỉ của công ty — cùng cách lui_ve_ngay_lam 466). n = 0 → chính ngày đó.
create function public.cong_ngay_lam(p_ct uuid, p_tu date, p_n int) returns date
language plpgsql stable security definer set search_path = '' as $$
declare d date := p_tu; i int := 0;
begin
  while i < coalesce(p_n, 0) loop
    d := d + 1;
    if public.cong_trong_khoang(p_ct, d, d, true) > 0 then i := i + 1; end if;
    exit when d > p_tu + 3 * p_n + 30;
  end loop;
  return d;
end $$;

-- ── Ô ──
-- Thẻ đích của một vai cho phiếu p (null = không có / khác công ty deal gốc → PS10 không tạo).
create function public.ps_the_dich(p public.ban_ghi_phat_sinh, p_vai text) returns uuid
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
  if v_the is null or not exists (select 1 from public.ban_ghi where id = v_the and cong_ty_id = v_ct and da_xoa_luc is null and ket_thuc_luc is null) then
    return null;
  end if;
  return v_the;
end $$;

-- Tạo một ô (nội bộ). Đã có ô mở cùng vai → trả ô đó.
create function public.tao_o_phat_sinh(p_ps uuid, p_vai text) returns uuid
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

-- Đóng các ô đang mở của phiếu (nội bộ). p_vai null = mọi vai. p_bao: báo người giữ.
create function public.dong_o_phieu(p_ps uuid, p_vai text, p_ly_do text, p_bao boolean) returns int
language plpgsql security definer set search_path = '' as $$
declare v record; n int := 0;
begin
  for v in update public.ban_ghi_viec set xong_luc = now(), dong_ly_do = left(p_ly_do, 500)
           where phat_sinh_id = p_ps and xong_luc is null and (p_vai is null or ps_vai = p_vai)
           returning id, ban_ghi_id, nguoi_lam_id, tieu_de loop
    n := n + 1;
    if p_bao and v.nguoi_lam_id is not null and v.nguoi_lam_id is distinct from public.toi() then
      perform public.gui_thong_bao(b.he_sinh_thai_id, v.nguoi_lam_id, left('Không cần làm nữa — ' || v.tieu_de || ' · ' || p_ly_do, 500), v.ban_ghi_id)
      from public.ban_ghi b where b.id = v.ban_ghi_id;
    end if;
  end loop;
  return n;
end $$;

-- ── Tự tạo / tự đóng (trigger) ──
create function public.ps_sau_them() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.dao_id is not null then
    perform public.dong_o_phieu(new.dao_id, null, 'Phát sinh đã bị đảo (khách bớt)', true);
    if exists (select 1 from public.ban_ghi where phat_sinh_id = new.dao_id and ket_thuc_luc is null and da_xoa_luc is null) then
      perform public.tao_o_phat_sinh(new.id, 'xuong');
    end if;
  end if;
  if new.cho_khach then perform public.tao_o_phat_sinh(new.id, 'sale_y_khach');
  elsif new.hoa_don_id is not null and new.so_tien > 0 then perform public.tao_o_phat_sinh(new.id, 'ke_toan');
  end if;
  if new.so_ngay_han is not null and new.gia_han_luc is null and new.dao_id is null then perform public.tao_o_phat_sinh(new.id, 'sale_gia_han'); end if;
  if new.su_co is not null then
    if new.can_xuong then perform public.tao_o_phat_sinh(new.id, 'xuong'); end if;
    if new.su_co in ('anh_huong', 'thieu_hang') then perform public.tao_o_phat_sinh(new.id, 'sale_bao_khach'); end if;
  end if;
  return null;
end $$;
create trigger ps_tao_o after insert on public.ban_ghi_phat_sinh for each row execute function public.ps_sau_them();

create function public.ps_sau_sua() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  -- 493 / 510 gắn dao_id bằng UPDATE ngay sau khi thêm phát sinh giảm
  if old.dao_id is null and new.dao_id is not null then
    perform public.dong_o_phieu(new.dao_id, null, 'Phát sinh đã bị đảo (khách bớt)', true);
    if exists (select 1 from public.ban_ghi where phat_sinh_id = new.dao_id and ket_thuc_luc is null and da_xoa_luc is null) then
      perform public.tao_o_phat_sinh(new.id, 'xuong');
    end if;
  end if;
  if old.cho_khach and not new.cho_khach then
    perform public.dong_o_phieu(new.id, 'sale_y_khach', 'Khách đã đồng ý', false);
    if new.hoa_don_id is not null then perform public.tao_o_phat_sinh(new.id, 'ke_toan'); end if;
  end if;
  if old.gia_han_luc is null and new.gia_han_luc is not null then perform public.dong_o_phieu(new.id, 'sale_gia_han', 'Đã gia hạn', false); end if;
  if old.don_lam_lai_id is null and new.don_lam_lai_id is not null then perform public.dong_o_phieu(new.id, 'xuong', 'Đã tạo đơn làm lại', false); end if;
  if not old.can_xuong and new.can_xuong and new.su_co is not null and new.dong_luc is null then perform public.tao_o_phat_sinh(new.id, 'xuong'); end if;
  if old.dong_luc is null and new.dong_luc is not null then perform public.dong_o_phieu(new.id, null, 'Sự cố đã đóng', true); end if;
  return null;
end $$;
create trigger ps_dong_o after update on public.ban_ghi_phat_sinh for each row execute function public.ps_sau_sua();

create function public.ps_truoc_xoa() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.dong_o_phieu(old.id, null, 'Phát sinh đã bị xoá', true);
  return old;
end $$;
create trigger ps_xoa_o before delete on public.ban_ghi_phat_sinh for each row execute function public.ps_truoc_xoa();

-- Hoá đơn của phiếu thu đủ / huỷ → đóng ô Kế toán
create function public.ps_hoa_don_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v uuid;
begin
  if new.loai = 'hoa_don' and new.trang_thai in ('da_thu', 'huy') and old.trang_thai is distinct from new.trang_thai then
    for v in select id from public.ban_ghi_phat_sinh where hoa_don_id = new.id loop
      perform public.dong_o_phieu(v, 'ke_toan', case new.trang_thai when 'da_thu' then 'Hoá đơn đã thu đủ' else 'Hoá đơn đã huỷ' end, false);
    end loop;
  end if;
  return null;
end $$;
create trigger ps_hoa_don after update of trang_thai on public.chung_tu for each row execute function public.ps_hoa_don_doi();

-- Thẻ: đơn SX nối phiếu → đóng ô Xưởng; đơn SX của phần bị đảo dừng → đóng ô "Bỏ phần đã bớt"; thẻ Lắp đặt có ngày lấy hàng mới / kết thúc → đóng ô lịch lắp
create function public.ps_the_doi() returns trigger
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
create trigger ps_the_doi after insert or update of phat_sinh_id, ket_thuc_luc, da_xoa_luc, ngay_giao on public.ban_ghi
  for each row execute function public.ps_the_doi();

-- Bình luận "Đã báo khách…" trên deal → đóng ô Sale "Báo khách" mở trước đó
create function public.ps_bao_khach() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.noi_dung like 'Đã báo khách%' then
    update public.ban_ghi_viec set xong_luc = now(), dong_ly_do = 'Đã ghi báo khách'
    where ban_ghi_id = new.ban_ghi_id and ps_vai = 'sale_bao_khach' and xong_luc is null and tao_luc <= new.tao_luc;
  end if;
  return null;
end $$;
create trigger ps_bao_khach after insert on public.ban_ghi_binh_luan for each row execute function public.ps_bao_khach();

-- ── Hàm cho người dùng ──
-- PS1: người sửa được thẻ của phiếu thêm ô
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

-- PS5: người giữ / cùng làm / người ghi phát sinh / người sửa được thẻ của phiếu đóng ô "Không cần làm" kèm lý do
create function public.dong_o_phat_sinh(p_viec uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare v public.ban_ghi_viec; p public.ban_ghi_phat_sinh; b public.ban_ghi; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); n uuid;
begin
  select * into v from public.ban_ghi_viec where id = p_viec for update;
  if not found or v.phat_sinh_id is null then raise exception 'Không có ô phát sinh này'; end if;
  select * into p from public.ban_ghi_phat_sinh where id = v.phat_sinh_id;
  if not (v.nguoi_lam_id = public.toi() or p.nguoi_tao = public.toi()
          or exists (select 1 from public.ban_ghi_viec_nguoi x where x.viec_id = v.id and x.nhan_vien_id = public.toi())
          or public.co_quyen_ban_ghi(p.ban_ghi_id, 'sua')) then
    raise exception 'Chỉ người giữ ô hoặc người ghi phát sinh đóng được' using errcode = '42501';
  end if;
  if v.xong_luc is not null then raise exception 'Ô đã đóng'; end if;
  if length(coalesce(v_ly, '')) < 10 then raise exception 'Đóng ô "Không cần làm" cần lý do (từ 10 ký tự)'; end if;
  update public.ban_ghi_viec set xong_luc = now(), dong_ly_do = left('Không cần làm: ' || v_ly, 500) where id = p_viec;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_viec', p_viec::text, 'UPDATE', jsonb_build_object('xong', false),
          jsonb_build_object('xong', true, 'phat_sinh', p.id, 'vai', v.ps_vai, 'ly_do', v_ly), b.cong_ty_id, b.he_sinh_thai_id);
  foreach n in array array[p.nguoi_tao, v.nguoi_lam_id] loop
    continue when n is null or n = public.toi();
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Ô phát sinh đóng "Không cần làm" — ' || v.tieu_de || ' · ' || v_ly, 500), b.id);
  end loop;
end $$;

-- PS6: người giữ mở ô → ghi đã xem
create function public.xem_o_phat_sinh(p_viec uuid) returns void
language sql security definer set search_path = '' as $$
  update public.ban_ghi_viec set xem_luc = now() where id = p_viec and xem_luc is null and nguoi_lam_id = public.toi()
$$;

-- PS14: nối đơn phát sinh / đơn làm lại SX với phiếu (người tạo đơn: quyền đơn phát sinh của thẻ SX gốc hoặc bàn giao của deal)
create function public.noi_don_phat_sinh(p_sx uuid, p_ps uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare s public.ban_ghi; p public.ban_ghi_phat_sinh; v_goc uuid; v_deal uuid;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  select * into p from public.ban_ghi_phat_sinh where id = p_ps;
  if s.id is null or p.id is null then raise exception 'Không có đơn hoặc phát sinh này'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ nối thẻ Sản xuất'; end if;
  select lk.nguon_id into v_goc from public.ban_ghi_lien_ket lk where lk.dich_id = p_sx limit 1;
  v_deal := public.the_deal_goc(p_sx);
  if v_deal is null or v_deal is distinct from public.the_deal_goc(p.ban_ghi_id) then raise exception 'Đơn và phát sinh không cùng dự án'; end if;
  if not (public.co_quyen_ban_ghi(v_goc, 'dat_xuong') or public.co_quyen_ban_ghi(v_deal, 'ban_giao')) then
    raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" hoặc "Bàn giao" của deal' using errcode = '42501';
  end if;
  update public.ban_ghi set phat_sinh_id = p_ps where id = p_sx;
end $$;

-- ── Đọc (không số tiền) ──
-- Một ô dạng jsonb; người xem thấy ô của thẻ mình xem được, hoặc thẻ ở công ty mình đang làm (Q-PS3)
create function public.ps_o_json(v public.ban_ghi_viec) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', v.id, 'vai', v.ps_vai, 'tieu_de', v.tieu_de, 'han', v.han, 'xem_luc', v.xem_luc,
    'trang_thai', case when v.xong_luc is null then case when v.xem_luc is null then 'chua_xem' else 'dang_lam' end
                       when v.dong_ly_do like 'Không cần làm:%' then 'khong_can' else 'xong' end,
    'dong_ly_do', v.dong_ly_do, 'xong_luc', v.xong_luc, 'nguoi_giu_id', v.nguoi_lam_id,
    'nguoi_giu', (select ho_ten from public.nhan_vien where id = v.nguoi_lam_id), 'la_toi', v.nguoi_lam_id = public.toi(),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'module', m.ma, 'ten_module', m.ten))
  from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = v.ban_ghi_id
$$;
create function public.ps_xem_duoc_o(v public.ban_ghi_viec) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem') or exists (
    select 1 from public.ban_ghi b join public.thanh_vien t on t.cong_ty_id = b.cong_ty_id and t.nhan_vien_id = public.toi()
    where b.id = v.ban_ghi_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
$$;

-- Ô của mọi phát sinh trên một thẻ: [{phat_sinh_id, o: [...]}]
create function public.o_phat_sinh_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('phat_sinh_id', p.id,
            'o', (select coalesce(jsonb_agg(public.ps_o_json(v) order by v.tao_luc), '[]') from public.ban_ghi_viec v
                  where v.phat_sinh_id = p.id and public.ps_xem_duoc_o(v)))), '[]')
          from public.ban_ghi_phat_sinh p where p.ban_ghi_id = p_the);
end $$;

-- Phiếu còn ô mở của một dự án (deal + thẻ trong chuỗi, 3 bước) — khối "Phát sinh đang mở". Nhận deal hoặc bất kỳ thẻ nào trong chuỗi
--   (hộp đơn phát sinh mở từ thẻ Sản xuất), tự tìm deal gốc; quyền kiểm trên thẻ được truyền vào.
create function public.phat_sinh_dang_mo(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p_deal uuid;
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  p_deal := coalesce(public.the_deal_goc(p_the), p_the);
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'loai', p.loai_ten, 'ngay', p.ngay, 'su_co', p.su_co,
            'the', jsonb_build_object('id', b.id, 'so', b.so, 'module', m.ma, 'ten_module', m.ten),
            'o', (select coalesce(jsonb_agg(public.ps_o_json(v) order by v.tao_luc), '[]') from public.ban_ghi_viec v
                  where v.phat_sinh_id = p.id and public.ps_xem_duoc_o(v))) order by p.tao_luc desc), '[]')
          from public.ban_ghi_phat_sinh p join public.ban_ghi b on b.id = p.ban_ghi_id join public.module m on m.id = b.module_id
          where p.ban_ghi_id in (select p_deal union select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_deal
                                 union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_deal
                                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_deal)
            and exists (select 1 from public.ban_ghi_viec v where v.phat_sinh_id = p.id and v.xong_luc is null));
end $$;

-- ── PS6: nhắc ô chưa xem (thợ chạy nền, service_role) ──
create function public.nhac_phat_sinh() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; v_ql uuid; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  for r in select v.*, b.he_sinh_thai_id hst, b.cong_ty_id ct, (public.ps_cau_hinh(b.cong_ty_id)).gio_chua_xem gio
           from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
           where v.phat_sinh_id is not null and v.xong_luc is null and v.xem_luc is null and v.nguoi_lam_id is not null
             and b.da_xoa_luc is null and b.ket_thuc_luc is null and v.da_bao_ql_xem is null loop
    if r.da_nhac_xem is null and r.tao_luc < now() - make_interval(hours => r.gio) then
      perform public.gui_thong_bao(r.hst, r.nguoi_lam_id, left('Phát sinh chưa xem sau ' || r.gio || ' giờ — ' || r.tieu_de, 500), r.ban_ghi_id);
      update public.ban_ghi_viec set da_nhac_xem = now() where id = r.id;
      n := n + 1;
    elsif r.da_nhac_xem is not null and r.tao_luc < now() - make_interval(hours => 2 * r.gio) then
      select tv.quan_ly_id into v_ql from public.thanh_vien tv
      where tv.nhan_vien_id = r.nguoi_lam_id and tv.cong_ty_id = r.ct and tv.quan_ly_id is not null and tv.quan_ly_id <> r.nguoi_lam_id
        and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)
        and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = r.ct
                    and q.tu_ngay <= v_nay and (q.den_ngay is null or q.den_ngay >= v_nay))
      limit 1;
      if v_ql is not null then
        perform public.gui_thong_bao(r.hst, v_ql, left('Báo quản lý: phát sinh ' || (select ho_ten from public.nhan_vien where id = r.nguoi_lam_id)
          || ' chưa xem sau ' || 2 * r.gio || ' giờ — ' || r.tieu_de, 500), r.ban_ghi_id);
        n := n + 1;
      end if;
      update public.ban_ghi_viec set da_bao_ql_xem = now() where id = r.id;
    end if;
  end loop;
  return n;
end $$;

-- ── Quyền gọi ──
revoke execute on function public.ps_cau_hinh(uuid), public.cong_ngay_lam(uuid, date, int), public.ps_the_dich(public.ban_ghi_phat_sinh, text),
  public.tao_o_phat_sinh(uuid, text), public.dong_o_phieu(uuid, text, text, boolean), public.ps_o_json(public.ban_ghi_viec),
  public.ps_xem_duoc_o(public.ban_ghi_viec), public.nhac_phat_sinh(), public.ps_sau_them(), public.ps_sau_sua(), public.ps_truoc_xoa(),
  public.ps_hoa_don_doi(), public.ps_the_doi(), public.ps_bao_khach() from public, anon, authenticated;
grant execute on function public.nhac_phat_sinh() to service_role;
revoke execute on function public.dat_cau_hinh_phat_sinh(uuid, jsonb), public.them_o_phat_sinh(uuid, text), public.dong_o_phat_sinh(uuid, text),
  public.xem_o_phat_sinh(uuid), public.noi_don_phat_sinh(uuid, uuid), public.o_phat_sinh_the(uuid), public.phat_sinh_dang_mo(uuid) from public, anon;
grant execute on function public.dat_cau_hinh_phat_sinh(uuid, jsonb), public.them_o_phat_sinh(uuid, text), public.dong_o_phat_sinh(uuid, text),
  public.xem_o_phat_sinh(uuid), public.noi_don_phat_sinh(uuid, uuid), public.o_phat_sinh_the(uuid), public.phat_sinh_dang_mo(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('538_phieu_phat_sinh_lien_vai');
commit;
