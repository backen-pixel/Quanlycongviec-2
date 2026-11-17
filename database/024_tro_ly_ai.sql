-- 024: NỀN AI giai đoạn 1 — trợ lý chỉ đọc (Claude) chạy bằng quyền người dùng.
--   • Công tắc + hạn mức token / tháng theo công ty (quản trị đổi ở Cấu hình công ty).
--   • Sổ sử dụng ai_su_dung: mỗi lượt hỏi một dòng (token vào / ra / cache, công cụ đã gọi, câu hỏi rút gọn) —
--     vừa để tính hạn mức, vừa là nhật ký AI. Không có quyền ghi thẳng: chỉ qua hàm, nhan_vien_id = người đang gọi.
--   • AI không có đường đọc dữ liệu riêng: công cụ ở backend gọi đúng API / hàm sẵn có bằng token người dùng.
begin;

alter table public.cong_ty
  add column ai_bat boolean not null default true,
  add column ai_han_muc_thang integer not null default 2000000 check (ai_han_muc_thang between 0 and 1000000000);

create table public.ai_su_dung (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  nhan_vien_id uuid not null references public.nhan_vien(id),
  luc timestamptz not null default now(),
  mo_hinh text not null,
  token_vao integer not null default 0 check (token_vao between 0 and 5000000),
  token_ra integer not null default 0 check (token_ra between 0 and 5000000),
  cache_doc integer not null default 0 check (cache_doc between 0 and 5000000),
  cache_ghi integer not null default 0 check (cache_ghi between 0 and 5000000),
  cong_cu text[] not null default '{}',
  cau_hoi text,
  loi text
);
create index ai_su_dung_cong_ty_luc_idx on public.ai_su_dung (cong_ty_id, luc desc);

alter table public.ai_su_dung enable row level security;
-- người dùng thấy lượt của mình; ai sửa được cấu hình công ty thấy cả công ty (theo dõi chi phí)
create policy doc on public.ai_su_dung for select to authenticated
  using (nhan_vien_id = (select public.toi()) or public.co_quyen(cong_ty_id, 'to_chuc.sua'));
revoke all on public.ai_su_dung from anon, authenticated;
grant select on public.ai_su_dung to authenticated;

-- Token đã dùng tháng này của công ty (vào + ra; cache đọc tính 1/10 như giá).
create function public.ai_da_dung_thang(p_cong_ty uuid) returns bigint
language sql stable security definer set search_path = '' as $$
  select coalesce(sum(token_vao + token_ra + cache_ghi + cache_doc / 10), 0)::bigint from public.ai_su_dung
  where cong_ty_id = p_cong_ty and luc >= date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh'
$$;

-- Trước mỗi lượt hỏi: tôi có làm ở công ty này, công ty bật AI, còn hạn mức không. Trả bối cảnh cho lời nhắc hệ thống.
create function public.ai_bat_dau(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare c public.cong_ty; v_toi uuid := public.toi(); v_dung bigint;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  if not found or p_cong_ty not in (select public.cong_ty_cua_toi()) or v_toi is null then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if not c.ai_bat then raise exception 'Công ty chưa bật trợ lý AI' using errcode = '42501'; end if;
  v_dung := public.ai_da_dung_thang(p_cong_ty);
  if v_dung >= c.ai_han_muc_thang then raise exception 'Công ty đã dùng hết hạn mức AI tháng này' using errcode = '42501'; end if;
  return jsonb_build_object(
    'nhan_vien_id', v_toi,
    'ho_ten', (select ho_ten from public.nhan_vien where id = v_toi),
    'cong_ty', c.ten,
    'vai_tro', (select v.ten from public.thanh_vien tv join public.vai_tro v on v.he_sinh_thai_id = tv.he_sinh_thai_id and v.ma = tv.vai_tro
                where tv.nhan_vien_id = v_toi and tv.cong_ty_id = p_cong_ty and (tv.den_ngay is null or tv.den_ngay >= current_date)
                order by tv.tu_ngay desc limit 1),
    'con_lai', c.ai_han_muc_thang - v_dung);
end $$;

-- Ghi một lượt hỏi. shortcut: số token do backend báo lên (người dùng gọi thẳng hàm chỉ làm phình số của công ty mình,
-- không lấy được gì); cần chặt hơn thì ký số liệu ở backend hoặc ghi bằng khoá service riêng cho AI.
create function public.ai_ghi_su_dung(p_cong_ty uuid, p_mo_hinh text, p_vao integer, p_ra integer, p_cache_doc integer,
  p_cache_ghi integer, p_cong_cu text[], p_cau_hoi text, p_loi text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p_cong_ty not in (select public.cong_ty_cua_toi()) or public.toi() is null then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  insert into public.ai_su_dung (he_sinh_thai_id, cong_ty_id, nhan_vien_id, mo_hinh, token_vao, token_ra, cache_doc, cache_ghi, cong_cu, cau_hoi, loi)
  values ((select he_sinh_thai_id from public.cong_ty where id = p_cong_ty), p_cong_ty, public.toi(), left(p_mo_hinh, 60),
          greatest(coalesce(p_vao, 0), 0), greatest(coalesce(p_ra, 0), 0), greatest(coalesce(p_cache_doc, 0), 0), greatest(coalesce(p_cache_ghi, 0), 0),
          coalesce(p_cong_cu[1:20], '{}'), left(p_cau_hoi, 300), left(p_loi, 300));
end $$;

revoke execute on function public.ai_da_dung_thang(uuid) from public, anon, authenticated;
revoke execute on function public.ai_bat_dau(uuid), public.ai_ghi_su_dung(uuid, text, integer, integer, integer, integer, text[], text, text) from public, anon;
grant execute on function public.ai_bat_dau(uuid), public.ai_ghi_su_dung(uuid, text, integer, integer, integer, integer, text[], text, text) to authenticated;

commit;
