-- 255: TRANG GIAO VIỆC CRM (QLCV1 /crm/tasks "Công việc CRM" + /crm/assignments): mọi việc trên các thẻ của module ở một công ty.
--   ds_viec_nhom(p_cong_ty, p_module): như ds_phat_sinh (248) nhưng mọi việc — bỏ việc chờ giai đoạn / chờ lượt, việc khác bộ Lead/Deal (253),
--   thẻ ở cột huỷ / thua, việc đã xong quá 30 ngày; thêm giai đoạn của việc, chặn chuyển, úp báo giá, checklist, giám sát. Quyền theo thẻ.
--   nhac_viec_phat_sinh: nhắc được mọi việc (trước chỉ việc phát sinh); câu báo "nhắc việc «…»" / "nhắc việc phát sinh «…»".
--   Hoàn tác: 255_giao_viec_crm_rollback.sql.
begin;

CREATE FUNCTION public.ds_viec_nhom(p_cong_ty uuid, p_module uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'buoc', x.buoc, 'buoc_id', x.buoc_id, 'ket_thuc', x.ket_thuc,
      'giai_doan_viec', x.giai_doan_viec, 'chan_chuyen', x.chan_chuyen, 'up_bao_gia', x.up_bao_gia, 'so_check', jsonb_array_length(x.checklist),
      'so_check_xong', (select count(*) from jsonb_array_elements(x.checklist) m where (m ->> 'xong')::boolean),
      'giam_sat_id', x.giam_sat_id, 'giam_sat', (select n.ho_ten from public.nhan_vien n where n.id = x.giam_sat_id),
      'duoc_sua', x.duoc_sua,
      'duoc_doi', x.duoc_sua or x.nguoi_lam_id = v_toi or exists (select 1 from public.ban_ghi_viec_nguoi vn where vn.viec_id = x.id and vn.nhan_vien_id = v_toi))
      order by x.xong_luc is not null, x.han nulls last, x.han_gio nulls last, x.tao_luc), '[]')
    from (
      select v.*, b.so, b.tieu_de as the, mb.ten as buoc, b.buoc_id, b.ket_thuc_luc is not null as ket_thuc, l.ten as loai, l.co_phi,
             (select g.ten from public.module_buoc g where g.module_id = b.module_id and g.ma_chuan = v.ma_chuan order by g.thu_tu limit 1) as giai_doan_viec,
             public.co_quyen_ban_ghi(b.id, 'sua') as duoc_sua
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      left join public.module_phat_sinh_loai l on l.id = v.ps_loai_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.da_xoa_luc is null and coalesce(mb.loai, '') <> 'huy'
        and not v.cho_giai_doan and not v.cho_luot and public.viec_dung_bo(b.id, v.ma_chuan, v.ps_nguon)
        and (v.xong_luc is null or v.xong_luc > now() - interval '30 days')
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.xong_luc is not null, v.han nulls last, v.han_gio nulls last, v.tao_luc
      limit 1000) x);
end $function$;
revoke all on function public.ds_viec_nhom(uuid, uuid) from public, anon;
grant execute on function public.ds_viec_nhom(uuid, uuid) to authenticated;

CREATE OR REPLACE FUNCTION public.nhac_viec_phat_sinh(p_viec uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_toi uuid := public.toi(); v_ten text; v_loai text; v public.ban_ghi_viec; b public.ban_ghi; v_nd text; v_so int := 0; n uuid;
  v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select * into v from public.ban_ghi_viec where id = p_viec;
  if v.id is null then raise exception 'Không có việc này'; end if;
  v_loai := case when v.ps_nguon is not null then 'việc phát sinh' else 'việc' end;   -- 255: nhắc được mọi việc (trang Giao việc)
  if not public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem') then raise exception 'Không có quyền với thẻ này' using errcode = '42501'; end if;
  if v.xong_luc is not null then raise exception 'Việc đã xong, không cần nhắc'; end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  v_nd := v_ten || ' nhắc ' || v_loai || ' «' || v.tieu_de || '» — ' || public.nhan_ban_ghi(b)
    || case when v.han < v_nay then ' — quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
            when v.han is not null then ' — hạn ' || to_char(v.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(v.han_gio, 'HH24:MI'), '') else '' end;
  for n in select distinct x from unnest(array[v.nguoi_lam_id] || array(select vn.nhan_vien_id from public.ban_ghi_viec_nguoi vn where vn.viec_id = v.id)) x
           where x is not null and x <> v_toi loop
    -- mỗi người một lần / 10 phút cho cùng việc (bấm liên tục không dội thông báo)
    if not exists (select 1 from public.thong_bao t where t.nhan_vien_id = n and t.ban_ghi_id = b.id and t.tao_luc > now() - interval '10 minutes'
                   and t.noi_dung like '% nhắc ' || v_loai || ' «' || replace(replace(v.tieu_de, '%', '\%'), '_', '\_') || '»%') then
      perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_nd, b.id);
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $function$;

commit;
