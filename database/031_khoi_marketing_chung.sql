-- 031: KHỐI + MARKETING CHUNG (anh chốt 18/11/2026; docs/12)
--   Sửa 020: 020 gộp "khối" của QLCV1 thành "công ty bật module" (cong_ty_module) — sai cấu trúc. Nay:
--     Hệ sinh thái → KHỐI (khoi) → công ty (cong_ty_khoi, một công ty thuộc nhiều khối)
--                   KHỐI dùng module nào (khoi_module)
--     cong_ty_module KHÔNG còn sửa tay: tự tính = hợp module của các khối công ty thuộc. Phân quyền / RLS / trigger cũ
--     đọc cong_ty_module nên không phải sửa.
--   Marketing là KHỐI CHUNG của hệ sinh thái (loai 'chung'): dữ liệu đầu vào (Trang Facebook, Zalo, web) đổ về đơn vị
--   "Marketing chung" — một dòng cong_ty loai 'chung' của HST; đội Marketing là thành viên đơn vị này. Lead đủ điều kiện
--   → chuyen_lead_cong_ty(): tạo thẻ CRM ở công ty kinh doanh, chép khách, nối liên kết, công ty nhận xem được hội thoại.
--   Không chép nguyên QLCV1: bảng scope của QLCV1 thiếu tenant_id (khối HST này làm mất module của HST khác) — ở đây mọi bảng
--   mang he_sinh_thai_id + khoá ngoại tổ hợp.
begin;

-- ═════════════ 1. Bảng ═════════════
alter table public.cong_ty add column loai text not null default 'cong_ty' check (loai in ('cong_ty', 'chung'));

create table public.khoi (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  ma text not null check (ma ~ '^[a-z][a-z0-9_]{1,39}$'),
  ten text not null check (length(trim(ten)) between 1 and 100),
  loai text not null default 'chuc_nang' check (loai in ('chuc_nang', 'chung')),
  thu_tu int not null default 100,
  tao_luc timestamptz not null default now(),
  unique (he_sinh_thai_id, ma),
  unique (id, he_sinh_thai_id)
);
create unique index khoi_mot_chung on public.khoi (he_sinh_thai_id) where loai = 'chung';   -- mỗi HST một khối chung

create table public.khoi_module (
  khoi_id uuid not null,
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  primary key (khoi_id, module_id),
  foreign key (khoi_id, he_sinh_thai_id) references public.khoi(id, he_sinh_thai_id) on delete cascade,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id)
);
create table public.cong_ty_khoi (
  cong_ty_id uuid not null,
  khoi_id uuid not null,
  he_sinh_thai_id uuid not null,
  primary key (cong_ty_id, khoi_id),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id),
  foreign key (khoi_id, he_sinh_thai_id) references public.khoi(id, he_sinh_thai_id) on delete cascade
);
create index cong_ty_khoi_khoi_idx on public.cong_ty_khoi (khoi_id);

create trigger nhat_ky_khoi after insert or update or delete on public.khoi for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_cong_ty_khoi after insert or delete on public.cong_ty_khoi for each row execute function public.ghi_nhat_ky();

