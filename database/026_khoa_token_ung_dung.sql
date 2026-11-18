-- 026: KHOÁ TOKEN ỨNG DỤNG NGOÀI (OAuth / MCP) + AI đọc việc không chạm tiền.
--   1. Token Supabase cấp qua OAuth cho ứng dụng ngoài (claim client_id) có đủ quyền như phiên web của người đó. Nếu ai đó
--      lừa được người dùng bấm "Cho phép", họ gọi thẳng REST Supabase (bỏ qua backend) để đọc lương / CCCD hoặc ghi dữ liệu.
--      → Hàm chạy trước MỌI request PostgREST (pgrst.db_pre_request): token có client_id chỉ được qua khi request mang
--        header x-qlcv-mcp đúng khoá — khoá chỉ backend biết (suy ra từ khoá service), backend chỉ gắn header này ở cổng /mcp,
--        nơi đã giới hạn công cụ chỉ đọc và bỏ dữ liệu nhạy cảm. DB chỉ giữ băm SHA-256 của khoá.
--      Không chặn được ở đây: API Auth của Supabase (/auth/v1/user…) — kiểm sau khi bật OAuth Server.
--   2. chi_tiet_ban_ghi(p_id, p_khong_tien): AI / MCP gọi với p_khong_tien = true → không đọc tiền, không ghi nhật ký XEM giá trị.
begin;

-- ═════════════ 1. Khoá cổng MCP ═════════════
create table public.khoa_cong_mcp (
  id boolean primary key default true check (id), -- đúng một dòng
  bam text not null check (bam ~ '^[0-9a-f]{64}$'),
  dat_luc timestamptz not null default now()
);
alter table public.khoa_cong_mcp enable row level security; -- không policy: người dùng không đọc được
revoke all on public.khoa_cong_mcp from anon, authenticated;

-- Backend (khoá service) đặt băm khoá lúc khởi động — chạy lại không đổi gì nếu khoá giữ nguyên.
create function public.dat_khoa_cong_mcp(p_bam text) returns void
language sql security definer set search_path = '' as $$
  insert into public.khoa_cong_mcp (id, bam) values (true, lower(p_bam))
  on conflict (id) do update set bam = excluded.bam, dat_luc = now() where public.khoa_cong_mcp.bam <> excluded.bam
$$;

-- Chạy trước mỗi request PostgREST. Không có client_id (phiên web, ẩn danh) → cho qua ngay.
create function public.kiem_token_ung_dung() returns void
language plpgsql stable security definer set search_path = '' as $$
declare v_ct text; v_khoa text;
begin
  v_ct := nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'client_id';
  if v_ct is null then return; end if;
  v_khoa := nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-qlcv-mcp';
  if v_khoa is not null and exists (
    select 1 from public.khoa_cong_mcp k where k.bam = encode(extensions.digest(v_khoa, 'sha256'), 'hex')
  ) then return; end if;
  raise exception 'Token của ứng dụng kết nối chỉ dùng qua cổng MCP của QLCV2' using errcode = '42501';
end $$;

revoke execute on function public.dat_khoa_cong_mcp(text), public.kiem_token_ung_dung() from public, anon, authenticated;
grant execute on function public.dat_khoa_cong_mcp(text) to service_role;
grant execute on function public.kiem_token_ung_dung() to anon, authenticated, service_role;

alter role authenticator set pgrst.db_pre_request = 'public.kiem_token_ung_dung';
notify pgrst, 'reload config';

