-- 081: CHĂM SÓC SAU BÁN (docs/14 #6, phiên E; như crm_lead_care_marks + CrmFollowUpCarePage của QLCV1)
--   · module.cham_soc_ngay (1–365, mặc định 30): thẻ ở pipeline Khách quá số ngày này chưa có hoạt động → cần chăm sóc.
--     dat_cham_soc_ngay(p_module, p_ngay) chỉ quản trị HST.
--   · ban_ghi_cham_soc: mỗi lần "đã chăm sóc" một dòng (người, lúc, ghi chú) — giữ lịch sử, không ghi đè như QLCV1.
--     danh_dau_cham_soc(p_id, p_ghi_chu): cần quyền xem thẻ (như bình luận).
--   · ds_cham_soc(p_cong_ty, p_module): thẻ ở cột Khách (không phải cột huỷ) người xem thấy, kèm hoat_dong_cuoi
--     = muộn nhất của (cập nhật thẻ, vào Khách, bình luận, lần chăm sóc). Đánh dấu chăm sóc là một hoạt động
--     → thẻ tự ẩn khỏi danh sách "cần chăm sóc" cho tới khi lại quá ngưỡng (ẩn tạm, không cần cột hết hạn riêng).
--   Hoàn tác: 081_cham_soc_sau_ban_rollback.sql.
begin;

alter table public.module add column cham_soc_ngay int not null default 30 check (cham_soc_ngay between 1 and 365);

create table public.ban_ghi_cham_soc (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nguoi_id uuid not null references public.nhan_vien(id),
  luc timestamptz not null default now(),
  ghi_chu text check (length(ghi_chu) <= 1000)
);
create index ban_ghi_cham_soc_idx on public.ban_ghi_cham_soc (ban_ghi_id, luc desc);
alter table public.ban_ghi_cham_soc enable row level security;
create policy doc on public.ban_ghi_cham_soc for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.ban_ghi_cham_soc from anon, authenticated;
grant select on public.ban_ghi_cham_soc to authenticated;

create function public.dat_cham_soc_ngay(p_module uuid, p_ngay int) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ngay is null or p_ngay not between 1 and 365 then raise exception 'Số ngày chăm sóc từ 1 đến 365'; end if;
  update public.module set cham_soc_ngay = p_ngay where id = p_module;
end $$;

create function public.danh_dau_cham_soc(p_id uuid, p_ghi_chu text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  insert into public.ban_ghi_cham_soc (ban_ghi_id, nguoi_id, ghi_chu) values (p_id, public.toi(), nullif(trim(p_ghi_chu), ''))
  returning id into v_id;
  return v_id;
end $$;

-- Không trả tiền (trang chăm sóc không cần) → không ghi nhật ký XEM.
create function public.ds_cham_soc(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text; v_nguong int;
begin
  select ma, cham_soc_ngay into v_ma, v_nguong from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  return jsonb_build_object('nguong', v_nguong, 'ds', (
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'buoc', mb.ten,
        'phu_trach_id', b.phu_trach_id, 'phu_trach', nv.ho_ten, 'khu_vuc_id', b.khu_vuc_id,
        'khach_ten', d.ten, 'khach_sdt', d.sdt, 'chuyen_khach_luc', b.chuyen_khach_luc, 'ket_thuc_luc', b.ket_thuc_luc,
        'hoat_dong_cuoi', x.cuoi, 'so_ngay', floor(extract(epoch from now() - x.cuoi) / 86400)::int,
        'cham_soc', case when cs.luc is not null then jsonb_build_object('luc', cs.luc, 'nguoi', cs.nguoi, 'ghi_chu', cs.ghi_chu) end)
      order by x.cuoi), '[]')
    from public.ban_ghi b
    join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join lateral (select c.luc, c.ghi_chu, n.ho_ten as nguoi from public.ban_ghi_cham_soc c
      left join public.nhan_vien n on n.id = c.nguoi_id where c.ban_ghi_id = b.id order by c.luc desc limit 1) cs on true
    cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc, cs.luc,
      (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)));
end $$;

revoke execute on function public.dat_cham_soc_ngay(uuid, int), public.danh_dau_cham_soc(uuid, text), public.ds_cham_soc(uuid, uuid) from public, anon;
grant execute on function public.dat_cham_soc_ngay(uuid, int), public.danh_dau_cham_soc(uuid, text), public.ds_cham_soc(uuid, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('081_cham_soc_sau_ban');
commit;
