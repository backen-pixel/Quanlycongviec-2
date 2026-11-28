-- 267: BÁO CÁO NGÀY — nhắc chưa nộp, chốt số CRM cuối ngày, tuần của tôi (docs/20 đợt B1). Mở rộng 027 + 150.
--   · bcn_nhac_chua_nop(): 15 phút sau giờ chốt kết quả của mẫu, người phải báo cáo hôm nay mà chưa nộp nhận một thông báo chuông
--     (mỗi mẫu mỗi ngày một lần — khoá bằng bcn_chot phan = 'nhac').
--   · bcn_chot_crm_cuoi_ngay(): ngày đã qua (7 ngày gần nhất chưa chốt) → ghi bcn.crm cho mọi người làm CRM của công ty
--     (tạo phiếu nếu chưa có) để ma trận chỉ còn tính sống hôm nay. Nộp lại vẫn chốt lại như 150. Khoá: bảng bcn_chot_crm.
--   · bcn_crm_ma_tran thêm p_nv: chỉ một người (chính mình, hoặc người trong phạm vi xem) — khối "7 ngày qua" trên phiếu của tôi.
--   Hai hàm nhắc / chốt chỉ backend (khoá service) gọi mỗi lượt thợ chạy nền. Hoàn tác: 267_bao_cao_ngay_nhac_chot_rollback.sql.
begin;

alter table public.bcn_chot drop constraint bcn_chot_phan_check;
alter table public.bcn_chot add constraint bcn_chot_phan_check check (phan in ('ke_hoach', 'ket_qua', 'nhac'));

-- Mỗi (công ty, ngày) chốt số CRM một lần
create table public.bcn_chot_crm (
  cong_ty_id uuid not null references public.cong_ty(id) on delete cascade,
  ngay date not null,
  luc timestamptz not null default now(),
  so_phieu int,
  primary key (cong_ty_id, ngay)
);
alter table public.bcn_chot_crm enable row level security;
revoke all on public.bcn_chot_crm from anon, authenticated;

-- ═════════════ 1. Nhắc chưa nộp ═════════════
create function public.bcn_nhac_chua_nop() returns int
language plpgsql security definer set search_path = '' as $$
declare m public.bcn_mau; v_ngay date := public.bcn_hom_nay();
  v_gio time := (now() at time zone 'Asia/Ho_Chi_Minh')::time; v_nv uuid; v_so int; v_tong int := 0;
begin
  for m in select * from public.bcn_mau where dang_dung loop
    -- shortcut: giờ chốt sau 23:45 thì cộng 15 phút quay về đầu ngày và nhắc ngay; mẫu thực tế chốt buổi chiều
    continue when v_gio < m.gio_ket_qua + interval '15 minutes';
    insert into public.bcn_chot (mau_id, ngay, phan) values (m.id, v_ngay, 'nhac') on conflict do nothing;
    continue when not found;
    v_so := 0;
    for v_nv in select distinct tv.nhan_vien_id from public.thanh_vien tv
                where tv.cong_ty_id = m.cong_ty_id and tv.vai_tro = any (m.vai_tro)
                  and tv.tu_ngay <= v_ngay and (tv.den_ngay is null or tv.den_ngay >= v_ngay) loop
      continue when public.bcn_mau_cua(v_nv, m.cong_ty_id, v_ngay) is distinct from m.id
                 or not public.bcn_phai_bao_cao(v_nv, m.cong_ty_id, v_ngay)
                 or exists (select 1 from public.bcn where nhan_vien_id = v_nv and cong_ty_id = m.cong_ty_id and ngay = v_ngay and trang_thai = 'da_nop');
      perform public.gui_thong_bao(m.he_sinh_thai_id, v_nv,
        'Bạn chưa nộp báo cáo ngày ' || to_char(v_ngay, 'DD/MM/YYYY') || ' — mở Báo cáo hằng ngày để nộp (còn sửa được tới hết ngày mai).', null);
      v_so := v_so + 1;
    end loop;
    update public.bcn_chot set so_phieu = v_so where mau_id = m.id and ngay = v_ngay and phan = 'nhac';
    v_tong := v_tong + v_so;
  end loop;
  return v_tong;
end $$;

