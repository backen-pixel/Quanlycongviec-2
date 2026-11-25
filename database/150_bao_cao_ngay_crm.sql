-- 150: BÁO CÁO NGÀY CRM (kế hoạch CRM đầy đủ #12, chuyển từ CrmDailyReport / CrmDailyWorkHistory của QLCV1) — MỞ RỘNG báo cáo ngày 027.
--   · "Số liệu CRM hôm nay" trên phiếu của nhân viên CRM (người có mẫu báo cáo gắn module CRM, hoặc đang phụ trách thẻ CRM):
--       lead mới về tay, thẻ đã chuyển giai đoạn, chuyển Deal, chốt (sang Khách), việc đã xong / đang quá hạn, hội thoại khách đã trả lời,
--       kèm danh sách thẻ đã đụng tới trong ngày. Chưa nộp = TẠM TÍNH lúc xem; NỘP (và nộp lại) thì chốt vào bcn.crm.
--   · Quản lý: ma trận người × ngày (đã nộp chưa + số chính) và dòng thời gian việc trong ngày của một người (nhat_ky + bình luận + việc + tin).
--   · CRM = module có giai đoạn chia pipeline (module_buoc.nhom, 056). Quyền: phạm vi "bao_cao_ngay.xem" của 027 (bcn_xem_duoc).
--   Hàm bcn_json, bcn_luu dựng lại từ thân hiện tại trên DB (giống 027) + phần CRM. Hoàn tác: 150_bao_cao_ngay_crm_rollback.sql.
begin;

alter table public.bcn add column crm jsonb;

-- việc xong trong ngày / tin đã gửi của một người
create index ban_ghi_viec_nguoi_xong_idx on public.ban_ghi_viec (nguoi_lam_id, xong_luc);
create index kh_tin_nhan_nguoi_gui_idx on public.kh_tin_nhan (nguoi_gui, luc) where chieu = 'ra';

-- ═════════════ 1. Hàm phụ ═════════════
create function public.bcn_crm_module(p_cong_ty uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.id from public.module m join public.cong_ty c on c.he_sinh_thai_id = m.he_sinh_thai_id
  where c.id = p_cong_ty and exists (select 1 from public.module_buoc b where b.module_id = m.id and b.nhom is not null)
$$;

-- Người làm CRM ở công ty: mẫu báo cáo hiện tại có dòng gắn module CRM, hoặc đang / từng phụ trách thẻ CRM
create function public.bcn_la_crm(p_nv uuid, p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ban_ghi b where b.phu_trach_id = p_nv and b.cong_ty_id = p_cong_ty
                   and b.module_id in (select public.bcn_crm_module(p_cong_ty)))
      or exists (select 1 from public.bcn_muc i where i.mau_id = public.bcn_mau_cua(p_nv, p_cong_ty, public.bcn_hom_nay())
                   and i.module_id in (select public.bcn_crm_module(p_cong_ty)))
$$;

-- Số liệu CRM của một người trong một ngày, tính tới p_den (không quá hết ngày). null = không phải người làm CRM và không đụng thẻ CRM nào.
create function public.bcn_crm_so(p_nv uuid, p_cong_ty uuid, p_ngay date, p_den timestamptz, p_ds boolean default true) returns jsonb
language sql stable security definer set search_path = '' as $$
  with md as (select public.bcn_crm_module(p_cong_ty) id),
  tg as (select public.bcn_dau_ngay(p_ngay) tu, least(p_den, public.bcn_dau_ngay(p_ngay + 1) - interval '1 microsecond') den, -- tới hết ngày, tính cả mốc p_den
                (select auth_user_id from public.nhan_vien where id = p_nv) uid),
  k as ( -- thao tác của chính người này trên thẻ CRM
    select k.ban_ghi_id::uuid bg, k.hanh_dong, k.truoc, k.sau, k.luc from public.nhat_ky k, tg
    where k.nguoi = tg.uid and k.bang = 'ban_ghi' and k.hanh_dong in ('INSERT', 'UPDATE') and k.cong_ty_id = p_cong_ty
      and k.luc >= tg.tu and k.luc <= tg.den and (k.sau ->> 'module_id')::uuid in (select id from md)),
  nhan as ( -- lead về tay người này (ai tạo / giao cũng được) khi thẻ đang ở pipeline Lead
    select distinct k.ban_ghi_id from public.nhat_ky k, tg
    where k.bang = 'ban_ghi' and k.hanh_dong in ('INSERT', 'UPDATE') and k.cong_ty_id = p_cong_ty and k.luc >= tg.tu and k.luc <= tg.den
      and k.sau ->> 'phu_trach_id' = p_nv::text and (k.truoc ->> 'phu_trach_id') is distinct from p_nv::text
      and (k.sau ->> 'module_id')::uuid in (select id from md)
      and exists (select 1 from public.module_buoc b where b.id = (k.sau ->> 'buoc_id')::uuid and b.nhom = 'lead')),
  viec as (
    select v.ban_ghi_id bg, v.han, v.xong_luc from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
    where v.nguoi_lam_id = p_nv and b.cong_ty_id = p_cong_ty and b.module_id in (select id from md)),
  tin as (
    select t.hoi_thoai_id, t.ban_ghi_id bg, t.luc from public.kh_tin_nhan t join public.kh_hoi_thoai h on h.id = t.hoi_thoai_id, tg
    where t.nguoi_gui = p_nv and t.chieu = 'ra' and t.luc >= tg.tu and t.luc <= tg.den and h.cong_ty_id = p_cong_ty),
  bl as (
    select bl.ban_ghi_id bg, bl.tao_luc luc from public.ban_ghi_binh_luan bl join public.ban_ghi b on b.id = bl.ban_ghi_id, tg
    where bl.nguoi_id = p_nv and bl.tao_luc >= tg.tu and bl.tao_luc <= tg.den and b.cong_ty_id = p_cong_ty and b.module_id in (select id from md)),
  dung as (
    select x.bg, count(*) n, max(x.luc) cuoi from (
      select bg, luc from k union all select bg, luc from bl
      union all select bg, xong_luc from viec, tg where xong_luc >= tg.tu and xong_luc <= tg.den
      union all select tin.bg, tin.luc from tin join public.ban_ghi b on b.id = tin.bg where b.module_id in (select id from md)) x
    group by x.bg)
  select case when not public.bcn_la_crm(p_nv, p_cong_ty) and not exists (select 1 from dung) and not exists (select 1 from nhan) then null
  else jsonb_build_object(
    'lead_moi', (select count(*) from nhan),
    'chuyen_giai_doan', (select count(distinct bg) from k where hanh_dong = 'UPDATE' and (sau ->> 'buoc_id') is distinct from (truoc ->> 'buoc_id')),
    'chuyen_deal', (select count(distinct bg) from k where sau ->> 'chuyen_deal_luc' is not null and (truoc ->> 'chuyen_deal_luc') is null),
    'chot', (select count(distinct bg) from k where sau ->> 'chuyen_khach_luc' is not null and (truoc ->> 'chuyen_khach_luc') is null),
    'viec_xong', (select count(*) from viec, tg where xong_luc >= tg.tu and xong_luc <= tg.den),
    'viec_qua_han', (select count(*) from viec, tg where han < p_ngay and (xong_luc is null or xong_luc > tg.den)),
    'tin_tra_loi', (select count(distinct hoi_thoai_id) from tin),
    'so_the', (select count(*) from dung),
    'tinh_den', (select den from tg),
    'the', case when p_ds then (
      select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module_ma', m.ma,
          'giai_doan', mb.ten, 'nhom', mb.nhom, 'so_thao_tac', d.n, 'cuoi', d.cuoi) order by d.cuoi desc), '[]')
      from (select * from dung order by cuoi desc limit 100) d join public.ban_ghi b on b.id = d.bg
      join public.module m on m.id = b.module_id left join public.module_buoc mb on mb.id = b.buoc_id) end)
  end
