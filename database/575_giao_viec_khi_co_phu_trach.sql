-- 575: SỬA LỖI "GIAO PHỤ TRÁCH SAU THÌ VIỆC KHÔNG CÓ NGƯỜI LÀM" (test 140_sinh_viec_chuyen_lead_deal, thử giao diện #492, #494).
--   Lỗi: lead vào chưa có người (Facebook / Zalo / tạo "Chưa giao") vẫn sinh việc từ mẫu, nhưng việc của cột đang đứng có nguoi_lam_id = null.
--     Giao phụ trách sau đó không điền người cho các việc này (sinh_viec_mau chỉ chạy khi đổi cột) → Sale không thấy việc, không được báo.
--   Sửa: trigger khi thẻ có phụ trách mới → điền phụ trách vào việc sinh từ mẫu đang trống người làm: chưa xong, không chờ giai đoạn,
--     không giao cho phòng ban. Cùng luật sinh_viec_tu_mau (việc cột đang đứng không có người cố định → phụ trách).
--     Báo "Bạn có việc mới" do trigger bao_giao_viec sẵn có lo.
--   Bù dữ liệu: thẻ đang mở đã có phụ trách mà còn việc trống như trên → điền luôn, KHÔNG gửi thông báo (tránh dồn báo việc cũ).
--   KHÔNG xử lý: đổi phụ trách A → B không chuyển việc của A sang B (giữ như cũ); việc tạo tay (mau_id null) để trống thì để trống.
--   NỚI nhẹ: phụ trách thẻ thành người làm của các việc đang trống trên chính thẻ đó (đã thấy thẻ sẵn). Không đụng 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 575_giao_viec_khi_co_phu_trach_rollback.sql (bỏ trigger; phần bù dữ liệu giữ nguyên).
begin;

create function public.giao_viec_khi_co_phu_trach() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.ban_ghi_viec v set nguoi_lam_id = new.phu_trach_id
  where v.ban_ghi_id = new.id and v.nguoi_lam_id is null and v.xong_luc is null and not v.cho_giai_doan
    and v.mau_id is not null and v.phong_ban_id is null;
  return null;
end $$;
revoke all on function public.giao_viec_khi_co_phu_trach() from public, anon, authenticated;

create trigger giao_viec_khi_co_phu_trach after update of phu_trach_id on public.ban_ghi
for each row when (new.phu_trach_id is not null and old.phu_trach_id is distinct from new.phu_trach_id and new.da_xoa_luc is null)
execute function public.giao_viec_khi_co_phu_trach();

-- bù thẻ đã giao trước khi có trigger; tắt báo trong lúc bù
alter table public.ban_ghi_viec disable trigger bao_giao_viec;
update public.ban_ghi_viec v set nguoi_lam_id = b.phu_trach_id
from public.ban_ghi b
where b.id = v.ban_ghi_id and b.phu_trach_id is not null and b.ket_thuc_luc is null and b.da_xoa_luc is null
  and v.nguoi_lam_id is null and v.xong_luc is null and not v.cho_giai_doan and v.mau_id is not null and v.phong_ban_id is null;
alter table public.ban_ghi_viec enable trigger bao_giao_viec;

commit;
