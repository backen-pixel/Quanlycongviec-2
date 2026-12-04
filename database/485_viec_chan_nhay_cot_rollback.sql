-- Hoàn tác 485: bỏ trigger chặn nhảy cột qua việc chặn, trả thân 245 của viec_chan. Không mất dữ liệu.
begin;

drop trigger if exists chan_nhay_viec on public.ban_ghi;
drop function if exists public.chan_nhay_viec();

CREATE OR REPLACE FUNCTION public.viec_chan(p_ban_ghi uuid, p_buoc uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; cu public.module_buoc;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select * into b from public.ban_ghi where id = p_ban_ghi;
  select * into cu from public.module_buoc where id = b.buoc_id;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id;
  if d.id is null or d.loai = 'huy' or not coalesce(d.loai = 'thang' or d.thu_tu > cu.thu_tu, false) then return '[]'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'can_minh_chung', v.can_minh_chung, 'loai_tep', v.loai_tep,
      'co_minh_chung', v.ket_qua is not null or exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id),
      'form', v.form, 'form_du_lieu', v.form_du_lieu,
      'ps_nguon', v.ps_nguon, 'ps_khoi', v.ps_khoi, 'ps_khoi_loi', v.ps_khoi_loi, 'ps_loai_id', v.ps_loai_id,
      'ps_loai', (select l.ten from public.module_phat_sinh_loai l where l.id = v.ps_loai_id),
      'phong_ban_id', v.phong_ban_id, 'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = v.phong_ban_id), 'bat_dau_luc', v.bat_dau_luc) order by v.tao_luc), '[]')   -- 245
    from public.ban_ghi_viec v
    where v.ban_ghi_id = p_ban_ghi and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan);
end $function$;

drop function if exists public.ma_bo_qua(uuid, uuid);

delete from public.schema_migrations where ten = '485_viec_chan_nhay_cot';

commit;
