-- 649: BỘ MẪU DỰ ÁN THEO Ô LUỒNG × CHẶNG — ĐỢT 1: LUỒNG HỨA VÀ CÔNG NỢ (docs/modules/bo-mau-luoi-truc.md BM1–BM4, BM8, BM9)
--   [pkmax-bit 19/12 "Duyệt đề xuất"]. Mỗi việc mẫu gắn một ô của lưới trục chính (luồng + chặng 1–10). Deal vào pipeline Deal / Khách →
--   sinh mọi việc mẫu dạng "chờ chặng" trên deal (như việc chờ giai đoạn 235: không hạn, không người, không báo). Dự án tới chặng nào →
--   việc của các ô từ chặng 1 tới chặng đó được kích hoạt: hạn = hôm nay + số ngày, người làm theo vai (Sale phụ trách / kế toán như 617),
--   người làm được báo (bao_giao_viec 235). Đi lùi chặng không thu hồi việc đã kích hoạt.
--   Chặng của dự án (chang_du_an) tính như trang chi tiết (lib/duAnChiTiet.js changLuoi): thẻ Lắp đặt / Sản xuất trong chuỗi trước, không có
--   thì cột có cờ chặng (610) gần nhất phía trước cột của deal, không có cờ thì "Cọc". Đơn đang chờ ở CRM xưởng (645) → vẫn theo cột deal.
--   Chọn mẫu: công ty của deal; có mẫu đúng Phân loại của deal (phan_loai_the) thì chỉ dùng các mẫu đó, không thì mẫu "mọi loại".
--   Bảng mới du_an_viec_mau (RLS: đọc mẫu của công ty mình; ghi qua luu_ / xoa_du_an_viec_mau, chỉ quản trị hệ sinh thái như bộ nhiệm vụ 140).
--   ban_ghi_viec thêm du_an_mau_id, chang_truc, luong. luoi_truc_du_an (thân 621) xếp việc mẫu đúng ô, trả thêm cờ cho.
--   CHƯA LÀM (đợt sau): luồng Thực hiện hứa (BM5, BM6 — phần Sản xuất chờ v0.3), Mua hàng (BM7), vai "người cụ thể".
--   Công ty chưa có mẫu nào: hai trigger mới thoát ngay, không đổi gì. Không đụng 5 hàm chung. NỚI: quản trị hệ sinh thái soạn được mẫu mới;
--   không ai thấy thêm dữ liệu. Hoàn tác: 649_bo_mau_du_an_rollback.sql.
begin;

create table public.du_an_viec_mau (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid not null,
  phan_loai text check (phan_loai is null or length(trim(phan_loai)) between 1 and 100),
  luong text not null check (luong in ('hua', 'tien')),
  chang text not null check (chang in ('coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve', 'san_xuat', 'cho_giao', 'dang_lap', 'cho_thu_tien', 'hoan_thanh')),
  tieu_de text not null check (length(trim(tieu_de)) between 1 and 300),
  mo_ta text check (length(mo_ta) <= 2000),
  han_ngay int not null default 0 check (han_ngay between 0 and 365),
  vai text not null default 'phu_trach' check (vai in ('phu_trach', 'ke_toan')),
  thu_tu int not null default 0,
  tao_luc timestamptz not null default now(),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id) on delete cascade
);
create index du_an_viec_mau_cong_ty on public.du_an_viec_mau (cong_ty_id, chang, thu_tu);
alter table public.du_an_viec_mau enable row level security;
create policy doc on public.du_an_viec_mau for select to authenticated using (cong_ty_id in (select public.cong_ty_cua_toi()));
revoke all on public.du_an_viec_mau from anon, authenticated;
grant select on public.du_an_viec_mau to authenticated;
create trigger nhat_ky_du_an_viec_mau after insert or update or delete on public.du_an_viec_mau for each row execute function public.ghi_nhat_ky();

alter table public.ban_ghi_viec
  add column du_an_mau_id uuid references public.du_an_viec_mau(id) on delete set null,
  add column chang_truc text check (chang_truc in ('coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve', 'san_xuat', 'cho_giao', 'dang_lap', 'cho_thu_tien', 'hoan_thanh')),
  add column luong text check (luong in ('hua', 'tien'));
create unique index ban_ghi_viec_du_an_mau on public.ban_ghi_viec (ban_ghi_id, du_an_mau_id) where du_an_mau_id is not null;

-- thứ tự chặng 1–10 (null = không phải chặng)
create function public.so_chang_truc(p_chang text) returns int
language sql immutable set search_path = '' as $$ select array_position(array['coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve', 'san_xuat', 'cho_giao', 'dang_lap', 'cho_thu_tien', 'hoan_thanh'], p_chang) $$;

