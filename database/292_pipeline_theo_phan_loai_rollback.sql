-- Hoàn tác 292: thẻ ở pipeline theo loại về pipeline không loại rồi xoá các pipeline đó; hàm như 110 / 238 / 260 / 291; bỏ trường Phân loại của Lắp đặt.
begin;
drop trigger ldvc_nhan_phan_loai on public.ban_ghi_lien_ket;
drop function public.ldvc_nhan_phan_loai();
drop function public.tao_pipeline(uuid, uuid, uuid, text, text);

create or replace function public.pipeline_cua(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_pipeline
  where module_id = p_module and dang_hoat_dong
    and (cong_ty_id is null or (cong_ty_id = p_cong_ty and (khu_vuc_id is null or khu_vuc_id = p_khu_vuc)))
  order by khu_vuc_id is null, cong_ty_id is null
  limit 1
$$;

create or replace function public.ban_ghi_dung_pipeline() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_pl uuid; c public.module_buoc; d public.module_buoc;
begin
  if new.buoc_id is null then return new; end if;
  select * into c from public.module_buoc where id = new.buoc_id;
  if c.module_id is distinct from new.module_id then return new; end if;   -- bước khác module: chỗ khác kiểm, giữ như trước 110
  v_pl := public.pipeline_cua(new.module_id, new.cong_ty_id, new.khu_vuc_id);
  if v_pl is null or c.pipeline_id = v_pl then return new; end if;
  if tg_op = 'UPDATE' and new.cong_ty_id is not distinct from old.cong_ty_id and new.khu_vuc_id is not distinct from old.khu_vuc_id then
    -- chỉ đổi bước: ở lại pipeline đang đứng
    if new.buoc_id is not distinct from old.buoc_id
       or c.pipeline_id = (select pipeline_id from public.module_buoc where id = old.buoc_id) then return new; end if;
    raise exception 'Giai đoạn "%" không thuộc pipeline của thẻ', c.ten;
  end if;
  -- thẻ mới / đổi công ty / đổi khu vực → bước tương ứng ở pipeline đúng
  if tg_op = 'INSERT' and c.loai = 'bat_dau' then
    new.buoc_id := public.buoc_bat_dau(new.module_id, new.cong_ty_id, new.khu_vuc_id);
    return new;
  end if;
  select * into d from public.module_buoc where pipeline_id = v_pl and dang_hoat_dong and ma_chuan = c.ma_chuan;
  if c.loai in ('thang', 'huy') then
    if d.id is null or d.loai <> c.loai then
      raise exception 'Pipeline "%" không có giai đoạn kết thúc cùng mã "%" (%) — thêm giai đoạn đó rồi đổi lại',
        (select ten from public.module_pipeline where id = v_pl), c.ma_chuan, c.ten;
    end if;
  elsif d.id is null or d.loai in ('thang', 'huy') then
    d.id := public.buoc_bat_dau(new.module_id, new.cong_ty_id, new.khu_vuc_id);
  end if;
  new.buoc_id := d.id;
  return new;
end $$;
drop trigger dung_pipeline on public.ban_ghi;
create trigger dung_pipeline before insert or update of buoc_id, cong_ty_id, khu_vuc_id on public.ban_ghi
  for each row execute function public.ban_ghi_dung_pipeline();

create or replace function public.dua_the_ve_pipeline(p_module uuid, p_cong_ty uuid, p_ly_do text) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_n int;
begin
  perform set_config('app.ly_do', left(p_ly_do, 200), true);
  with can as (
    select b.id, o.ma_chuan, o.nhom, o.loai, public.pipeline_cua(b.module_id, b.cong_ty_id, b.khu_vuc_id) as pl
    from public.ban_ghi b join public.module_buoc o on o.id = b.buoc_id
    where b.module_id = p_module and b.cong_ty_id = p_cong_ty
  ), doi as (
    select c.id, coalesce(
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.ma_chuan = c.ma_chuan limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.nhom is not distinct from c.nhom and n.loai = c.loai order by n.thu_tu limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.nhom is not distinct from c.nhom and n.loai <> 'huy' order by n.thu_tu limit 1),
      (select n.id from public.module_buoc n where n.pipeline_id = c.pl and n.dang_hoat_dong and n.loai = 'bat_dau' limit 1)) as moi
    from can c
    where not exists (select 1 from public.module_buoc s where s.id = (select buoc_id from public.ban_ghi where id = c.id) and s.pipeline_id = c.pl and s.dang_hoat_dong)
  )
  update public.ban_ghi b set buoc_id = d.moi, cap_nhat_luc = now() from doi d where b.id = d.id and d.moi is not null and b.buoc_id is distinct from d.moi;
  get diagnostics v_n = row_count;
  return v_n;
end $$;

