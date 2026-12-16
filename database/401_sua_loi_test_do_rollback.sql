-- Hoàn tác 401: thay_hang_hoa / kpi_nhat_ky_moi về quyền mặc định (mọi người gọi được — như trước 401); ds_tep_ban_ghi về thân 273;
--   bỏ trigger thêm loại Sự cố (loại đã thêm giữ nguyên — xoá tay nếu cần).
begin;
grant execute on function public.thay_hang_hoa(uuid, uuid) to public;
grant execute on function public.kpi_nhat_ky_moi() to public;
drop trigger them_loai_su_co on public.module;
drop function public.module_them_loai_su_co();

create or replace function public.ds_tep_ban_ghi(p_ban_ghi uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de,
      'chia_se_xuong', t.chia_se_xuong) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    where t.ban_ghi_id = p_ban_ghi);
end $$;

commit;