$$;

-- ═════════════ 2. Phiếu: hiện số CRM (tạm tính / đã chốt), chốt khi nộp ═════════════
create or replace function public.bcn_json(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  with r as (select * from public.bcn where id = p_id),
  m as (select * from public.bcn_mau where id = (select mau_id from r)),
  den as (select least(now(), public.bcn_dau_ngay(r.ngay) + coalesce((select gio_ket_qua from m), time '16:45')) t from r)
  select to_jsonb(r) - 'he_sinh_thai_id' || jsonb_build_object(
    'ho_ten', (select ho_ten from public.nhan_vien where id = r.nhan_vien_id),
    'nhan_xet_boi_ten', (select ho_ten from public.nhan_vien where id = r.nhan_xet_boi),
    'mau', (select jsonb_build_object('id', m.id, 'ten', m.ten, 'gio_ke_hoach', m.gio_ke_hoach, 'gio_ket_qua', m.gio_ket_qua) from m),
    'sua_duoc', r.ngay >= public.bcn_hom_nay() - 1,
    'crm', coalesce(r.crm || '{"tam_tinh": false}', public.bcn_crm_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, now()) || '{"tam_tinh": true}'),
    'dong', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', d.id, 'phan', d.phan, 'nhan', d.nhan, 'rieng', d.muc_id is null,
        'module', (select ten from public.module where id = d.module_id), 'giai_doan', (select ten from public.module_buoc where id = d.buoc_id),
        'kieu_ket_qua', d.kieu_ket_qua, 'tu_dong_kh', d.module_id is not null, 'tu_dong_kq', d.kieu_ket_qua is not null,
        'ke_hoach', case when d.module_id is not null and r.kh_chot_luc is null
                         then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ke_hoach', d.module_id, d.buoc_id, null, now()) else d.ke_hoach end,
        'ket_qua', case when d.kieu_ket_qua is not null and r.kq_chot_luc is null
                        then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ket_qua', d.module_id, d.buoc_id, d.kieu_ket_qua, (select t from den)) else d.ket_qua end,
        'tam_tinh_kh', d.module_id is not null and r.kh_chot_luc is null,
        'tam_tinh_kq', d.kieu_ket_qua is not null and r.kq_chot_luc is null,
        'ke_hoach_ghi_chu', d.ke_hoach_ghi_chu, 'ket_qua_ghi_chu', d.ket_qua_ghi_chu)
      order by array_position(array['cong_viec', 'mai_dao', 'de_xuat'], d.phan), d.muc_id is null, d.thu_tu, d.nhan), '[]')
      from public.bcn_dong d where d.bcn_id = r.id))
  from r
