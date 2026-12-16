-- 576: SỬA LỖI "ĐỔI CÔNG TY, THẺ GIỮ BỘ VIỆC VÀ NGƯỜI LÀM CỦA CÔNG TY CŨ" (test 140_sinh_viec_chuyen_lead_deal).
--   Lỗi: doi_cong_ty_crm (572) đổi cong_ty_id; sinh_viec_tu_mau chỉ gắn bộ khi thẻ chưa có bộ cùng loại → thẻ giữ bộ của công ty cũ,
--     việc vẫn giao Sale công ty cũ (người không làm ở công ty mới), bộ của công ty mới không bao giờ gắn.
--   Sửa: trigger khi thẻ đổi công ty (mọi đường: doi_cong_ty_crm, khôi phục, 402 đổi đơn vị lắp):
--     1. gỡ bộ việc gắn riêng cho công ty khác (bộ dùng chung giữ); xoá việc CHƯA XONG sinh từ mẫu của các bộ đó
--        (việc đã xong giữ làm lịch sử; tệp của việc ở lại thẻ — khoá ngoại set null; nhật ký xoá việc ghi như cũ). Như 402 xoá việc khi đổi đơn vị lắp.
--     2. việc còn mở: người làm / phòng ban / người giám sát không thuộc công ty mới → người làm = phụ trách mới, bỏ phòng ban, bỏ giám sát;
--        người cùng làm không thuộc công ty mới → gỡ.
--     3. gọi sinh_viec_tu_mau: gắn bộ tự động của công ty mới cho loại cột đang đứng, sinh việc (báo "Bạn có việc mới" như thường).
--   Khôi phục đổi công ty chạy cùng trigger → thẻ về công ty cũ được gắn lại bộ cũ, sinh việc mới (tiến độ việc chưa xong trước đó không về lại).
--   KHÔNG xử lý: đổi bộ dùng chung sang bộ riêng của công ty mới (bộ chung vẫn hợp lệ ở mọi công ty); thẻ đã xoá.
--   SIẾT: người công ty cũ không còn là người làm / cùng làm / giám sát việc trên thẻ đã sang công ty khác.
--   Không đụng 5 hàm chung, gop_doi_tac. Hoàn tác: 576_doi_bo_viec_khi_doi_cong_ty_rollback.sql (bỏ trigger; việc đã xoá không về lại).
begin;

create function public.doi_viec_khi_doi_cong_ty() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  with bo_cu as (
    delete from public.ban_ghi_viec_bo g using public.module_viec_bo x
    where g.ban_ghi_id = new.id and x.id = g.bo_id and x.cong_ty_id is not null and x.cong_ty_id <> new.cong_ty_id
    returning g.bo_id
  )
  delete from public.ban_ghi_viec v using public.module_viec_mau m
  where v.ban_ghi_id = new.id and v.xong_luc is null and m.id = v.mau_id and m.bo_id in (select bo_id from bo_cu);

  delete from public.ban_ghi_viec_nguoi n using public.ban_ghi_viec v
  where v.id = n.viec_id and v.ban_ghi_id = new.id and v.xong_luc is null
    and not exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = n.nhan_vien_id and tv.cong_ty_id = new.cong_ty_id
      and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom));

  update public.ban_ghi_viec v set
    phong_ban_id = case when ngoai_pb then null else v.phong_ban_id end,
    nguoi_lam_id = case when ngoai_nl or ngoai_pb then new.phu_trach_id else v.nguoi_lam_id end,
    giam_sat_id = case when ngoai_gs then null else v.giam_sat_id end
  from (select x.id,
          x.phong_ban_id is not null and not exists (select 1 from public.phong_ban pb where pb.id = x.phong_ban_id and pb.cong_ty_id = new.cong_ty_id) ngoai_pb,
          x.nguoi_lam_id is not null and not exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = x.nguoi_lam_id and tv.cong_ty_id = new.cong_ty_id
            and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)) ngoai_nl,
          x.giam_sat_id is not null and not exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = x.giam_sat_id and tv.cong_ty_id = new.cong_ty_id
            and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)) ngoai_gs
        from public.ban_ghi_viec x where x.ban_ghi_id = new.id and x.xong_luc is null) k
  where v.id = k.id and (k.ngoai_pb or k.ngoai_nl or k.ngoai_gs);

  perform public.sinh_viec_tu_mau(new.id);
  return null;
end $$;
revoke all on function public.doi_viec_khi_doi_cong_ty() from public, anon, authenticated;

create trigger doi_viec_khi_doi_cong_ty after update of cong_ty_id on public.ban_ghi
for each row when (old.cong_ty_id is distinct from new.cong_ty_id and new.da_xoa_luc is null)
execute function public.doi_viec_khi_doi_cong_ty();

commit;
