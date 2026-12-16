-- 605: VIỆC KẾ TOÁN TỰ SINH (604) GIAO ƯU TIÊN NGƯỜI CÓ VAI KẾ TOÁN (pkmax-bit 16/12: "Ưu tiên vai kế toán").
--   Trên dev, 604 giao cho người chốt tiền đầu tiên theo mã (ra quản trị hệ sinh thái), không phải kế toán.
--   Luật mới khi chọn người làm của 'kt_coc' / 'kt_hd_cuoi' trong số người chốt tiền của công ty deal (nguoi_quan_ly_module 'crm' —
--   phải có quyền chốt thì mới ghi được khoản thu / lập hoá đơn, kiem_quyen_tien 086):
--     1. ai đang giữ một vai thuộc phân hệ Kế toán (vai_tro.phan_he = 'ke_toan', 276) ở chính công ty đó thì được chọn trước;
--     2. không ai như vậy → như 604 (người chốt tiền đầu tiên); không có người chốt tiền → để trống.
--   Người có vai kế toán mà KHÔNG có quyền chốt CRM thì không được giao (giao cũng không làm được). Việc phát sinh 538/542 giữ như cũ.
--   Chỉ thay thân tao_viec_ke_toan (604). Không đổi quyền. Hoàn tác: 605_viec_ke_toan_uu_tien_vai_ke_toan_rollback.sql.
create or replace function public.tao_viec_ke_toan(p_deal uuid, p_loai text) returns uuid
language plpgsql security definer set search_path to '' as $$
declare d public.ban_ghi; v_nguoi uuid; v_ten text; v_id uuid; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into d from public.ban_ghi where id = p_deal and da_xoa_luc is null;
  if not found then return null; end if;
  -- 605: người chốt tiền có vai Kế toán ở công ty deal đứng trước, rồi tới theo mã (cố định)
  select x into v_nguoi from public.nguoi_quan_ly_module(d.cong_ty_id, 'crm') x
  order by exists (select 1 from public.thanh_vien tv join public.vai_tro vt on vt.he_sinh_thai_id = tv.he_sinh_thai_id and vt.ma = tv.vai_tro
                   where tv.nhan_vien_id = x and tv.cong_ty_id = d.cong_ty_id and vt.phan_he = 'ke_toan'
                     and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)) desc, x
  limit 1;
  v_ten := case p_loai when 'kt_coc' then 'Xác nhận phiếu thu cọc' else 'Lập hoá đơn đợt cuối / chốt công nợ' end;
  insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, mo_ta, nguoi_lam_id, han, viec_he_thong)
  values (d.id, v_ten,
    case p_loai when 'kt_coc' then 'Sale báo khách đã cọc. Ghi khoản thu đợt Cọc vào hoá đơn của deal (có mã giao dịch nếu chuyển khoản) rồi đánh dấu xong.'
                else 'Đội lắp đã xong. Lập hoá đơn đợt cuối (gồm phát sinh có phí) và theo dõi thu đủ ở tab Kế toán.' end,
    v_nguoi, public.cong_ngay_lam(d.cong_ty_id, v_nay, (public.ps_cau_hinh(d.cong_ty_id)).han_ke_toan), p_loai)
  on conflict (ban_ghi_id, viec_he_thong) where viec_he_thong is not null do nothing
  returning id into v_id;
  if v_id is not null and v_nguoi is not null then
    perform public.gui_thong_bao(d.he_sinh_thai_id, v_nguoi, left(v_ten || ': ' || public.nhan_ban_ghi(d), 500), d.id);
  end if;
  return v_id;
end $$;
