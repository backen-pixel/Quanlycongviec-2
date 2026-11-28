-- HOÀN TÁC 150: bỏ số liệu CRM của báo cáo ngày (cột bcn.crm mất số đã chốt), trả bcn_json / bcn_luu về thân trước 150 (lấy từ DB, giống 027).
begin;

drop function public.bcn_crm_lich_su(uuid, uuid, date);
drop function public.bcn_crm_ma_tran(uuid, date, date);

CREATE OR REPLACE FUNCTION public.bcn_json(p_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with r as (select * from public.bcn where id = p_id),
  m as (select * from public.bcn_mau where id = (select mau_id from r)),
  den as (select least(now(), public.bcn_dau_ngay(r.ngay) + coalesce((select gio_ket_qua from m), time '16:45')) t from r)
  select to_jsonb(r) - 'he_sinh_thai_id' || jsonb_build_object(
    'ho_ten', (select ho_ten from public.nhan_vien where id = r.nhan_vien_id),
    'nhan_xet_boi_ten', (select ho_ten from public.nhan_vien where id = r.nhan_xet_boi),
    'mau', (select jsonb_build_object('id', m.id, 'ten', m.ten, 'gio_ke_hoach', m.gio_ke_hoach, 'gio_ket_qua', m.gio_ket_qua) from m),
    'sua_duoc', r.ngay >= public.bcn_hom_nay() - 1,
    'dong', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', d.id, 'phan', d.phan, 'nhan', d.nhan, 'rieng', d.muc_id is null,
        'module', (select ten from public.module where id = d.module_id), 'giai_doan', (select ten from public.module_buoc where id = d.buoc_id),
        'kieu_ket_qua', d.kieu_ket_qua, 'tu_dong_kh', d.module_id is not null, 'tu_dong_kq', d.kieu_ket_qua is not null,
        'ke_hoach', case when d.module_id is not null and r.kh_chot_luc is null
                         then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ke_hoach', d.module_id, d.buoc_id, null, now()) else d.ke_hoach end,
        'ket_qua', case when d.kieu_ket_qua is not null and r.kq_chot_luc is null
                        then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ket_qua', d.module_id, d.buoc_id, d.kieu_ket_qua, (select t from den)) else d.ket_qua end,
        'tam_tinh_kh', d.module_id is not null and r.kh_chot_luc is null,
        'tam_tinh_kq', d.kieu_ket_qua is not null and r.kq_chot_luc is null,
        'ke_hoach_ghi_chu', d.ke_hoach_ghi_chu, 'ket_qua_ghi_chu', d.ket_qua_ghi_chu)
      order by array_position(array['cong_viec', 'mai_dao', 'de_xuat'], d.phan), d.muc_id is null, d.thu_tu, d.nhan), '[]')
      from public.bcn_dong d where d.bcn_id = r.id))
  from r
$function$;

CREATE OR REPLACE FUNCTION public.bcn_luu(p_id uuid, p_dong jsonb, p_ghi_chu text DEFAULT NULL::text, p_nop boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r public.bcn; d jsonb; l public.bcn_dong; v_so numeric;
begin
  select * into r from public.bcn where id = p_id for update;
  if not found or r.nhan_vien_id is distinct from public.toi() then raise exception 'Không phải phiếu của bạn' using errcode = '42501'; end if;
  if r.ngay < public.bcn_hom_nay() - 1 then raise exception 'Phiếu ngày % đã khoá (chỉ sửa được hôm nay và hôm qua)', to_char(r.ngay, 'DD/MM/YYYY'); end if;
  for d in select x from jsonb_array_elements(coalesce(p_dong, '[]')) x loop
    if d ? 'id' then
      select * into l from public.bcn_dong where id = (d ->> 'id')::uuid and bcn_id = p_id;
      if not found then raise exception 'Dòng không thuộc phiếu này'; end if;
      if coalesce((d ->> 'xoa')::boolean, false) then
        if l.muc_id is not null then raise exception 'Chỉ xoá được dòng bạn tự thêm'; end if;
        delete from public.bcn_dong where id = l.id;
        continue;
      end if;
      if d ? 'ke_hoach' and l.module_id is not null then raise exception 'Kế hoạch "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      if d ? 'ket_qua' and l.kieu_ket_qua is not null then raise exception 'Kết quả "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      update public.bcn_dong set
        ke_hoach = case when d ? 'ke_hoach' then nullif(d ->> 'ke_hoach', '')::numeric else ke_hoach end,
        ket_qua = case when d ? 'ket_qua' then nullif(d ->> 'ket_qua', '')::numeric else ket_qua end,
        ke_hoach_ghi_chu = case when d ? 'ke_hoach_ghi_chu' then nullif(trim(d ->> 'ke_hoach_ghi_chu'), '') else ke_hoach_ghi_chu end,
        ket_qua_ghi_chu = case when d ? 'ket_qua_ghi_chu' then nullif(trim(d ->> 'ket_qua_ghi_chu'), '') else ket_qua_ghi_chu end,
        nhan = case when d ? 'nhan' and l.muc_id is null then trim(d ->> 'nhan') else nhan end
      where id = l.id;
    else
      if (select count(*) from public.bcn_dong where bcn_id = p_id and muc_id is null) >= 20 then raise exception 'Tối đa 20 dòng tự thêm'; end if;
      insert into public.bcn_dong (bcn_id, phan, nhan, thu_tu, ke_hoach, ket_qua, ke_hoach_ghi_chu, ket_qua_ghi_chu)
      values (p_id, d ->> 'phan', trim(d ->> 'nhan'), 1000, nullif(d ->> 'ke_hoach', '')::numeric, nullif(d ->> 'ket_qua', '')::numeric,
              nullif(trim(d ->> 'ke_hoach_ghi_chu'), ''), nullif(trim(d ->> 'ket_qua_ghi_chu'), ''));
    end if;
  end loop;
  update public.bcn set ghi_chu = coalesce(nullif(trim(p_ghi_chu), ''), case when p_ghi_chu is null then ghi_chu end),
    trang_thai = case when p_nop then 'da_nop' else trang_thai end,
    nop_luc = case when p_nop then coalesce(nop_luc, now()) else nop_luc end
  where id = p_id;
  return public.bcn_json(p_id);
end $function$;

drop function public.bcn_crm_so(uuid, uuid, date, timestamptz, boolean);
drop function public.bcn_la_crm(uuid, uuid);
drop function public.bcn_crm_module(uuid);
drop index public.kh_tin_nhan_nguoi_gui_idx;
drop index public.ban_ghi_viec_nguoi_xong_idx;
alter table public.bcn drop column crm;

delete from public.schema_migrations where ten = '150_bao_cao_ngay_crm';

commit;