-- Chặng hiện tại của dự án (mã 10 chặng). Hàm nội bộ.
create function public.chang_du_an(p_deal uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare d public.ban_ghi; t record; v_cot text; v_thu numeric;
begin
  select * into d from public.ban_ghi where id = p_deal;
  if d.id is null then return null; end if;
  with recursive c(id, sau) as (select lk.dich_id, 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = p_deal
                                union all select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  select coalesce(bool_or(m.ma = 'san_xuat'), false) as co_sx, coalesce(bool_or(m.ma = 'ldvc'), false) as co_ld,
         coalesce(bool_or(m.ma = 'san_xuat' and b.ket_thuc_luc is null), false) as sx_mo,
         coalesce(bool_or(m.ma = 'ldvc' and b.ket_thuc_luc is null), false) as ld_mo,
         coalesce(bool_or(m.ma = 'ldvc' and b.ket_thuc_luc is null and b.tiep_nhan_luc is not null and b.ngay_giao is not null), false) as ld_san
  into t from (select distinct id from c) x join public.ban_ghi b on b.id = x.id and b.da_xoa_luc is null join public.module m on m.id = b.module_id;
  -- như ds_du_an (604) chang7 rồi trucChinh.js TU_CHANG7: Lắp đặt mở → Đang lắp / Chờ giao; Sản xuất mở → Sản xuất; Lắp đặt xong → Chờ thu tiền /
  -- Hoàn thành; Sản xuất xong chưa Lắp đặt → Chờ giao
  if t.ld_mo then return case when t.ld_san then 'dang_lap' else 'cho_giao' end; end if;
  if t.sx_mo then return 'san_xuat'; end if;
  if t.co_ld then
    select coalesce(sum(ct.tong_tien) - coalesce(sum((select sum(kt.so_tien) from public.khoan_thu kt where kt.chung_tu_id = ct.id)), 0), 0) into v_thu
    from public.chung_tu ct where ct.ban_ghi_id = p_deal and ct.loai = 'hoa_don' and ct.trang_thai <> 'huy';
    return case when v_thu > 0 then 'cho_thu_tien' else 'hoan_thanh' end;
  end if;
  if t.co_sx then return 'cho_giao'; end if;
  -- chưa có thẻ trong chuỗi (kể cả đơn đang chờ ở CRM xưởng): cột có cờ chặng gần nhất phía trước cột của deal (như luoi_truc_du_an 621)
  select g.chang_truc into v_cot from public.module_buoc cur join public.module_buoc g on g.pipeline_id = cur.pipeline_id
  where cur.id = d.buoc_id and g.chang_truc is not null and g.dang_hoat_dong and g.thu_tu <= cur.thu_tu order by g.thu_tu desc limit 1;
  return coalesce(v_cot, 'coc');
end $$;
revoke execute on function public.chang_du_an(uuid) from public, anon, authenticated;

-- Sinh việc mẫu (chờ chặng) rồi kích hoạt việc của các chặng đã tới. Trả số việc vừa kích hoạt. Hàm nội bộ (trigger gọi).
create function public.chay_viec_mau_du_an(p_deal uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi; v_pl text; v_so int; v_kt uuid; v_n int := 0; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select b.* into d from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm' where b.id = p_deal and b.da_xoa_luc is null;
  if d.id is null or not exists (select 1 from public.du_an_viec_mau where cong_ty_id = d.cong_ty_id) then return 0; end if;
  -- chỉ deal (pipeline Deal / Khách), không lead; deal ở cột huỷ thì thôi
  if not exists (select 1 from public.module_buoc g where g.id = d.buoc_id and g.nhom in ('deal', 'khach') and g.loai <> 'huy') then return 0; end if;
  v_pl := public.phan_loai_the(d.id);
  insert into public.ban_ghi_viec (ban_ghi_id, du_an_mau_id, tieu_de, mo_ta, chang_truc, luong, cho_giai_doan, tao_luc)
  select d.id, m.id, m.tieu_de, m.mo_ta, m.chang, m.luong, true, now() + m.thu_tu * interval '1 microsecond'
  from public.du_an_viec_mau m
  where m.cong_ty_id = d.cong_ty_id
    and (m.phan_loai is not distinct from v_pl
         or (m.phan_loai is null and not exists (select 1 from public.du_an_viec_mau x where x.cong_ty_id = d.cong_ty_id and x.phan_loai = v_pl)))
  on conflict (ban_ghi_id, du_an_mau_id) where du_an_mau_id is not null do nothing;

  v_so := public.so_chang_truc(public.chang_du_an(d.id));
  -- kế toán: như tao_viec_ke_toan (617) — người chốt tiền có vai Kế toán đứng trước
  select x into v_kt from public.nguoi_quan_ly_module(d.cong_ty_id, 'crm') x
  order by exists (select 1 from public.thanh_vien tv join public.vai_tro vt on vt.he_sinh_thai_id = tv.he_sinh_thai_id and vt.ma = tv.vai_tro
                   where tv.nhan_vien_id = x and tv.cong_ty_id = d.cong_ty_id and vt.phan_he = 'ke_toan'
                     and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)) desc, x
  limit 1;
  with kich as (
    update public.ban_ghi_viec v set cho_giai_doan = false,
      han = coalesce(v.han, v_nay + m.han_ngay),
      nguoi_lam_id = coalesce(v.nguoi_lam_id, case m.vai when 'ke_toan' then v_kt else d.phu_trach_id end)
    from public.du_an_viec_mau m
    where v.ban_ghi_id = d.id and v.cho_giai_doan and v.du_an_mau_id = m.id and public.so_chang_truc(m.chang) <= v_so
    returning v.nguoi_lam_id
  ), tg as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct d.id, nguoi_lam_id, 'tham_gia' from kich where nguoi_lam_id is not null and nguoi_lam_id is distinct from d.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from kich;
  return v_n;
end $$;
revoke execute on function public.chay_viec_mau_du_an(uuid) from public, anon, authenticated;

-- Thẻ đổi cột / nhận lệnh / có ngày giao (của deal hoặc của thẻ trong chuỗi) → chạy cho deal gốc
create function public.viec_mau_du_an_theo_the() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name = 'ban_ghi_lien_ket' then perform public.chay_viec_mau_du_an(public.the_deal_goc(new.nguon_id));
  else perform public.chay_viec_mau_du_an(public.the_deal_goc(new.id)); end if;
  return null;
end $$;
revoke execute on function public.viec_mau_du_an_theo_the() from public, anon, authenticated;
-- tên bắt đầu "sinh_viec_mau_" để chạy SAU sinh_viec_mau (140; Postgres chạy trigger cùng sự kiện theo thứ tự tên)
create trigger sinh_viec_mau_du_an after insert or update of buoc_id, tiep_nhan_luc, ngay_giao on public.ban_ghi
  for each row execute function public.viec_mau_du_an_theo_the();
create trigger sinh_viec_mau_du_an after insert on public.ban_ghi_lien_ket
  for each row execute function public.viec_mau_du_an_theo_the();

-- Lưu / xoá mẫu: chỉ quản trị hệ sinh thái của công ty (như luu_viec_mau 140). p_id null = thêm.
create function public.luu_du_an_viec_mau(p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare d jsonb := coalesce(p_du_lieu, '{}'); v_ct uuid; v_hst uuid; v_id uuid; v_ten text := trim(d ->> 'tieu_de');
begin
  if p_id is null then v_ct := (d ->> 'cong_ty_id')::uuid; else select cong_ty_id into v_ct from public.du_an_viec_mau where id = p_id; end if;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = v_ct;
  if v_hst is null then raise exception 'Không có công ty / mẫu này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if coalesce(d ->> 'luong', '') not in ('hua', 'tien') then raise exception 'Chọn luồng Hứa hoặc Công nợ'; end if;
  if public.so_chang_truc(d ->> 'chang') is null then raise exception 'Chọn chặng'; end if;
  if v_ten is null or length(v_ten) not between 1 and 300 then raise exception 'Nhập tên việc (tối đa 300 ký tự)'; end if;
  if coalesce(d ->> 'vai', 'phu_trach') not in ('phu_trach', 'ke_toan') then raise exception 'Vai làm không hợp lệ'; end if;
  if p_id is null then
    insert into public.du_an_viec_mau (he_sinh_thai_id, cong_ty_id, phan_loai, luong, chang, tieu_de, mo_ta, han_ngay, vai, thu_tu)
    values (v_hst, v_ct, nullif(trim(d ->> 'phan_loai'), ''), d ->> 'luong', d ->> 'chang', v_ten, nullif(trim(d ->> 'mo_ta'), ''),
            coalesce((d ->> 'han_ngay')::int, 0), coalesce(d ->> 'vai', 'phu_trach'), coalesce((d ->> 'thu_tu')::int, 0))
    returning id into v_id;
  else
    update public.du_an_viec_mau set phan_loai = nullif(trim(d ->> 'phan_loai'), ''), luong = d ->> 'luong', chang = d ->> 'chang', tieu_de = v_ten,
      mo_ta = nullif(trim(d ->> 'mo_ta'), ''), han_ngay = coalesce((d ->> 'han_ngay')::int, 0), vai = coalesce(d ->> 'vai', 'phu_trach'),
      thu_tu = coalesce((d ->> 'thu_tu')::int, thu_tu)
    where id = p_id returning id into v_id;
  end if;
  return v_id;
end $$;
revoke execute on function public.luu_du_an_viec_mau(uuid, jsonb) from public, anon;
grant execute on function public.luu_du_an_viec_mau(uuid, jsonb) to authenticated;

-- Xoá mẫu: việc đã sinh giữ nguyên (du_an_mau_id về null; việc chờ chưa kích hoạt cũng giữ, không còn tự kích hoạt)
create function public.xoa_du_an_viec_mau(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.du_an_viec_mau where id = p_id;
  if v_hst is null then raise exception 'Không có mẫu này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  delete from public.du_an_viec_mau where id = p_id;
end $$;
revoke execute on function public.xoa_du_an_viec_mau(uuid) from public, anon;
grant execute on function public.xoa_du_an_viec_mau(uuid) to authenticated;

-- thân 621 + 649
create or replace function public.luoi_truc_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_ids uuid[]; v_duoc uuid[]; v_buoc uuid;
begin
  v_ids := p_deal || array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e);
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_ids) i where public.co_quyen_ban_ghi(i, 'xem');
  select buoc_id into v_buoc from public.ban_ghi where id = p_deal;
  return (
    with cot as (   -- mọi cột CRM của deal (mọi pipeline của module) kèm chặng theo luật "cột có cờ gần nhất phía trước"
      select c.id, c.pipeline_id, c.ma_chuan,
        (select g.chang_truc from public.module_buoc g where g.pipeline_id = c.pipeline_id and g.chang_truc is not null
           and g.dang_hoat_dong and g.thu_tu <= c.thu_tu order by g.thu_tu desc limit 1) as chang
      from public.module_buoc c where c.module_id = (select module_id from public.ban_ghi where id = p_deal))
    select jsonb_build_object(
      'chang_deal', case when p_deal = any (v_duoc) then (select cot.chang from cot where cot.id = v_buoc) end,
      'viec', (select coalesce(jsonb_object_agg(x.id, jsonb_build_object('chang', x.chang, 'luong', x.luong) || case when x.cho then '{"cho": true}'::jsonb else '{}'::jsonb end), '{}') from (
          select vi.id,
            -- 649: việc sinh từ bộ mẫu dự án mang sẵn luồng / chặng; cho = còn chờ dự án tới chặng
            case when vi.luong is not null then vi.luong when vi.ps_vai = 'ke_toan' or vi.viec_he_thong is not null then 'tien' when m.ma = 'crm' then 'hua' else 'lam' end as luong,
            vi.cho_giai_doan as cho,
            case when vi.chang_truc is not null then vi.chang_truc when vi.viec_he_thong = 'kt_coc' then 'coc' when vi.viec_he_thong = 'kt_hd_cuoi' then 'cho_thu_tien'
              when m.ma = 'san_xuat' then 'san_xuat' when m.ma = 'ldvc' then 'dang_lap'
              else (select cot.chang from cot join public.module_buoc cur on cur.id = b.buoc_id
                    where cot.pipeline_id = cur.pipeline_id and cot.ma_chuan = vi.ma_chuan limit 1) end as chang
          from public.ban_ghi_viec vi join public.ban_ghi b on b.id = vi.ban_ghi_id join public.module m on m.id = b.module_id
          where vi.ban_ghi_id = any (v_duoc)) x),
      'vat_tu', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'so_luong', y.so_luong, 'don_vi', y.don_vi,
            'trang_thai', y.trang_thai, 'the', y.ban_ghi_id, 'chang', case when y.ban_ghi_id = p_deal then 'chot_ban_ve' else 'san_xuat' end,
            've_ngay', (select d.ngay_hen_giao from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id
                        where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' order by d.ngay_hen_giao desc nulls last limit 1),
            'can_ngay', coalesce(y.can_ngay, b.ngay_xong_kh, b.ngay_lap),
            'can_theo', case when y.can_ngay is not null then 'yeu_cau' when b.ngay_xong_kh is not null then 'xuong_xong' when b.ngay_lap is not null then 'ngay_lap' end)
            order by y.tao_luc), '[]')
          from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id where y.ban_ghi_id = any (v_duoc) and y.trang_thai <> 'huy')));
end $function$;

insert into public.schema_migrations (ten) values ('649_bo_mau_du_an');
commit;
