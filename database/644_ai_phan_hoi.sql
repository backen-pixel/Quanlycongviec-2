-- 644: PHẢN HỒI VỀ TRỢ LÝ AI (đặc tả docs/modules/ai-phan-hoi.md; kế hoạch docs/38 Đợt 2 — hệ Báo cáo và Sửa chữa).
--   Người dùng bấm khen / chê một câu trả lời của trợ lý, hoặc web báo "dẫn tới màn nhưng không thấy nút". Mỗi lần một dòng, chỉ thêm, không sửa, không xoá.
--   Bảng mới ai_phan_hoi + hàm ai_phan_hoi_ghi (người đang đăng nhập ghi cho chính mình, phải thuộc công ty đó).
--   Quyền đọc CHÉP luật của sổ ai_su_dung (024): mình thấy dòng của mình; người có to_chuc.sua thấy cả công ty. Không quyền mới.
--   KHÔNG đụng ai_su_dung, ai_ghi_su_dung, ai_bat_dau (583, đội AI) và không đụng 5 hàm chung.
--   SIẾT hay NỚI: không nới ai. Thêm một chỗ lưu chữ người dùng tự gõ (câu hỏi, lý do chê), tối đa 300 ký tự mỗi ô.
--   Hoàn tác: 644_ai_phan_hoi_rollback.sql (xoá bảng thì mất phản hồi đã ghi; nghiệp vụ không đọc bảng này).
begin;

create table public.ai_phan_hoi (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null,
  nhan_vien_id uuid not null references public.nhan_vien(id),
  luc timestamptz not null default now(),
  loai text not null check (loai in ('khen', 'che', 'khong_thay_nut')),
  cau_hoi text not null check (length(cau_hoi) between 1 and 300),
  ly_do text check (length(ly_do) <= 300),
  cong_cu text[] not null default '{}',
  constraint ai_phan_hoi_ct_cung_hst foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id)
);
create index ai_phan_hoi_cong_ty_luc_idx on public.ai_phan_hoi (cong_ty_id, luc desc);
create index ai_phan_hoi_nguoi_luc_idx on public.ai_phan_hoi (nhan_vien_id, luc desc);   -- đếm trần mỗi ngày

alter table public.ai_phan_hoi enable row level security;
-- cùng luật đọc với ai_su_dung (024)
create policy doc on public.ai_phan_hoi for select to authenticated
  using (nhan_vien_id = (select public.toi()) or public.co_quyen(cong_ty_id, 'to_chuc.sua'));
revoke all on public.ai_phan_hoi from public, anon, authenticated;
grant select on public.ai_phan_hoi to authenticated;

-- Ghi một phản hồi của CHÍNH người gọi. Người và hệ sinh thái lấy từ phiên đăng nhập, không lấy từ tham số.
-- Trần 100 dòng / người / 24 giờ: số kỹ thuật chống làm phình bảng (như trần token của 583), không phải luật nghiệp vụ.
create function public.ai_phan_hoi_ghi(p_cong_ty uuid, p_loai text, p_cau_hoi text, p_ly_do text default null, p_cong_cu text[] default '{}')
returns void language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_hst uuid; v_cau text := left(trim(coalesce(p_cau_hoi, '')), 300);
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  if v_toi is null or v_hst is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if p_loai is null or p_loai not in ('khen', 'che', 'khong_thay_nut') or v_cau = '' then
    raise exception 'Phản hồi thiếu loại hoặc thiếu câu hỏi' using errcode = '22023';
  end if;
  if (select count(*) from public.ai_phan_hoi where nhan_vien_id = v_toi and luc > now() - interval '24 hours') >= 100 then
    raise exception 'Hôm nay bạn đã gửi quá nhiều phản hồi, thử lại vào ngày mai' using errcode = '55000';
  end if;
  insert into public.ai_phan_hoi (he_sinh_thai_id, cong_ty_id, nhan_vien_id, loai, cau_hoi, ly_do, cong_cu)
  values (v_hst, p_cong_ty, v_toi, p_loai, v_cau, nullif(left(trim(coalesce(p_ly_do, '')), 300), ''), coalesce(p_cong_cu[1:20], '{}'));
end $$;
revoke execute on function public.ai_phan_hoi_ghi(uuid, text, text, text, text[]) from public, anon;
grant execute on function public.ai_phan_hoi_ghi(uuid, text, text, text, text[]) to authenticated;

insert into public.schema_migrations (ten) values ('644_ai_phan_hoi');
commit;
