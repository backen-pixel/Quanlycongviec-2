-- Hoàn tác 492: doi_trang_thai_don_mua, nhan_hang_don_mua, ds_yeu_cau_vat_tu về thân 268; bỏ tiep_tuc_yeu_cau_vat_tu, doi_ngay_hen_giao,
--   nguoi_nhan_don_mua và trigger báo đổi ngày lắp. Yêu cầu đang "tạm dừng" do huỷ đơn mua giữ nguyên (huỷ được qua huy_yeu_cau_vat_tu 468).
begin;

drop trigger bao_doi_ngay_lap_chua_phu_trach on public.ban_ghi;
drop function public.bao_doi_ngay_lap_chua_phu_trach();
drop function public.tiep_tuc_yeu_cau_vat_tu(uuid);
drop function public.doi_ngay_hen_giao(uuid, date, text);

create or replace function public.doi_trang_thai_don_mua(p_id uuid, p_trang_thai text, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; nv uuid;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  if p_trang_thai = 'da_gui' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để gửi');
    if d.trang_thai <> 'nhap' then raise exception 'Chỉ gửi được đơn nháp'; end if;
    if d.ncc_id is null then raise exception 'Chọn nhà cung cấp trước khi gửi'; end if;
    update public.yeu_cau_vat_tu set trang_thai = 'da_dat', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'cho_mua';
    for nv in select distinct y.nguoi_tao from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id where l.don_mua_id = d.id loop
      perform public.gui_thong_bao(d.he_sinh_thai_id, nv, 'Vật tư bạn yêu cầu đã đặt mua — đơn ' || public.ma_don_mua(d.so)
        || coalesce(', hẹn giao ' || to_char(d.ngay_hen_giao, 'DD/MM/YYYY'), ''), null);
    end loop;
  elsif p_trang_thai = 'ncc_xac_nhan' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.tao', 'Cần quyền lập đơn mua');
    if d.trang_thai <> 'da_gui' then raise exception 'Chỉ ghi NCC xác nhận cho đơn đã gửi'; end if;
  elsif p_trang_thai = 'huy' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để huỷ');
    if d.trang_thai not in ('nhap', 'da_gui', 'ncc_xac_nhan') then raise exception 'Đơn đã nhận hàng không huỷ được'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
    update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'da_dat';
    update public.don_mua set ly_do_huy = left(trim(p_ly_do), 500) where id = d.id;
  else
    raise exception 'Trạng thái không hợp lệ';
  end if;
  update public.don_mua set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = d.id;
end $function$;

create or replace function public.nhan_hang_don_mua(p_id uuid, p_kho uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; v jsonb; l public.don_mua_dong; nv uuid; v_sl numeric;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho để nhận hàng');
  if d.trang_thai not in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') then raise exception 'Đơn chưa gửi hoặc đã nhận đủ / huỷ'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) = 0 then raise exception 'Chọn dòng nhận hàng'; end if;
  if p_kho is not null and not exists (select 1 from public.kho where id = p_kho and cong_ty_id = d.cong_ty_id and dang_dung) then raise exception 'Kho không hợp lệ'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_sl := (v ->> 'so_luong')::numeric;
    continue when coalesce(v_sl, 0) = 0;
    select * into l from public.don_mua_dong where id = (v ->> 'dong_id')::uuid and don_mua_id = d.id for update;
    if not found then raise exception 'Dòng không thuộc đơn này'; end if;
    if v_sl < 0 or l.da_nhan + v_sl > l.so_luong then raise exception 'Nhận quá số lượng đặt ở dòng "%"', l.ten; end if;
    if l.hang_hoa_id is not null then
      if coalesce(p_kho, d.kho_id) is null then raise exception 'Chọn kho nhận hàng'; end if;
      insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, don_mua_dong_id, ghi_chu, nguoi_tao)
      values (d.he_sinh_thai_id, d.cong_ty_id, coalesce(p_kho, d.kho_id), l.hang_hoa_id, 'nhap', v_sl, l.don_gia, l.id, 'Nhận hàng ' || public.ma_don_mua(d.so), public.toi());
    end if;
    update public.don_mua_dong set da_nhan = da_nhan + v_sl where id = l.id;
    if l.da_nhan + v_sl = l.so_luong and l.yeu_cau_id is not null then
      update public.yeu_cau_vat_tu set trang_thai = 'da_ve', cap_nhat_luc = now() where id = l.yeu_cau_id returning nguoi_tao into nv;
      perform public.gui_thong_bao(d.he_sinh_thai_id, nv, 'Vật tư "' || l.ten || '" đã về (đơn ' || public.ma_don_mua(d.so) || ')',
        (select ban_ghi_id from public.yeu_cau_vat_tu where id = l.yeu_cau_id));
    end if;
  end loop;
  update public.don_mua set trang_thai = case when not exists (select 1 from public.don_mua_dong where don_mua_id = d.id and da_nhan < so_luong) then 'da_ve' else 've_mot_phan' end,
    kho_id = coalesce(p_kho, kho_id), cap_nhat_luc = now() where id = d.id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_yeu_cau_vat_tu(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong, 'can_ngay', y.can_ngay,
      'ghi_chu', y.ghi_chu, 'loai_mua', y.loai_mua, 'trang_thai', y.trang_thai, 'ly_do_huy', y.ly_do_huy, 'tao_luc', y.tao_luc, 'nguoi_tao', nv.ho_ten,
      'don_mua', (select public.ma_don_mua(d.so) from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' limit 1))
    order by y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y left join public.nhan_vien nv on nv.id = y.nguoi_tao where y.ban_ghi_id = p_ban_ghi);
end $function$;

drop function public.nguoi_nhan_don_mua(uuid);

commit;
