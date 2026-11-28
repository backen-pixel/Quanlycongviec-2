-- Hoàn tác 265: trả ds_phat_sinh về bản 248 (bắt buộc p_module, chỉ thẻ của một module ở một công ty).
begin;

drop function public.ds_phat_sinh(uuid, uuid);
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

revoke execute on function public.ds_phat_sinh(uuid, uuid) from public, anon;
grant execute on function public.ds_phat_sinh(uuid, uuid) to authenticated;

commit;