$$;

create or replace function public.bcn_luu(p_id uuid, p_dong jsonb, p_ghi_chu text default null, p_nop boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.bcn; d jsonb; l public.bcn_dong; v_so numeric;
begin
  select * into r from public.bcn where id = p_id for update;
  if not found or r.nhan_vien_id is distinct from public.toi() then raise exception 'Không phải phiếu của bạn' using errcode = '42501'; end if;
  if r.ngay < public.bcn_hom_nay() - 1 then raise exception 'Phiếu ngày % đã khoá (chỉ sửa được hôm nay và hôm qua)', to_char(r.ngay, 'DD/MM/YYYY'); end if;
  for d in select x from jsonb_array_elements(coalesce(p_dong, '[]')) x loop
    if d ? 'id' then
      select * into l from public.bcn_dong where id = (d ->> 'id')::uuid and bcn_id = p_id;
      if not found then raise exception 'Dòng không thuộc phiếu này'; end if;
      if coalesce((d ->> 'xoa')::boolean, false) then
        if l.muc_id is not null then raise exception 'Chỉ xoá được dòng bạn tự thêm'; end if;
        delete from public.bcn_dong where id = l.id;
        continue;
      end if;
      if d ? 'ke_hoach' and l.module_id is not null then raise exception 'Kế hoạch "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      if d ? 'ket_qua' and l.kieu_ket_qua is not null then raise exception 'Kết quả "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      update public.bcn_dong set
        ke_hoach = case when d ? 'ke_hoach' then nullif(d ->> 'ke_hoach', '')::numeric else ke_hoach end,
        ket_qua = case when d ? 'ket_qua' then nullif(d ->> 'ket_qua', '')::numeric else ket_qua end,
        ke_hoach_ghi_chu = case when d ? 'ke_hoach_ghi_chu' then nullif(trim(d ->> 'ke_hoach_ghi_chu'), '') else ke_hoach_ghi_chu end,
        ket_qua_ghi_chu = case when d ? 'ket_qua_ghi_chu' then nullif(trim(d ->> 'ket_qua_ghi_chu'), '') else ket_qua_ghi_chu end,
        nhan = case when d ? 'nhan' and l.muc_id is null then trim(d ->> 'nhan') else nhan end
      where id = l.id;
    else
      if (select count(*) from public.bcn_dong where bcn_id = p_id and muc_id is null) >= 20 then raise exception 'Tối đa 20 dòng tự thêm'; end if;
      insert into public.bcn_dong (bcn_id, phan, nhan, thu_tu, ke_hoach, ket_qua, ke_hoach_ghi_chu, ket_qua_ghi_chu)
      values (p_id, d ->> 'phan', trim(d ->> 'nhan'), 1000, nullif(d ->> 'ke_hoach', '')::numeric, nullif(d ->> 'ket_qua', '')::numeric,
              nullif(trim(d ->> 'ke_hoach_ghi_chu'), ''), nullif(trim(d ->> 'ket_qua_ghi_chu'), ''));
    end if;
  end loop;
  update public.bcn set ghi_chu = coalesce(nullif(trim(p_ghi_chu), ''), case when p_ghi_chu is null then ghi_chu end),
    trang_thai = case when p_nop then 'da_nop' else trang_thai end,
    nop_luc = case when p_nop then coalesce(nop_luc, now()) else nop_luc end,
    crm = case when p_nop then public.bcn_crm_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, now()) else crm end -- 150: chốt số CRM lúc nộp
  where id = p_id;
  return public.bcn_json(p_id);
