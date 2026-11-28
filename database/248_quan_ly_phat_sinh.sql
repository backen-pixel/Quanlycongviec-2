-- 248: TRANG QUẢN LÝ PHÁT SINH (QLCV1 CrmPhatSinhPage → PrivateDealInbox): mọi việc phát sinh (ban_ghi_viec có ps_nguon, 245)
--   trên các thẻ của một module ở một công ty, gom một danh sách để xem theo hạn / trạng thái / thẻ / lịch, đổi trạng thái, dời hạn, nhắc.
--   ds_phat_sinh(p_cong_ty, p_module): chỉ thẻ người xem được (co_quyen_ban_ghi 'xem'), bỏ thẻ đã xoá (244); cả việc đã xong
--     (trang tự lọc); tối đa 1000 việc, chưa xong trước rồi theo hạn. duoc_doi = đổi được trạng thái (quyền sửa thẻ, hoặc là người làm /
--     cùng làm — như luu_viec_ban_ghi 245); duoc_sua = sửa được việc (dời hạn) = quyền sửa thẻ.
--   nhac_viec_phat_sinh(p_viec): báo người làm + cùng làm (trừ người bấm); mỗi người tối đa một lần / 10 phút cho cùng việc (như QLCV1).
begin;

create function public.ds_phat_sinh(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'mo_ta', x.mo_ta, 'han', x.han, 'han_gio', to_char(x.han_gio, 'HH24:MI'), 'uu_tien', x.uu_tien,
      'xong', x.xong_luc is not null, 'xong_luc', x.xong_luc, 'bat_dau_luc', x.bat_dau_luc, 'tao_luc', x.tao_luc,
      'tao_boi_id', x.tao_boi, 'tao_boi', (select n.ho_ten from public.nhan_vien n where n.id = x.tao_boi),
      'ps_nguon', x.ps_nguon, 'ps_khoi', x.ps_khoi, 'ps_khoi_loi', x.ps_khoi_loi, 'ps_loai_id', x.ps_loai_id, 'ps_loai', x.loai, 'co_phi', x.co_phi,
      'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = x.phong_ban_id),
      'nguoi_lam_id', x.nguoi_lam_id, 'nguoi_lam', (select n.ho_ten from public.nhan_vien n where n.id = x.nguoi_lam_id),
      'nguoi_cung', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ho_ten', n.ho_ten) order by n.ho_ten), '[]')
                     from public.ban_ghi_viec_nguoi vn join public.nhan_vien n on n.id = vn.nhan_vien_id where vn.viec_id = x.id),
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'buoc', x.buoc, 'ket_thuc', x.ket_thuc,
      'duoc_sua', x.duoc_sua,
      'duoc_doi', x.duoc_sua or x.nguoi_lam_id = v_toi or exists (select 1 from public.ban_ghi_viec_nguoi vn where vn.viec_id = x.id and vn.nhan_vien_id = v_toi))
      order by x.xong_luc is not null, x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.*, b.so, b.tieu_de as the, mb.ten as buoc, b.ket_thuc_luc is not null as ket_thuc, l.ten as loai, l.co_phi,
             public.co_quyen_ban_ghi(b.id, 'sua') as duoc_sua
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      left join public.module_phat_sinh_loai l on l.id = v.ps_loai_id
      where v.ps_nguon is not null and b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.da_xoa_luc is null
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.xong_luc is not null, v.han nulls last, v.han_gio nulls last, v.tao_luc
      limit 1000) x);
end $$;

create function public.nhac_viec_phat_sinh(p_viec uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_ten text; v public.ban_ghi_viec; b public.ban_ghi; v_nd text; v_so int := 0; n uuid;
  v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select * into v from public.ban_ghi_viec where id = p_viec;
  if v.id is null or v.ps_nguon is null then raise exception 'Không có việc phát sinh này'; end if;
  if not public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem') then raise exception 'Không có quyền với thẻ này' using errcode = '42501'; end if;
  if v.xong_luc is not null then raise exception 'Việc đã xong, không cần nhắc'; end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  v_nd := v_ten || ' nhắc việc phát sinh «' || v.tieu_de || '» — ' || public.nhan_ban_ghi(b)
    || case when v.han < v_nay then ' — quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
            when v.han is not null then ' — hạn ' || to_char(v.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(v.han_gio, 'HH24:MI'), '') else '' end;
  for n in select distinct x from unnest(array[v.nguoi_lam_id] || array(select vn.nhan_vien_id from public.ban_ghi_viec_nguoi vn where vn.viec_id = v.id)) x
           where x is not null and x <> v_toi loop
    -- mỗi người một lần / 10 phút cho cùng việc (bấm liên tục không dội thông báo)
    if not exists (select 1 from public.thong_bao t where t.nhan_vien_id = n and t.ban_ghi_id = b.id and t.tao_luc > now() - interval '10 minutes'
                   and t.noi_dung like '% nhắc việc phát sinh «' || replace(replace(v.tieu_de, '%', '\%'), '_', '\_') || '»%') then
      perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_nd, b.id);
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $$;

revoke execute on function public.ds_phat_sinh(uuid, uuid) from public, anon;
grant execute on function public.ds_phat_sinh(uuid, uuid) to authenticated;
revoke execute on function public.nhac_viec_phat_sinh(uuid) from public, anon;
grant execute on function public.nhac_viec_phat_sinh(uuid) to authenticated;

commit;
