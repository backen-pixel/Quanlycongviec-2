-- 257: TRANG SỰ KIỆN NHƯ QLCV1 (/crm/events) — phần dữ liệu còn thiếu so với 256.
--   1. su_kien_phan_hoi: người tham gia (ban_ghi_nguoi) / người phụ trách sự kiện Xác nhận / Từ chối (QLCV1 crm_event_participants.status).
--      phan_hoi_su_kien(thẻ, 'xac_nhan' | 'tu_choi' | null = bỏ): chỉ thẻ module Sự kiện, người xem được thẻ và là phụ trách / thành viên;
--      báo người tạo sự kiện (nếu khác mình). Bảng không mở cho authenticated — đọc / ghi qua hàm.
--   2. Trường "Giờ kết thúc" (chữ) cho module Sự kiện chưa có (QLCV1 end_time) + mẫu module (HST mới).
--   3. lich_su_kien: thêm người tạo, giờ tạo, ghi chú (mo_ta), lý do kết thúc (lý do huỷ), giờ kết thúc, quyền sửa, số bình luận (không tính
--      bình luận riêng), người tham gia + phản hồi, phản hồi của tôi / tôi có trong sự kiện; khoảng ngày tối đa 800 ngày (bộ lọc "Tất cả").
--   Hoàn tác: 257_su_kien_nhu_qlcv1_rollback.sql.
begin;

create table public.su_kien_phan_hoi (
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id) on delete cascade,
  trang_thai text not null check (trang_thai in ('xac_nhan', 'tu_choi')),
  luc timestamptz not null default now(),
  primary key (ban_ghi_id, nhan_vien_id)
);
alter table public.su_kien_phan_hoi enable row level security;
revoke all on public.su_kien_phan_hoi from anon, authenticated;

create function public.phan_hoi_su_kien(p_id uuid, p_trang_thai text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); b public.ban_ghi; v_ten text;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_trang_thai is not null and p_trang_thai not in ('xac_nhan', 'tu_choi') then raise exception 'Phản hồi không hợp lệ'; end if;
  select * into b from public.ban_ghi where id = p_id and da_xoa_luc is null;
  if not found or (select ma from public.module where id = b.module_id) <> 'su_kien' then raise exception 'Không có sự kiện này'; end if;
  if not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem sự kiện này' using errcode = '42501'; end if;
  if b.phu_trach_id is distinct from v_toi and not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = v_toi) then
    raise exception 'Bạn không có trong sự kiện này';
  end if;
  if p_trang_thai is null then
    delete from public.su_kien_phan_hoi where ban_ghi_id = p_id and nhan_vien_id = v_toi;
    return;
  end if;
  insert into public.su_kien_phan_hoi (ban_ghi_id, nhan_vien_id, trang_thai) values (p_id, v_toi, p_trang_thai)
  on conflict (ban_ghi_id, nhan_vien_id) do update set trang_thai = excluded.trang_thai, luc = now();
  if b.nguoi_tao is not null and b.nguoi_tao <> v_toi then
    select ho_ten into v_ten from public.nhan_vien where id = v_toi;
    perform public.gui_thong_bao(b.he_sinh_thai_id, b.nguoi_tao,
      v_ten || case p_trang_thai when 'xac_nhan' then ' đã xác nhận' else ' đã từ chối' end || ' sự kiện ' || public.nhan_ban_ghi(b), b.id);
  end if;
end $$;
revoke all on function public.phan_hoi_su_kien(uuid, text) from public, anon;
grant execute on function public.phan_hoi_su_kien(uuid, text) to authenticated;

-- ── 2. Trường Giờ kết thúc ──
insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, thu_tu)
select m.id, m.he_sinh_thai_id, 'Giờ kết thúc', 'chu', '[]',
       coalesce((select max(t.thu_tu) from public.module_truong t where t.module_id = m.id), 0) + 1
from public.module m
where m.ma = 'su_kien' and not exists (select 1 from public.module_truong t where t.module_id = m.id and t.ten ilike 'giờ kết thúc%');
update public.module_mau set truong = truong || '[{"ten": "Giờ kết thúc", "kieu": "chu"}]'::jsonb
where ma = 'su_kien' and not truong @> '[{"ten": "Giờ kết thúc"}]'::jsonb;