CREATE OR REPLACE FUNCTION public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n public.module_pipeline; v_id uuid; v_ten text; s record; v_dung text[];
begin
  select * into n from public.module_pipeline where id = p_nguon and dang_hoat_dong;
  if not found then raise exception 'Không có pipeline nguồn này'; end if;
  perform public.kiem_quan_tri_hst(n.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = n.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = n.module_id) then
    raise exception 'Công ty đích chưa dùng module này';
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  select id into v_id from public.module_pipeline where module_id = n.module_id and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc;
  if v_id = p_nguon then raise exception 'Nguồn và đích là cùng một pipeline'; end if;
  v_ten := left(coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)), 120);
  if v_id is null then
    insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten)
    values (n.module_id, n.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten) returning id into v_id;
  else
    update public.module_pipeline set dang_hoat_dong = true, ten = case when nullif(trim(p_ten), '') is not null then v_ten else ten end where id = v_id;
  end if;

  v_dung := array(select ma_chuan from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong);
  -- mã không còn trong nguồn → ngừng (thẻ đang ở đó được dời ở bước cuối)
  update public.module_buoc set dang_hoat_dong = false where pipeline_id = v_id and dang_hoat_dong and not (ma_chuan = any (v_dung));
  for s in select * from public.module_buoc where pipeline_id = p_nguon and dang_hoat_dong order by thu_tu loop
    update public.module_buoc set ten = s.ten, loai = s.loai, thu_tu = s.thu_tu, han_ngay = s.han_ngay, nhom = s.nhom, chuyen_sang = s.chuyen_sang,
      bat_han = s.bat_han, tao_lich_hen = s.tao_lich_hen, cho_tra_ve = s.cho_tra_ve, doanh_thu = s.doanh_thu, mau = s.mau,
      tao_san_xuat = s.tao_san_xuat, so_ngay_truoc_lap = s.so_ngay_truoc_lap
    where pipeline_id = v_id and dang_hoat_dong and ma_chuan = s.ma_chuan;
    if not found then
      insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                      bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap)
      values (s.module_id, s.he_sinh_thai_id, v_id, s.ten, s.loai, s.thu_tu, s.han_ngay, s.nhom, s.chuyen_sang, s.ma_chuan,
              s.bat_han, s.tao_lich_hen, s.cho_tra_ve, s.doanh_thu, s.mau, s.tao_san_xuat, s.so_ngay_truoc_lap);
    end if;
  end loop;
  perform public.dua_the_ve_pipeline(n.module_id, p_cong_ty, 'Áp pipeline chép từ "' || n.ten || '"');
  return v_id;
end $function$;

-- thẻ ở pipeline theo loại → pipeline không loại (dua_the_ve_pipeline bản 238), rồi xoá các pipeline theo loại
update public.module_pipeline set dang_hoat_dong = false where phan_loai is not null;
select public.dua_the_ve_pipeline(p.module_id, p.cong_ty_id, 'Hoàn tác 292') from (select distinct module_id, cong_ty_id from public.module_pipeline where phan_loai is not null) p;
delete from public.module_buoc_nguoi where buoc_id in (select s.id from public.module_buoc s join public.module_pipeline p on p.id = s.pipeline_id where p.phan_loai is not null);
delete from public.module_buoc where pipeline_id in (select id from public.module_pipeline where phan_loai is not null);
delete from public.module_pipeline where phan_loai is not null;
alter table public.module_pipeline drop constraint module_pipeline_cho_key, drop constraint module_pipeline_loai_cong_ty, drop column phan_loai;
alter table public.module_pipeline add constraint module_pipeline_module_id_cong_ty_id_khu_vuc_id_key unique nulls not distinct (module_id, cong_ty_id, khu_vuc_id);
drop function public.pipeline_cua_loai(uuid, uuid, uuid, text);

-- phan_loai_the như 291 (không qua phan_loai_cua)
create or replace function public.phan_loai_the(p_ban_ghi uuid) returns text
language sql stable security definer set search_path = '' as $$
  select nullif(b.truong ->> t.id::text, '') from public.ban_ghi b
  join public.module_truong t on t.module_id = b.module_id and t.ten = 'Phân loại'
  where b.id = p_ban_ghi order by t.thu_tu limit 1;
$$;
drop function public.phan_loai_cua(uuid, jsonb);

-- trường Phân loại của Lắp đặt (giá trị trên thẻ bỏ theo)
update public.ban_ghi b set truong = b.truong - t.id::text from public.module_truong t join public.module m on m.id = t.module_id
where m.ma = 'ldvc' and t.ten = 'Phân loại' and b.module_id = m.id and b.truong ? t.id::text;
delete from public.module_truong t using public.module m where m.id = t.module_id and m.ma = 'ldvc' and t.ten = 'Phân loại';
update public.module_mau set truong = (select coalesce(jsonb_agg(x), '[]') from jsonb_array_elements(truong) x where x ->> 'ten' <> 'Phân loại') where ma = 'ldvc';
commit;
