-- Hoàn tác 410: nhac_han_crm về thân 404, bỏ dat_nguong_nhac, hai cột ngưỡng, các loại nhắc mới (xoá dấu đã gửi của các loại đó).
begin;
drop function if exists public.dat_nguong_nhac(uuid, int, int);
delete from public.nhac_da_gui where loai in ('pm_the_sap_han', 'leo_thang', 'chua_tiep_nhan', 'pm_chua_tiep_nhan', 'tom_tat_pm');
alter table public.nhac_da_gui drop constraint nhac_da_gui_loai_check;
alter table public.nhac_da_gui add constraint nhac_da_gui_loai_check
  check (loai in ('the_sap_han', 'the_qua_han', 'viec_sap_han', 'viec_qua_han', 'cham_soc', 'pm_the_qua_han'));
alter table public.module drop column leo_thang_ngay, drop column tiep_nhan_gio;
CREATE OR REPLACE FUNCTION public.nhac_han_crm()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_gio time := (now() at time zone 'Asia/Ho_Chi_Minh')::time;
  v_so int := 0; r record;
begin
  for r in
    with ung as (
      -- 241: hạn có giờ — hôm nay đã qua giờ hạn tính là quá hạn (lần nhắc "quá hạn" riêng với "đến hạn hôm nay")
      select b.id as doi_tuong_id, case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'the_qua_han' else 'the_sap_han' end as loai,
             b.han_chot as ngay, b.he_sinh_thai_id as hst, b.phu_trach_id as nv, b.id as bg,
             case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'Thẻ quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                  when b.han_chot = v_nay then 'Thẻ đến hạn hôm nay' else 'Thẻ đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(b.han_gio, 'HH24:MI'), '') || ': ' || public.nhan_ban_ghi(b) as nd
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('crm', 'san_xuat', 'ldvc')   -- 404: thêm thẻ Sản xuất / Lắp đặt
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.phu_trach_id is not null and b.han_chot between v_nay - 7 and v_nay + 1
      union all
      -- 404: thẻ Sản xuất / Lắp đặt quá hạn → báo PM (phụ trách deal gốc), mở deal; chỉ tên thẻ + ngày, không việc, không khách
      select b.id, 'pm_the_qua_han', b.han_chot, b.he_sinh_thai_id, d.phu_trach_id, d.id,
             'Dự án ' || public.nhan_ban_ghi(d) || ': thẻ ' || m.ten || ' quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY') || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
      join public.ban_ghi d on d.id = public.the_deal_goc(b.id)
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and d.da_xoa_luc is null and d.phu_trach_id is not null
        and d.phu_trach_id is distinct from b.phu_trach_id
        and (b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio)) and b.han_chot >= v_nay - 7
      union all
      -- người làm chính (doi_tuong_id = việc) và từng người cùng làm (doi_tuong_id = dòng ban_ghi_viec_nguoi của họ)
      select coalesce(n.id, v.id), case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id,
             coalesce(n.nhan_vien_id, v.nguoi_lam_id), b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(v.han_gio, 'HH24:MI'), '')
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      cross join lateral (select null::uuid as id, null::uuid as nhan_vien_id
                          union all select x.id, x.nhan_vien_id from public.ban_ghi_viec_nguoi x where x.viec_id = v.id) n
      where v.xong_luc is null and b.ket_thuc_luc is null and b.da_xoa_luc is null and v.han between v_nay - 7 and v_nay + 1
        and coalesce(n.nhan_vien_id, v.nguoi_lam_id) is not null and public.viec_dung_bo(b.id, v.ma_chuan, v.ps_nguon)   -- 253
      union all
      -- như ds_cham_soc (081): hoạt động cuối = muộn nhất của (cập nhật thẻ, vào Khách, lần chăm sóc, bình luận)
      select b.id, 'cham_soc', (x.cuoi at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Khách cần chăm sóc (' || floor(extract(epoch from now() - x.cuoi) / 86400)::int || ' ngày chưa có hoạt động): ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b
      join public.module m on m.id = b.module_id
      join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
      cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc,
        (select max(c.luc) from public.ban_ghi_cham_soc c where c.ban_ghi_id = b.id),
        (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
      where b.phu_trach_id is not null and b.da_xoa_luc is null and x.cuoi <= now() - make_interval(days => m.cham_soc_ngay)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

revoke execute on function public.nhac_han_crm() from public, anon, authenticated;
grant execute on function public.nhac_han_crm() to service_role;

commit;