-- ── 3. lich_su_kien đủ trường như thẻ sự kiện QLCV1 ──
create or replace function public.lich_su_kien(p_cong_ty uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_m uuid; v_loai uuid; v_gio uuid; v_gio_kt uuid; v_dd uuid; v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_tu is null or p_den is null or p_den < p_tu then raise exception 'Khoảng ngày không hợp lệ'; end if;
  if p_den - p_tu > 800 then raise exception 'Khoảng ngày tối đa 800 ngày'; end if;
  select m.id into v_m from public.module m join public.cong_ty c on c.he_sinh_thai_id = m.he_sinh_thai_id and c.id = p_cong_ty where m.ma = 'su_kien';
  if v_m is null then return '[]'; end if;
  select id into v_loai from public.module_truong where module_id = v_m and kieu = 'chon_mot' order by thu_tu limit 1;
  select id into v_gio from public.module_truong where module_id = v_m and ten ilike 'giờ%' and ten not ilike 'giờ kết thúc%' order by thu_tu limit 1;
  select id into v_gio_kt from public.module_truong where module_id = v_m and ten ilike 'giờ kết thúc%' order by thu_tu limit 1;
  select id into v_dd from public.module_truong where module_id = v_m and ten ilike 'địa điểm%' order by thu_tu limit 1;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de, 'ngay', s.han_chot, 'mo_ta', s.mo_ta, 'ly_do', s.ly_do_ket_thuc,
      'gio', coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')),
      'gio_ket_thuc', nullif(s.truong ->> v_gio_kt::text, ''),
      'loai', s.truong ->> v_loai::text, 'dia_diem', s.truong ->> v_dd::text,
      'buoc_id', s.buoc_id, 'buoc', mb.ten, 'buoc_loai', mb.loai, 'phu_trach_id', s.phu_trach_id, 'phu_trach', pt.ho_ten,
      'nguoi_tao_id', s.nguoi_tao, 'nguoi_tao', (select n.ho_ten from public.nhan_vien n where n.id = s.nguoi_tao), 'tao_luc', s.tao_luc,
      'duoc_sua', public.co_quyen_ban_ghi(s.id, 'sua'),
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = s.id and not coalesce(bl.rieng, false)),
      'tham_gia', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', x.ho_ten, 'phan_hoi', ph.trang_thai) order by x.ho_ten), '[]')
                   from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id
                   left join public.su_kien_phan_hoi ph on ph.ban_ghi_id = s.id and ph.nhan_vien_id = n.nhan_vien_id
                   where n.ban_ghi_id = s.id and n.nhan_vien_id is distinct from s.phu_trach_id),
      'phu_trach_phan_hoi', (select ph.trang_thai from public.su_kien_phan_hoi ph where ph.ban_ghi_id = s.id and ph.nhan_vien_id = s.phu_trach_id),
      'toi_trong', s.phu_trach_id = v_toi or exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = s.id and n.nhan_vien_id = v_toi),
      'toi_phan_hoi', (select ph.trang_thai from public.su_kien_phan_hoi ph where ph.ban_ghi_id = s.id and ph.nhan_vien_id = v_toi),
      'goc', case when g.id is not null then jsonb_build_object('id', g.id, 'so', g.so, 'tieu_de', g.tieu_de, 'module', gm.ma, 'module_ten', gm.ten,
        'sale', (select n.ho_ten from public.nhan_vien n where n.id = g.phu_trach_id)) end,
      'khach', case when kh.id is not null then jsonb_build_object('ten', kh.ten, 'sdt', kh.sdt, 'dia_chi', kh.dia_chi) end)
      order by s.han_chot, coalesce(nullif(s.truong ->> v_gio::text, ''), to_char(s.han_gio, 'HH24:MI')) nulls last, s.so), '[]')
    from (select * from public.ban_ghi x where x.module_id = v_m and x.cong_ty_id = p_cong_ty and x.da_xoa_luc is null
            and x.han_chot between p_tu and p_den and public.co_quyen_ban_ghi(x.id, 'xem')
          order by x.han_chot limit 2000) s
    left join public.module_buoc mb on mb.id = s.buoc_id
    left join public.nhan_vien pt on pt.id = s.phu_trach_id
    left join lateral (select b.* from public.ban_ghi_lien_ket lk join public.ban_ghi b on b.id = lk.nguon_id
                       where lk.dich_id = s.id and b.da_xoa_luc is null order by lk.tao_luc limit 1) g on true
    left join public.module gm on gm.id = g.module_id
    left join lateral (select d.* from public.doi_tac d
                       where d.id = coalesce(s.doi_tac_id, case when g.id is not null and public.co_quyen_ban_ghi(g.id, 'xem') then g.doi_tac_id end)) kh on true);
end $$;

commit;