-- ═════════════ 2. cong_ty_module tự tính từ khối ═════════════
create function public.tinh_cong_ty_module(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.cong_ty_module cm where cm.he_sinh_thai_id = p_hst and not exists (
    select 1 from public.cong_ty_khoi ck join public.khoi_module km on km.khoi_id = ck.khoi_id
    where ck.cong_ty_id = cm.cong_ty_id and km.module_id = cm.module_id);
  insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
  select distinct ck.cong_ty_id, km.module_id, p_hst
  from public.cong_ty_khoi ck join public.khoi_module km on km.khoi_id = ck.khoi_id
  where ck.he_sinh_thai_id = p_hst
  on conflict do nothing;
$$;
create function public.khoi_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.tinh_cong_ty_module(coalesce(new.he_sinh_thai_id, old.he_sinh_thai_id));
  return null;
end $$;
create trigger tinh_lai after insert or delete on public.khoi_module for each row execute function public.khoi_doi();
create trigger tinh_lai after insert or delete on public.cong_ty_khoi for each row execute function public.khoi_doi();

-- 020 tự bật MỌI module cho công ty / module mới → bỏ. Công ty mới vào mọi khối chức năng (giữ thói quen cũ "tạo công ty là
-- dùng được CRM / Sản xuất / LĐVC"); đơn vị chung không tự vào. Module mới không tự vào khối nào — quản trị HST gán.
drop trigger cong_ty_module_moi on public.cong_ty;
drop trigger cong_ty_module_moi on public.module;
drop function public.cong_ty_module_moi();
create function public.cong_ty_moi_vao_khoi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.loai = 'cong_ty' then
    insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
    select new.id, k.id, new.he_sinh_thai_id from public.khoi k where k.he_sinh_thai_id = new.he_sinh_thai_id and k.loai = 'chuc_nang'
    on conflict do nothing;
  end if;
  return null;
end $$;
create trigger vao_khoi after insert on public.cong_ty for each row execute function public.cong_ty_moi_vao_khoi();

-- ═════════════ 3. Khối mặc định + đơn vị Marketing chung ═════════════
create function public.tao_khoi_mac_dinh(p_hst uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_khoi uuid; v_ct uuid;
begin
  insert into public.khoi (he_sinh_thai_id, ma, ten, loai, thu_tu) values
    (p_hst, 'marketing', 'Marketing (chung)', 'chung', 5), (p_hst, 'kinh_doanh', 'Khối Kinh doanh', 'chuc_nang', 10),
    (p_hst, 'san_xuat', 'Khối Sản xuất', 'chuc_nang', 20), (p_hst, 'vc_lap_dat', 'Khối Vận chuyển – Lắp đặt', 'chuc_nang', 30)
  on conflict (he_sinh_thai_id, ma) do nothing;
  insert into public.khoi_module (khoi_id, module_id, he_sinh_thai_id)
  select k.id, m.id, p_hst from public.khoi k
  join public.module m on m.he_sinh_thai_id = p_hst and m.ma = case k.ma when 'marketing' then 'marketing' when 'kinh_doanh' then 'crm'
                                                                         when 'san_xuat' then 'san_xuat' when 'vc_lap_dat' then 'ldvc' end
  where k.he_sinh_thai_id = p_hst
  on conflict do nothing;
  -- đơn vị Marketing chung: nơi nối Trang / OA, nơi thẻ lead nằm trước khi chia cho công ty
  select id into v_khoi from public.khoi where he_sinh_thai_id = p_hst and loai = 'chung';
  select id into v_ct from public.cong_ty where he_sinh_thai_id = p_hst and loai = 'chung';
  if v_ct is null then
    insert into public.cong_ty (he_sinh_thai_id, ma, ten, loai) values (p_hst, 'MKT-CHUNG', 'Marketing chung', 'chung') returning id into v_ct;
  end if;
  insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id) values (v_ct, v_khoi, p_hst) on conflict do nothing;
end $$;

create or replace function public.he_sinh_thai_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.chep_vai_tro_mau(new.id);
  perform public.chep_module_mau(new.id);
  perform public.tao_khoi_mac_dinh(new.id);
  return new;
end $$;

-- ═════════════ 4. Chuyển dữ liệu đang có (không mất module nào của công ty nào) ═════════════
-- Mỗi HST: tạo khối mặc định; công ty đang dùng module X → vào khối của X; module tự tạo → mỗi module một khối riêng.
do $$
declare h record; m record; v_k uuid;
begin
  create temp table cu on commit drop as select cong_ty_id, module_id, he_sinh_thai_id from public.cong_ty_module;
  for h in select id from public.he_sinh_thai loop
    perform public.tao_khoi_mac_dinh(h.id);
    for m in select mm.* from public.module mm where mm.he_sinh_thai_id = h.id
             and mm.ma not in ('marketing', 'crm', 'san_xuat', 'ldvc') and exists (select 1 from cu where cu.module_id = mm.id) loop
      insert into public.khoi (he_sinh_thai_id, ma, ten, thu_tu) values (h.id, 'k_' || substr(m.ma, 1, 37), 'Khối ' || m.ten, 50)
      on conflict (he_sinh_thai_id, ma) do update set ten = excluded.ten returning id into v_k;
      insert into public.khoi_module values (v_k, m.id, h.id) on conflict do nothing;
    end loop;
  end loop;
  insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
  select distinct cu.cong_ty_id, km.khoi_id, cu.he_sinh_thai_id
  from cu join public.khoi_module km on km.module_id = cu.module_id
  join public.khoi k on k.id = km.khoi_id and k.loai = 'chuc_nang'
  on conflict do nothing;
  -- kiểm: không công ty nào mất module đang dùng
  if exists (select 1 from cu where not exists (select 1 from public.cong_ty_module x where x.cong_ty_id = cu.cong_ty_id and x.module_id = cu.module_id)
             and (select ma from public.module where id = cu.module_id) <> 'marketing') then
    raise exception 'Chuyển sang khối làm mất module của công ty — dừng';
  end if;
end $$;

-- CRM xem được hội thoại của lead nhận từ Marketing
update public.module_mau set chuc_nang = chuc_nang || '{"hoi_thoai": true}' where ma = 'crm';
update public.module set chuc_nang = chuc_nang || '{"hoi_thoai": true}' where ma = 'crm';

-- ═════════════ 5. Quản lý khối (quản trị HST) ═════════════
create function public.luu_khoi(p_hst uuid, p_id uuid, p_ten text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if v_id is null then
    insert into public.khoi (he_sinh_thai_id, ma, ten) values (p_hst, 'k_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10), p_ten)
    returning id into v_id;
  else
    update public.khoi set ten = p_ten where id = v_id and he_sinh_thai_id = p_hst;
    if not found then raise exception 'Không có khối này'; end if;
  end if;
  return v_id;
end $$;
create function public.xoa_khoi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.khoi;
begin
  select * into k from public.khoi where id = p_id;
  if not found then raise exception 'Không có khối này'; end if;
  perform public.kiem_quan_tri_hst(k.he_sinh_thai_id);
  if k.loai = 'chung' then raise exception 'Không xoá được khối Marketing chung'; end if;
  delete from public.cong_ty_khoi where khoi_id = p_id;  -- trigger tính lại module từng dòng
  delete from public.khoi_module where khoi_id = p_id;
  delete from public.khoi where id = p_id;
end $$;
-- Thay cả danh sách module / công ty của một khối. Khối chung chỉ gồm đơn vị chung (công ty kinh doanh nhận lead qua chuyển).
create function public.dat_khoi(p_khoi uuid, p_module uuid[], p_cong_ty uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.khoi;
begin
  select * into k from public.khoi where id = p_khoi;
  if not found then raise exception 'Không có khối này'; end if;
  perform public.kiem_quan_tri_hst(k.he_sinh_thai_id);
  if p_module is not null then
    if exists (select 1 from unnest(p_module) x where not exists (select 1 from public.module m where m.id = x and m.he_sinh_thai_id = k.he_sinh_thai_id)) then
      raise exception 'Module không thuộc hệ sinh thái này';
    end if;
    delete from public.khoi_module where khoi_id = p_khoi and not (module_id = any (p_module));
    insert into public.khoi_module select p_khoi, x, k.he_sinh_thai_id from unnest(p_module) x on conflict do nothing;
  end if;
  if p_cong_ty is not null then
    if exists (select 1 from unnest(p_cong_ty) x where not exists (
        select 1 from public.cong_ty c where c.id = x and c.he_sinh_thai_id = k.he_sinh_thai_id
          and (c.loai = 'cong_ty') = (k.loai = 'chuc_nang'))) then
      raise exception '%', case when k.loai = 'chung' then 'Khối chung chỉ gồm đơn vị Marketing chung — lead chia cho công ty bằng "Chuyển cho công ty"'
                                else 'Công ty không thuộc hệ sinh thái này (hoặc là đơn vị chung)' end;
    end if;
    delete from public.cong_ty_khoi where khoi_id = p_khoi and not (cong_ty_id = any (p_cong_ty));
    insert into public.cong_ty_khoi select x, p_khoi, k.he_sinh_thai_id from unnest(p_cong_ty) x on conflict do nothing;
  end if;
end $$;

-- 020 dat_cong_ty_module (bật module cho từng công ty) không còn đúng: module đi theo khối
drop function public.dat_cong_ty_module(uuid, uuid[]);

-- ═════════════ 6. Chuyển lead Marketing → CRM công ty ═════════════
-- Ghi liên kết không qua luồng (canh_id 'chuyen_cong_ty'): bỏ bắt buộc phiên bản luồng
alter table public.ban_ghi_lien_ket alter column luong_phien_ban_id drop not null;

create function public.chuyen_lead_cong_ty(p_ban_ghi uuid, p_cong_ty uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'chot') then raise exception 'Cần quyền chốt thẻ này' using errcode = '42501'; end if;
  select * into nguon from public.cong_ty where id = b.cong_ty_id;
  if nguon.loai <> 'chung' then raise exception 'Chỉ chuyển được thẻ của đơn vị Marketing chung'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = p_ban_ghi and canh_id = 'chuyen_cong_ty') then
    raise exception 'Thẻ này đã chuyển cho công ty rồi';
  end if;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong;
  if not found then raise exception 'Công ty nhận không hợp lệ'; end if;
  select m.id into v_crm from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = p_cong_ty
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'crm' and m.dang_hoat_dong;
  if v_crm is null then raise exception 'Công ty "%" không thuộc khối có CRM', dich.ten; end if;
  select id into v_buoc from public.module_buoc where module_id = v_crm and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  select id into v_thang from public.module_buoc where module_id = b.module_id and dang_hoat_dong and loai = 'thang' order by thu_tu limit 1;
  if v_thang is null then raise exception 'Module của thẻ chưa có giai đoạn thắng'; end if;

  -- khách: công ty nhận đã có khách cùng SĐT thì dùng lại, chưa thì chép sang (định danh Facebook / Zalo ở lại Marketing)
  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then select id into v_dt from public.doi_tac where cong_ty_id = p_cong_ty and sdt = d.sdt limit 1; end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi)
      values (dich.he_sinh_thai_id, p_cong_ty, 'khach', d.ten, d.sdt, d.email, d.dia_chi, d.ghi_chu, d.nguon, public.toi())
      returning id into v_dt;
    end if;
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || v_crm::text));   -- cùng khoá với tao_ban_ghi
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, han_chot, uu_tien, nguoi_tao, doi_tac_id)
  values (b.he_sinh_thai_id, p_cong_ty, v_crm, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = v_crm), 0) + 1,
          b.tieu_de, b.mo_ta, b.han_chot, b.uu_tien, public.toi(), v_dt)
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_ban_ghi, v_id, 'chuyen_cong_ty', null, 'tom_tat');
  perform public.chuyen_buoc(p_ban_ghi, v_thang, 'Chuyển cho ' || dich.ten);
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: ' || left(b.tieu_de, 200), v_id)
  from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') x;
  return v_id;
