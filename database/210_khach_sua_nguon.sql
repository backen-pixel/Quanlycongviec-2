-- 210: SỬA NGUỒN CỦA KHÁCH (docs/17 gói A) — nhánh sửa của luu_doi_tac nhận thêm "nguon" (nhánh thêm đã nhận từ 029).
--   Nguồn mới phải có trong danh mục Cài đặt → Nguồn (module_nguon) của hệ sinh thái; gửi null / '' = bỏ nguồn; không gửi = giữ.
--   Nhánh thêm: nguồn gửi kèm cũng phải có trong danh mục (POST /khach-hang nay nhận "nguon"); không gửi → 'nhap_tay' như cũ.
--   Khi sửa, danh mục dò theo hệ sinh thái của CHÍNH KHÁCH, không theo p_cong_ty — gửi công ty của hệ sinh thái khác
--   không dò được danh mục nguồn của họ qua câu báo lỗi.
--   luu_doi_tac dựng lại từ thân đang chạy (190). Quyền giữ nguyên (sua_duoc_doi_tac).
--   Hoàn tác: 210_khach_sua_nguon_rollback.sql.
begin;

CREATE OR REPLACE FUNCTION public.luu_doi_tac(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.cong_ty; d public.doi_tac; cu public.doi_tac; v_id uuid := p_id;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  if not found then raise exception 'Không có công ty này'; end if;
  d := jsonb_populate_record(null::public.doi_tac, p_du_lieu);
  if v_id is null then
    if not (c.he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.dang_lam_o(p_cong_ty)) then
      raise exception 'Không thuộc công ty này' using errcode = '42501';
    end if;
    d.nguon := nullif(trim(d.nguon), '');
    if d.nguon is not null and not exists (select 1 from public.module_nguon n where n.he_sinh_thai_id = c.he_sinh_thai_id and n.ma = d.nguon) then
      raise exception 'Nguồn không có trong danh mục Cài đặt → Nguồn';
    end if;
    insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi, ma_so_thue, ten_cong_ty)
    values (c.he_sinh_thai_id, p_cong_ty, coalesce(d.loai, 'khach'), d.ten, public.chuan_sdt(d.sdt), d.email, d.dia_chi, d.ghi_chu,
            coalesce(d.nguon, 'nhap_tay'), public.toi(), nullif(trim(d.ma_so_thue), ''), nullif(trim(d.ten_cong_ty), ''))
    returning id into v_id;
  else
    if not public.sua_duoc_doi_tac(v_id) then raise exception 'Không có quyền sửa khách này' using errcode = '42501'; end if;
    -- 210: nguồn mới (khác nguồn đang có) phải nằm trong danh mục nguồn của hệ sinh thái
    select * into cu from public.doi_tac where id = v_id;
    d.nguon := nullif(trim(d.nguon), '');
    if d.nguon is not null and d.nguon is distinct from cu.nguon
       and not exists (select 1 from public.module_nguon n where n.he_sinh_thai_id = cu.he_sinh_thai_id and n.ma = d.nguon) then
      raise exception 'Nguồn không có trong danh mục Cài đặt → Nguồn';
    end if;
    update public.doi_tac set loai = coalesce(d.loai, loai), ten = coalesce(d.ten, ten),
      sdt = case when p_du_lieu ? 'sdt' then public.chuan_sdt(d.sdt) else sdt end,
      email = case when p_du_lieu ? 'email' then d.email else email end,
      dia_chi = case when p_du_lieu ? 'dia_chi' then d.dia_chi else dia_chi end,
      ghi_chu = case when p_du_lieu ? 'ghi_chu' then d.ghi_chu else ghi_chu end,
      nguon = case when p_du_lieu ? 'nguon' then d.nguon else nguon end,
      ma_so_thue = case when p_du_lieu ? 'ma_so_thue' then nullif(trim(d.ma_so_thue), '') else ma_so_thue end,
      ten_cong_ty = case when p_du_lieu ? 'ten_cong_ty' then nullif(trim(d.ten_cong_ty), '') else ten_cong_ty end,
      cap_nhat_luc = now()
    where id = v_id and cong_ty_id = p_cong_ty;
    if not found then raise exception 'Khách không thuộc công ty này'; end if;
  end if;
  return v_id;
end $function$;

insert into public.schema_migrations (ten) values ('210_khach_sua_nguon');
commit;