end $$;

-- ═════════════ 3. Quản lý: ma trận người × ngày, dòng thời gian trong ngày ═════════════
create function public.bcn_crm_ma_tran(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_den date := least(p_den, public.bcn_hom_nay());
begin
  if public.toi() is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 30 then raise exception 'Khoảng ngày từ 1 tới 31 ngày'; end if;
  return (with nguoi as (
      select distinct on (tv.nhan_vien_id) tv.nhan_vien_id nv, tv.phong_ban_id
      from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
      where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_den and (tv.den_ngay is null or tv.den_ngay >= p_tu) and n.trang_thai <> 'nghi_viec'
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

-- Việc trong ngày của một người: thao tác trên thẻ (nhật ký), bình luận, việc giao / xong, tin đã gửi khách (không kèm nội dung tin).
create function public.bcn_crm_lich_su(p_cong_ty uuid, p_nv uuid, p_ngay date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_uid uuid; v_tu timestamptz := public.bcn_dau_ngay(p_ngay); v_den timestamptz := public.bcn_dau_ngay(p_ngay + 1);
begin
  if public.toi() is null or p_cong_ty not in (select public.cong_ty_cua_toi()) or not public.bcn_xem_duoc(p_nv, p_cong_ty) then
    raise exception 'Không có quyền xem việc của người này' using errcode = '42501';
  end if;
  select auth_user_id into v_uid from public.nhan_vien where id = p_nv;
  return (with su as (
      select k.luc, case when k.hanh_dong = 'INSERT' then 'tao' when k.hanh_dong = 'DELETE' then 'xoa'
                         when (k.sau ->> 'buoc_id') is distinct from (k.truoc ->> 'buoc_id') then 'chuyen'
                         when (k.sau ->> 'phu_trach_id') is distinct from (k.truoc ->> 'phu_trach_id') then 'giao' else 'sua' end loai,
        k.ban_ghi_id::uuid bg, coalesce(k.sau, k.truoc) dong,
        jsonb_build_object(
          'tu', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
          'den', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
          'phu_trach', (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid),
          'truong', case when k.hanh_dong = 'UPDATE' then (select coalesce(jsonb_agg(e.key), '[]') from jsonb_each(k.sau) e
                      where e.value is distinct from k.truoc -> e.key and e.key not in ('cap_nhat_luc')) end) ct
      from public.nhat_ky k
      where k.nguoi = v_uid and k.bang = 'ban_ghi' and k.hanh_dong in ('INSERT', 'UPDATE', 'DELETE') and k.cong_ty_id = p_cong_ty
        and k.luc >= v_tu and k.luc < v_den
      union all
      select bl.tao_luc, 'binh_luan', bl.ban_ghi_id, null, jsonb_build_object('noi_dung', left(bl.noi_dung, 300))
      from public.ban_ghi_binh_luan bl join public.ban_ghi b on b.id = bl.ban_ghi_id
      where bl.nguoi_id = p_nv and b.cong_ty_id = p_cong_ty and bl.tao_luc >= v_tu and bl.tao_luc < v_den
      union all
      select v.xong_luc, 'viec_xong', v.ban_ghi_id, null, jsonb_build_object('viec', v.tieu_de)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.nguoi_lam_id = p_nv and b.cong_ty_id = p_cong_ty and v.xong_luc >= v_tu and v.xong_luc < v_den
      union all
      select v.tao_luc, 'viec_giao', v.ban_ghi_id, null, jsonb_build_object('viec', v.tieu_de, 'nguoi_lam', (select ho_ten from public.nhan_vien where id = v.nguoi_lam_id))
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.tao_boi = p_nv and b.cong_ty_id = p_cong_ty and v.tao_luc >= v_tu and v.tao_luc < v_den
      union all
      select t.luc, 'tin_ra', t.ban_ghi_id, null, '{}'::jsonb
      from public.kh_tin_nhan t join public.kh_hoi_thoai h on h.id = t.hoi_thoai_id
      where t.nguoi_gui = p_nv and t.chieu = 'ra' and h.cong_ty_id = p_cong_ty and t.luc >= v_tu and t.luc < v_den
    )
    select jsonb_build_object('nhan_vien_id', p_nv, 'ho_ten', (select ho_ten from public.nhan_vien where id = p_nv), 'ngay', p_ngay,
      'bcn_id', (select id from public.bcn where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and ngay = p_ngay),
      'su_kien', coalesce(jsonb_agg(jsonb_build_object('luc', s.luc, 'loai', s.loai, 'ct', s.ct, 'ban_ghi_id', s.bg, 'con', b.id is not null,
          'so', coalesce(b.so, (s.dong ->> 'so')::int), 'tieu_de', coalesce(b.tieu_de, s.dong ->> 'tieu_de'), 'module', m.ten, 'module_ma', m.ma)
        order by s.luc), '[]'))
    from (select * from su order by luc limit 500) s
    left join public.ban_ghi b on b.id = s.bg
    left join public.module m on m.id = coalesce(b.module_id, (s.dong ->> 'module_id')::uuid));
end $$;

-- ═════════════ 4. Quyền gọi ═════════════
revoke execute on function public.bcn_crm_module(uuid), public.bcn_la_crm(uuid, uuid),
  public.bcn_crm_so(uuid, uuid, date, timestamptz, boolean) from public, anon, authenticated;
revoke execute on function public.bcn_crm_ma_tran(uuid, date, date), public.bcn_crm_lich_su(uuid, uuid, date) from public, anon;
grant execute on function public.bcn_crm_ma_tran(uuid, date, date), public.bcn_crm_lich_su(uuid, uuid, date) to authenticated;

insert into public.schema_migrations (ten) values ('150_bao_cao_ngay_crm');

commit;