end $$;

-- Công ty có thể nhận lead (cho ô chọn): công ty kinh doanh của HST thuộc khối có CRM
create function public.cong_ty_nhan_lead(p_ban_ghi uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
  from public.ban_ghi b join public.cong_ty c on c.he_sinh_thai_id = b.he_sinh_thai_id and c.loai = 'cong_ty' and c.dang_hoat_dong
  where b.id = p_ban_ghi and public.co_quyen_ban_ghi(p_ban_ghi, 'chot')
    and exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id and m.ma = 'crm' where cm.cong_ty_id = c.id)
$$;

-- Hội thoại của thẻ (thay 030): thêm tin của thẻ Marketing đã chuyển sang thẻ này — người nhận lead thấy khách đã nói gì
create or replace function public.hoi_thoai_cua_the(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten) x
    from public.kh_hoi_thoai h join public.kh_tin_nhan t on t.hoi_thoai_id = h.id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where t.ban_ghi_id = p_ban_ghi
       or t.ban_ghi_id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_ban_ghi and lk.canh_id = 'chuyen_cong_ty')
       or (h.doi_tac_id = (select doi_tac_id from public.ban_ghi where id = p_ban_ghi) and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
    order by t.luc desc limit 500) s);
end $$;

-- ═════════════ 7. RLS, quyền gọi ═════════════
alter table public.khoi enable row level security;
alter table public.khoi_module enable row level security;
alter table public.cong_ty_khoi enable row level security;
-- ai trong HST cũng xem được cấu trúc khối (như cong_ty_module)
create policy doc on public.khoi for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()) or he_sinh_thai_id in (select n.he_sinh_thai_id from public.nhan_vien n where n.id = public.toi()));
create policy doc on public.khoi_module for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()) or he_sinh_thai_id in (select n.he_sinh_thai_id from public.nhan_vien n where n.id = public.toi()));
create policy doc on public.cong_ty_khoi for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()) or he_sinh_thai_id in (select n.he_sinh_thai_id from public.nhan_vien n where n.id = public.toi()));
revoke all on public.khoi, public.khoi_module, public.cong_ty_khoi from anon, authenticated;
grant select on public.khoi, public.khoi_module, public.cong_ty_khoi to authenticated;

revoke execute on function public.tinh_cong_ty_module(uuid), public.khoi_doi(), public.cong_ty_moi_vao_khoi(), public.tao_khoi_mac_dinh(uuid),
  public.luu_khoi(uuid, uuid, text), public.xoa_khoi(uuid), public.dat_khoi(uuid, uuid[], uuid[]),
  public.chuyen_lead_cong_ty(uuid, uuid), public.cong_ty_nhan_lead(uuid) from public, anon;
revoke execute on function public.tinh_cong_ty_module(uuid), public.khoi_doi(), public.cong_ty_moi_vao_khoi(), public.tao_khoi_mac_dinh(uuid) from authenticated;
grant execute on function public.luu_khoi(uuid, uuid, text), public.xoa_khoi(uuid), public.dat_khoi(uuid, uuid[], uuid[]),
  public.chuyen_lead_cong_ty(uuid, uuid), public.cong_ty_nhan_lead(uuid) to authenticated;

commit;