-- ═════════════ 2. Chốt số CRM cuối ngày ═════════════
create function public.bcn_chot_crm_cuoi_ngay() returns int
language plpgsql security definer set search_path = '' as $$
declare c record; v_ngay date; v_nv uuid; v_id uuid; v_so int; v_tong int := 0;
begin
  for c in select ct.id from public.cong_ty ct where exists (select 1 from public.bcn_crm_module(ct.id)) loop
    for v_ngay in select d::date from generate_series(public.bcn_hom_nay() - 7, public.bcn_hom_nay() - 1, interval '1 day') d
                  where not exists (select 1 from public.bcn_chot_crm x where x.cong_ty_id = c.id and x.ngay = d::date) loop
      insert into public.bcn_chot_crm (cong_ty_id, ngay) values (c.id, v_ngay) on conflict do nothing;
      continue when not found;
      v_so := 0;
      for v_nv in select distinct tv.nhan_vien_id from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
                  where tv.cong_ty_id = c.id and tv.tu_ngay <= v_ngay and (tv.den_ngay is null or tv.den_ngay >= v_ngay)
                    and n.trang_thai <> 'nghi_viec' and public.bcn_la_crm(tv.nhan_vien_id, c.id) loop
        v_id := public.bcn_lay(v_nv, c.id, v_ngay, public.bcn_mau_cua(v_nv, c.id, v_ngay));
        update public.bcn set crm = public.bcn_crm_so(v_nv, c.id, v_ngay, public.bcn_dau_ngay(v_ngay + 1)) where id = v_id and crm is null;
        if found then v_so := v_so + 1; end if;
      end loop;
      update public.bcn_chot_crm set so_phieu = v_so where cong_ty_id = c.id and ngay = v_ngay;
      v_tong := v_tong + v_so;
    end loop;
  end loop;
  return v_tong;
end $$;

-- ═════════════ 3. Ma trận: thêm p_nv (một người) ═════════════
drop function public.bcn_crm_ma_tran(uuid, date, date);
create function public.bcn_crm_ma_tran(p_cong_ty uuid, p_tu date, p_den date, p_nv uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_den date := least(p_den, public.bcn_hom_nay());
begin
  if public.toi() is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if p_nv is not null and not public.bcn_xem_duoc(p_nv, p_cong_ty) then
    raise exception 'Không có quyền xem báo cáo của người này' using errcode = '42501';
  end if;
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 30 then raise exception 'Khoảng ngày từ 1 tới 31 ngày'; end if;
  return (with nguoi as (
      select distinct on (tv.nhan_vien_id) tv.nhan_vien_id nv, tv.phong_ban_id
      from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
      where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_den and (tv.den_ngay is null or tv.den_ngay >= p_tu) and n.trang_thai <> 'nghi_viec'
        and (p_nv is null or tv.nhan_vien_id = p_nv)
      order by tv.nhan_vien_id, tv.tu_ngay desc
    ), ds as (select g.* from nguoi g where public.bcn_xem_duoc(g.nv, p_cong_ty) and public.bcn_la_crm(g.nv, p_cong_ty))
    select coalesce(jsonb_agg(jsonb_build_object('nhan_vien_id', ds.nv, 'ho_ten', n.ho_ten, 'phong_ban', pb.ten,
        'ngay', (select coalesce(jsonb_agg(jsonb_build_object('ngay', x.d, 'bcn_id', b.id, 'trang_thai', coalesce(b.trang_thai, 'chua_co'),
                   'nop_luc', b.nop_luc, 'phai_bao_cao', public.bcn_phai_bao_cao(ds.nv, p_cong_ty, x.d), 'tam_tinh', b.crm is null,
                   'so', coalesce(b.crm, public.bcn_crm_so(ds.nv, p_cong_ty, x.d, now(), false)) - 'the') order by x.d), '[]')
                 from generate_series(p_tu, v_den, interval '1 day') g(t) cross join lateral (select g.t::date d) x
                 left join public.bcn b on b.nhan_vien_id = ds.nv and b.cong_ty_id = p_cong_ty and b.ngay = x.d))
      order by pb.ten nulls last, n.ho_ten), '[]')
    from ds join public.nhan_vien n on n.id = ds.nv left join public.phong_ban pb on pb.id = ds.phong_ban_id);
end $$;

-- ═════════════ 4. Quyền gọi ═════════════
revoke execute on function public.bcn_nhac_chua_nop(), public.bcn_chot_crm_cuoi_ngay() from public, anon, authenticated;
grant execute on function public.bcn_nhac_chua_nop(), public.bcn_chot_crm_cuoi_ngay() to service_role;
revoke execute on function public.bcn_crm_ma_tran(uuid, date, date, uuid) from public, anon;
grant execute on function public.bcn_crm_ma_tran(uuid, date, date, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('267_bao_cao_ngay_nhac_chot');

commit;