-- ═════════════ 2. Chi tiết việc có tuỳ chọn không đọc tiền (thân hàm như 023) ═════════════
drop function public.chi_tiet_ban_ghi(uuid);
create function public.chi_tiet_ban_ghi(p_id uuid, p_khong_tien boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_tien boolean; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  -- p_khong_tien: AI / MCP đọc việc — không đọc tiền nên cũng không ghi "đã xem giá trị" vào nhật ký
  v_tien := not coalesce(p_khong_tien, false) and public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam');
  if v_tien then
    select gia_tri into v_gia from public.ban_ghi_nhay_cam where ban_ghi_id = p_id;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return to_jsonb(b) || jsonb_build_object(
    'gia_tri', v_gia,
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', nv.ho_ten, 'vai', n.vai) order by nv.ho_ten), '[]')
              from public.ban_ghi_nguoi n join public.nhan_vien nv on nv.id = n.nhan_vien_id where n.ban_ghi_id = p_id),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_id, 'sua'), 'chuyen_buoc', public.co_quyen_ban_ghi(p_id, 'chuyen_buoc'),
              'chot', public.co_quyen_ban_ghi(p_id, 'chot'), 'huy', public.co_quyen_ban_ghi(p_id, 'huy'), 'xem_tien', v_tien),
    -- luồng: bên đích của tôi (tóm tắt nếu được phép) và bên nguồn đã giao cho tôi; không có tiền
    'lien_ket', (select coalesce(jsonb_agg(x order by x ->> 'tao_luc'), '[]') from (
        select jsonb_build_object('chieu', 'di', 'tao_luc', lk.tao_luc, 'id', d.id, 'so', d.so, 'tieu_de', d.tieu_de,
                 'module', md.ten, 'module_ma', md.ma, 'cong_ty', cd.ten, 'buoc', bd.ten, 'buoc_loai', bd.loai, 'han_chot', d.han_chot,
                 'phu_trach', (select ho_ten from public.nhan_vien where id = d.phu_trach_id),
                 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem')) x
        from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module md on md.id = d.module_id
        join public.cong_ty cd on cd.id = d.cong_ty_id join public.module_buoc bd on bd.id = d.buoc_id
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem'))
        union all
        select jsonb_build_object('chieu', 've', 'tao_luc', lk.tao_luc, 'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de,
                 'module', ms.ten, 'module_ma', ms.ma, 'cong_ty', cs.ten, 'buoc', bs.ten, 'buoc_loai', bs.loai,
                 'mo_duoc', public.co_quyen_ban_ghi(s.id, 'xem'))
        from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id join public.module ms on ms.id = s.module_id
        join public.cong_ty cs on cs.id = s.cong_ty_id join public.module_buoc bs on bs.id = s.buoc_id
        where lk.dich_id = p_id) t(x)),
    'cho_duyet', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'trang_thai', r.trang_thai, 'ly_do', r.ly_do, 'tao_luc', r.tao_luc,
                    'duyet_luc', r.duyet_luc, 'nguoi_duyet', (select ho_ten from public.nhan_vien where id = r.nguoi_duyet),
                    'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro),
                    'duyet_duoc', r.trang_thai = 'cho' and public.co_the_duyet(r.cong_ty_id, r.vai_tro)) order by r.tao_luc), '[]')
                  from public.luong_cho_duyet r where r.ban_ghi_id = p_id),
    'dong_thoi_gian', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (
        select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'noi_dung', bl.noi_dung) x
        from public.ban_ghi_binh_luan bl join public.nhan_vien nv on nv.id = bl.nguoi_id where bl.ban_ghi_id = p_id
        union all
        select jsonb_build_object('loai', case
                 when k.hanh_dong = 'INSERT' then 'tao'
                 when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                 when k.bang = 'ban_ghi_nhay_cam' then 'gia_tri'
                 when k.bang = 'ban_ghi_nguoi' then 'nguoi'
                 else 'sua' end,
               'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
               'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
               'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
               'cot_doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then
                 (select coalesce(jsonb_agg(c), '[]') from jsonb_object_keys(k.sau) c
                  where c not in ('cap_nhat_luc', 'buoc_id', 'ket_thuc_luc', 'luong_phien_ban_id', 'luong_nut')
                    and (k.sau -> c) is distinct from (k.truoc -> c)) end)
        from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
          -- lần hệ thống gắn bản ghi vào luồng không phải thao tác của người dùng
          and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                   and (k.sau - 'luong_phien_ban_id' - 'luong_nut') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut'))
      ) t(x)));
end $$;

revoke execute on function public.chi_tiet_ban_ghi(uuid, boolean) from public, anon;
grant execute on function public.chi_tiet_ban_ghi(uuid, boolean) to authenticated;

commit;
