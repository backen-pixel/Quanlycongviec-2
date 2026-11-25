-- HOÀN TÁC 140: bỏ mẫu việc theo giai đoạn (mất cấu hình mẫu; việc đã sinh vẫn còn trên thẻ, mất mô tả và dấu "từ mẫu").
begin;

drop trigger sinh_viec_mau on public.ban_ghi;
drop function public.sinh_viec_mau();
drop function public.bu_viec_mau(uuid);
drop function public.dem_viec_mau_thieu(uuid);
drop function public.sinh_viec_tu_mau(uuid);

create or replace function public.ds_viec_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id where v.ban_ghi_id = p_ban_ghi);
end $$;

alter table public.ban_ghi_viec drop constraint ban_ghi_viec_mau_uq, drop column mau_id, drop column mo_ta;
drop function public.xoa_viec_mau(uuid);
drop function public.luu_viec_mau(uuid, uuid, jsonb);
drop table public.module_viec_mau;

delete from public.schema_migrations where ten = '140_mau_viec_giai_doan';
commit;
