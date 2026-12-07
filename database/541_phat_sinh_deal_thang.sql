-- 541: PHIẾU PHÁT SINH TRÊN DEAL ĐÃ THẮNG ([pkmax-bit 07/12], vòng 7 thử vai — kế toán báo, docs/nghien-cuu/thu-vai/vong-7/ke-toan.md K2).
--   Lỗi 538: ps_the_dich chỉ nhận thẻ chưa kết thúc. Deal ở cột "thắng" (Chốt hợp đồng) có ket_thuc_luc, nên phát sinh sau khi ký
--   — phần lớn phát sinh — không mở ô Sale / Kế toán nào (ô Xưởng / Lịch lắp vẫn mở vì nằm trên thẻ SX / LĐ đang chạy);
--   nhac_phat_sinh cũng bỏ ô trên deal đã thắng.
--   Sửa: ps_the_con_mo(thẻ) = chưa xoá và (chưa kết thúc, HOẶC là deal CRM đang ở giai đoạn loại "thắng" — dự án còn chạy).
--   Deal thua / huỷ, thẻ SX / LĐ đã xong: như cũ, không mở ô.
--   Thân ps_the_dich, nhac_phat_sinh chép từ 538, chỉ đổi điều kiện thẻ còn mở. Không sửa 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 541_phat_sinh_deal_thang_rollback.sql.
begin;

create function public.ps_the_con_mo(p uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id
                 where b.id = p and b.da_xoa_luc is null
                   and (b.ket_thuc_luc is null
                        or (m.ma = 'crm' and exists (select 1 from public.module_buoc mb where mb.id = b.buoc_id and mb.loai = 'thang'))))
$$;
revoke execute on function public.ps_the_con_mo(uuid) from public, anon, authenticated;

create or replace function public.ps_the_dich(p public.ban_ghi_phat_sinh, p_vai text) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_ct uuid; v_the uuid;
begin
  select * into b from public.ban_ghi where id = p.ban_ghi_id;
  select ma into v_ma from public.module where id = b.module_id;
  v_deal := public.the_deal_goc(b.id);
  v_ct := coalesce((select cong_ty_id from public.ban_ghi where id = v_deal), b.cong_ty_id);
  if p_vai in ('sale_y_khach', 'ke_toan', 'sale_gia_han', 'sale_bao_khach') then
    v_the := coalesce(v_deal, case when v_ma = 'crm' then b.id end);
  elsif p_vai = 'xuong' then
    v_the := case when v_ma = 'san_xuat' then b.id
                  when v_ma = 'ldvc' then (select lk.nguon_id from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id
                                           join public.module m on m.id = x.module_id where lk.dich_id = b.id and m.ma = 'san_xuat' limit 1)
                  else public.the_sx_cua_deal(v_deal) end;
  elsif p_vai = 'lich_lap' then
    v_the := case when v_ma = 'ldvc' then b.id
                  when v_ma = 'san_xuat' then coalesce(public.the_ldvc_cua(b.id), (select x from public.ld_cua_deal(v_deal) x limit 1))
                  else (select x from public.ld_cua_deal(v_deal) x limit 1) end;
  end if;
  if v_the is null or not exists (select 1 from public.ban_ghi where id = v_the and cong_ty_id = v_ct) or not public.ps_the_con_mo(v_the) then
    return null;
  end if;
  return v_the;
end $$;

create or replace function public.nhac_phat_sinh() returns int
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; v_ql uuid; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  for r in select v.*, b.he_sinh_thai_id hst, b.cong_ty_id ct, (public.ps_cau_hinh(b.cong_ty_id)).gio_chua_xem gio
           from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
           where v.phat_sinh_id is not null and v.xong_luc is null and v.xem_luc is null and v.nguoi_lam_id is not null
             and public.ps_the_con_mo(b.id) and v.da_bao_ql_xem is null loop
    if r.da_nhac_xem is null and r.tao_luc < now() - make_interval(hours => r.gio) then
      perform public.gui_thong_bao(r.hst, r.nguoi_lam_id, left('Phát sinh chưa xem sau ' || r.gio || ' giờ — ' || r.tieu_de, 500), r.ban_ghi_id);
      update public.ban_ghi_viec set da_nhac_xem = now() where id = r.id;
      n := n + 1;
    elsif r.da_nhac_xem is not null and r.tao_luc < now() - make_interval(hours => 2 * r.gio) then
      select tv.quan_ly_id into v_ql from public.thanh_vien tv
      where tv.nhan_vien_id = r.nguoi_lam_id and tv.cong_ty_id = r.ct and tv.quan_ly_id is not null and tv.quan_ly_id <> r.nguoi_lam_id
        and tv.tu_ngay <= v_nay and (tv.den_ngay is null or tv.den_ngay >= v_nay)
        and exists (select 1 from public.thanh_vien q where q.nhan_vien_id = tv.quan_ly_id and q.cong_ty_id = r.ct
                    and q.tu_ngay <= v_nay and (q.den_ngay is null or q.den_ngay >= v_nay))
      limit 1;
      if v_ql is not null then
        perform public.gui_thong_bao(r.hst, v_ql, left('Báo quản lý: phát sinh ' || (select ho_ten from public.nhan_vien where id = r.nguoi_lam_id)
          || ' chưa xem sau ' || 2 * r.gio || ' giờ — ' || r.tieu_de, 500), r.ban_ghi_id);
        n := n + 1;
      end if;
      update public.ban_ghi_viec set da_bao_ql_xem = now() where id = r.id;
    end if;
  end loop;
  return n;
end $$;

insert into public.schema_migrations (ten) values ('541_phat_sinh_deal_thang');
commit;
