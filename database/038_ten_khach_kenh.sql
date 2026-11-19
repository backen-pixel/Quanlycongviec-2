-- 038: TÊN THẬT CỦA KHÁCH FACEBOOK / ZALO
--   Webhook chỉ gửi mã khách (PSID / user id), không có tên → backend hỏi Facebook User Profile API / Zalo user/detail.
--   Khách mới: hỏi ngay trước khi tạo thẻ (thẻ, bản chép sang CRM mang tên thật). Khách cũ còn tên mặc định
--   ("Khách Facebook …1234"): thợ chạy nền bổ sung dần. Không lấy được (thiếu quyền, khách chặn…) → thử lại sau 1 ngày.
--   Chỉ thay tên còn đúng tên mặc định — tên nhân viên đã sửa tay giữ nguyên. Chỉ service_role gọi được.
begin;

alter table public.doi_tac_kenh add column thu_ten_luc timestamptz;   -- lần gần nhất hỏi tên trên kênh

-- Khách này chưa có trên kênh (lần đầu nhắn) → trả token (mã hoá) của Trang / OA để backend hỏi tên; đã có → null
create function public.khach_can_ten(p_kenh text, p_tai_khoan text, p_ma text) returns text
language sql stable security definer set search_path = '' as $$
  select b.token from public.ket_noi_kenh k join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
  where k.kenh = p_kenh and k.tai_khoan = p_tai_khoan and k.dang_bat
    and not exists (select 1 from public.doi_tac_kenh d where d.kenh = p_kenh and d.tai_khoan = p_tai_khoan and d.ma = p_ma)
$$;

-- Khách cũ chưa có tên trên kênh, chưa hỏi hoặc hỏi lỗi đã quá 1 ngày (kết nối còn bật, còn tốt).
-- Nhặt là ghi "đã hỏi" luôn: máy chủ khác không nhặt trùng; backend lỗi giữa chừng cũng không hỏi lại mỗi lượt.
create function public.khach_thieu_ten(p_toi_da int default 10) returns jsonb
language sql security definer set search_path = '' as $$
  with chon as (
    select d.kenh, d.tai_khoan, d.ma from public.doi_tac_kenh d
    join public.ket_noi_kenh k on k.kenh = d.kenh and k.tai_khoan = d.tai_khoan and k.dang_bat and k.trang_thai = 'tot'
    where coalesce(trim(d.ten_hien_thi), '') = '' and (d.thu_ten_luc is null or d.thu_ten_luc < now() - interval '1 day')
    order by d.thu_ten_luc nulls first, d.tao_luc desc limit least(greatest(coalesce(p_toi_da, 10), 1), 50)
    for update of d skip locked),
  nhat as (update public.doi_tac_kenh d set thu_ten_luc = now() from chon c
           where d.kenh = c.kenh and d.tai_khoan = c.tai_khoan and d.ma = c.ma returning d.kenh, d.tai_khoan, d.ma)
  select coalesce(jsonb_agg(jsonb_build_object('kenh', n.kenh, 'tai_khoan', n.tai_khoan, 'ma', n.ma, 'token', b.token)), '[]')
  from nhat n
  join public.ket_noi_kenh k on k.kenh = n.kenh and k.tai_khoan = n.tai_khoan and k.dang_bat
  join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
$$;
create index doi_tac_kenh_thieu_ten_idx on public.doi_tac_kenh (thu_ten_luc nulls first) where coalesce(trim(ten_hien_thi), '') = '';

-- Ghi kết quả hỏi tên (p_ten null = không lấy được: chỉ ghi lúc đã hỏi). Có tên: thay ở hồ sơ khách (cả bản đã chép sang
-- công ty nhận lead) và tiêu đề thẻ — chỉ chỗ còn đúng tên mặc định.
create function public.dat_ten_khach(p_kenh text, p_tai_khoan text, p_ma text, p_ten text) returns void
language plpgsql security definer set search_path = '' as $$
-- bỏ ký tự điều khiển / đảo chiều chữ (tên do kênh trả về, khách tự đặt)
declare v_dt uuid; v_mac text;
        v_ten text := left(nullif(trim(regexp_replace(coalesce(p_ten, ''), '[\u0001-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]', '', 'g')), ''), 200);
begin
  update public.doi_tac_kenh set thu_ten_luc = now(), ten_hien_thi = coalesce(v_ten, ten_hien_thi)
  where kenh = p_kenh and tai_khoan = p_tai_khoan and ma = p_ma
  returning doi_tac_id into v_dt;
  if v_dt is null or v_ten is null then return; end if;
  v_mac := 'Khách ' || initcap(p_kenh) || ' …' || right(p_ma, 4);   -- như ghi_tin_khach
  with dt as (
    select v_dt id
    union select b2.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
    where b1.doi_tac_id = v_dt and b2.doi_tac_id is not null),
  sua as (update public.doi_tac set ten = v_ten, cap_nhat_luc = now() where id in (select id from dt) and ten = v_mac returning id)
  update public.ban_ghi set tieu_de = left(v_ten || substr(tieu_de, length(v_mac) + 1), 300)
  where doi_tac_id in (select id from sua) and starts_with(tieu_de, v_mac || ' — ');   -- chỉ thẻ của khách vừa đổi tên
end $$;

revoke execute on function public.khach_can_ten(text, text, text), public.khach_thieu_ten(int), public.dat_ten_khach(text, text, text, text)
  from public, anon, authenticated;
grant execute on function public.khach_can_ten(text, text, text), public.khach_thieu_ten(int), public.dat_ten_khach(text, text, text, text)
  to service_role;

commit;
