-- Hoàn tác 264: trả ds_ban_ghi, bỏ hàm, bảng, quyền, vai trò Thu mua – Kho (chỉ khi chưa ai giữ vai trò).
begin;

do $$ begin
  if exists (select 1 from public.thanh_vien where vai_tro in ('mua_hang', 'thu_kho')) then
    raise exception 'Còn người giữ vai trò Mua hàng / Thủ kho — đổi vai trò trước khi hoàn tác';
  end if;
end $$;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'han_gio', to_char(b.han_gio, 'HH24:MI'), 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', case when v_ma = 'san_xuat' then null else d.sdt end, 'dia_chi', d.dia_chi,
      'ly_do_ket_thuc', b.ly_do_ket_thuc, 'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc,
      -- 260: ngày lắp, tiếp nhận; thẻ Sản xuất: [việc xong, tổng việc] cho % tiến độ, tu_crm = sinh từ deal (chưa tiếp nhận thì nổi bật)
      'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'tiep_nhan_luc', b.tiep_nhan_luc,   -- 262: ngày giao (Lắp đặt)
      'viec', case when v_ma in ('san_xuat', 'ldvc') then (select jsonb_build_array(count(*) filter (where x.xong_luc is not null), count(*)) from public.ban_ghi_viec x where x.ban_ghi_id = b.id) end,
      -- 262: tu_crm = thẻ nhận bàn giao từ khâu trước (Sản xuất ← deal, Lắp đặt ← Sản xuất) — chưa tiếp nhận thì nổi bật
      'tu_crm', case when v_ma in ('san_xuat', 'ldvc') then exists (select 1 from public.ban_ghi_lien_ket lk where lk.dich_id = b.id) end) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$;

drop function public.tra_vat_tu_cho(); drop function public.tra_ton_kho(); drop function public.so_kho(uuid, uuid, uuid); drop function public.ton_kho(uuid, uuid);
drop function public.kiem_ke_kho(uuid, uuid, numeric, text); drop function public.xuat_kho(uuid, jsonb, uuid, text); drop function public.nhan_hang_don_mua(uuid, uuid, jsonb);
drop function public.doi_trang_thai_don_mua(uuid, text, text); drop function public.ds_don_mua(uuid); drop function public.chi_tiet_don_mua(uuid);
drop function public.luu_don_mua(uuid, uuid, jsonb); drop function public.ds_yeu_cau_cho_mua(uuid); drop function public.huy_yeu_cau_vat_tu(uuid, text);
drop function public.ds_yeu_cau_vat_tu(uuid); drop function public.tao_yeu_cau_vat_tu(uuid, jsonb); drop function public.luu_kho(uuid, uuid, jsonb);
drop function public.ds_kho(uuid); drop function public.luu_ncc(uuid, uuid, jsonb); drop function public.ds_ncc(uuid);
drop function public.ma_don_mua(int); drop function public.ton_mot(uuid, uuid); drop function public.hang_cua_ct(uuid, uuid);
drop function public.nguoi_co_quyen(uuid, text); drop function public.kiem_quyen_ct(uuid, text, text);

drop table public.kho_phat_sinh; drop function public.chan_sua_so_kho();
drop table public.don_mua_dong; drop table public.yeu_cau_vat_tu; drop table public.don_mua; drop table public.kho; drop table public.nha_cung_cap;

delete from public.vai_tro_quyen where vai_tro in ('mua_hang', 'thu_kho') or quyen like 'thu_mua.%' or quyen like 'kho.%';
delete from public.vai_tro where ma in ('mua_hang', 'thu_kho');
delete from public.vai_tro_quyen_mau where vai_tro in ('mua_hang', 'thu_kho') or quyen like 'thu_mua.%' or quyen like 'kho.%';
delete from public.vai_tro_mau where ma in ('mua_hang', 'thu_kho');
delete from public.quyen_rieng where quyen like 'thu_mua.%' or quyen like 'kho.%';
delete from public.quyen where ma like 'thu_mua.%' or ma like 'kho.%';

commit;
