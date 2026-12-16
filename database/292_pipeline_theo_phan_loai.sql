-- 292: PIPELINE THEO PHÂN LOẠI + PHÂN LOẠI CHO LẮP ĐẶT (QLCV1: cột xưởng theo công ty + loại xưởng — tủ bếp, cửa, cánh kính…)
--   1. module_pipeline.phan_loai: pipeline riêng của (công ty, khu vực, phân loại); trống = mọi loại. Phân loại chỉ ở pipeline của công ty.
--      pipeline_cua (110) chỉ xét pipeline KHÔNG phân loại → ~40 chỗ gọi cũ (chọn cột bắt đầu khi tạo thẻ) giữ nguyên;
--      trigger lưới an toàn dung_pipeline (110) chọn theo pipeline_cua_loai: đúng loại > mọi loại, rồi khu vực > công ty > mặc định —
--      thẻ mới đã có "Phân loại" (bàn giao Sản xuất ghi trường lúc tạo) / đổi phân loại → sang bước cùng mã ở pipeline của loại.
--      tao_pipeline(…, p_phan_loai) 5 tham số; dua_the_ve_pipeline (238) theo loại; sao_chep_pipeline (238) chỉ chép tới chỗ không loại.
--   2. Lắp đặt có trường "Phân loại" (không bắt buộc, lựa chọn như Sản xuất cùng HST). Thẻ Lắp đặt nối từ thẻ Sản xuất (tay:ldvc)
--      chưa có loại → nhận loại của thẻ Sản xuất; thẻ vừa tạo trong cùng giao dịch thì sinh lại bộ việc (291: bộ theo loại).
--   Hoàn tác: 292_pipeline_theo_phan_loai_rollback.sql.
begin;

-- ═════════════ 1. Pipeline có phân loại ═════════════
alter table public.module_pipeline
  add column phan_loai text constraint module_pipeline_phan_loai_check check (phan_loai is null or length(trim(phan_loai)) between 1 and 100),
  add constraint module_pipeline_loai_cong_ty check (phan_loai is null or cong_ty_id is not null);
alter table public.module_pipeline drop constraint module_pipeline_module_id_cong_ty_id_khu_vuc_id_key;
alter table public.module_pipeline add constraint module_pipeline_cho_key unique nulls not distinct (module_id, cong_ty_id, khu_vuc_id, phan_loai);

-- phân loại theo giá trị trường của thẻ — dùng được trong trigger BEFORE (dòng chưa ghi)
create function public.phan_loai_cua(p_module uuid, p_truong jsonb) returns text
language sql stable security definer set search_path = '' as $$
  select nullif(p_truong ->> t.id::text, '') from public.module_truong t
  where t.module_id = p_module and t.ten = 'Phân loại' order by t.thu_tu limit 1;
$$;
create or replace function public.phan_loai_the(p_ban_ghi uuid) returns text
language sql stable security definer set search_path = '' as $$
  select public.phan_loai_cua(b.module_id, b.truong) from public.ban_ghi b where b.id = p_ban_ghi;
$$;
revoke all on function public.phan_loai_cua(uuid, jsonb), public.phan_loai_the(uuid) from public, anon, authenticated;

create or replace function public.pipeline_cua(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_pipeline
  where module_id = p_module and dang_hoat_dong and phan_loai is null
    and (cong_ty_id is null or (cong_ty_id = p_cong_ty and (khu_vuc_id is null or khu_vuc_id = p_khu_vuc)))
  order by khu_vuc_id is null, cong_ty_id is null
  limit 1
$$;
create function public.pipeline_cua_loai(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_phan_loai text) returns uuid
language sql stable set search_path = '' as $$
  select id from public.module_pipeline
  where module_id = p_module and dang_hoat_dong and (phan_loai is null or phan_loai = p_phan_loai)
    and (cong_ty_id is null or (cong_ty_id = p_cong_ty and (khu_vuc_id is null or khu_vuc_id = p_khu_vuc)))
  order by phan_loai is null, khu_vuc_id is null, cong_ty_id is null
  limit 1
$$;

-- lưới an toàn (110) + phân loại: thẻ mới / đổi công ty / khu vực / phân loại → bước cùng mã ở pipeline đúng
create or replace function public.ban_ghi_dung_pipeline() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_pl uuid; c public.module_buoc; d public.module_buoc; v_loai text;
begin
  if new.buoc_id is null then return new; end if;
  select * into c from public.module_buoc where id = new.buoc_id;
  if c.module_id is distinct from new.module_id then return new; end if;   -- bước khác module: chỗ khác kiểm, giữ như trước 110
  v_loai := public.phan_loai_cua(new.module_id, new.truong);
  v_pl := public.pipeline_cua_loai(new.module_id, new.cong_ty_id, new.khu_vuc_id, v_loai);
  if v_pl is null or c.pipeline_id = v_pl then return new; end if;
  if tg_op = 'UPDATE' and new.cong_ty_id is not distinct from old.cong_ty_id and new.khu_vuc_id is not distinct from old.khu_vuc_id
     and v_loai is not distinct from public.phan_loai_cua(old.module_id, old.truong) then
    -- chỉ đổi bước: ở lại pipeline đang đứng
    if new.buoc_id is not distinct from old.buoc_id
       or c.pipeline_id = (select pipeline_id from public.module_buoc where id = old.buoc_id) then return new; end if;
    raise exception 'Giai đoạn "%" không thuộc pipeline của thẻ', c.ten;
  end if;
  if tg_op = 'INSERT' and c.loai = 'bat_dau' then
    new.buoc_id := coalesce((select id from public.module_buoc where pipeline_id = v_pl and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1), new.buoc_id);
    return new;
  end if;
  select * into d from public.module_buoc where pipeline_id = v_pl and dang_hoat_dong and ma_chuan = c.ma_chuan;
  if c.loai in ('thang', 'huy') then
    if d.id is null or d.loai <> c.loai then
      raise exception 'Pipeline "%" không có giai đoạn kết thúc cùng mã "%" (%) — thêm giai đoạn đó rồi đổi lại',
        (select ten from public.module_pipeline where id = v_pl), c.ma_chuan, c.ten;
    end if;
  elsif d.id is null or d.loai in ('thang', 'huy') then
    d.id := coalesce((select id from public.module_buoc where pipeline_id = v_pl and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1), new.buoc_id);
  end if;
  new.buoc_id := d.id;
  return new;
end $$;
drop trigger dung_pipeline on public.ban_ghi;
create trigger dung_pipeline before insert or update of buoc_id, cong_ty_id, khu_vuc_id, truong on public.ban_ghi
  for each row execute function public.ban_ghi_dung_pipeline();

-- dời thẻ về pipeline đúng (238) — theo phân loại của thẻ
create or replace function public.dua_the_ve_pipeline(p_module uuid, p_cong_ty uuid, p_ly_do text) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_n int;
begin
  perform set_config('app.ly_do', left(p_ly_do, 200), true);
  with can as (
    select b.id, o.ma_chuan, o.nhom, o.loai,
      public.pipeline_cua_loai(b.module_id, b.cong_ty_id, b.khu_vuc_id, public.phan_loai_cua(b.module_id, b.truong)) as pl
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

-- tạo pipeline riêng (thân 260) + phân loại: chép pipeline đang áp cho (chỗ, loại), thẻ đang ở chỗ + loại đó sang bước cùng mã
create function public.tao_pipeline(p_module uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text, p_phan_loai text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare m public.module; v_nguon uuid; v_id uuid; v_ten text; v_pl text := nullif(trim(p_phan_loai), '');
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = m.he_sinh_thai_id) then
    raise exception 'Công ty không thuộc hệ sinh thái của module';
  end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = p_module) then
    raise exception 'Công ty chưa dùng module "%"', m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty này';
  end if;
  if v_pl is not null and not exists (select 1 from public.module_truong t where t.module_id = p_module and t.ten = 'Phân loại' and t.lua_chon ? v_pl) then
    raise exception 'Phân loại không có trong trường "Phân loại"';
  end if;
  if exists (select 1 from public.module_pipeline where module_id = p_module and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc
             and phan_loai is not distinct from v_pl) then
    raise exception 'Chỗ này đã có pipeline riêng — sửa pipeline đó';
  end if;
  v_nguon := public.pipeline_cua_loai(p_module, p_cong_ty, p_khu_vuc, v_pl);
  v_ten := left(concat_ws(' · ', coalesce(nullif(trim(p_ten), ''), (select ten from public.khu_vuc where id = p_khu_vuc), (select ten from public.cong_ty where id = p_cong_ty)),
    case when nullif(trim(p_ten), '') is null then v_pl end), 120);
  insert into public.module_pipeline (module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten, phan_loai)
  values (p_module, m.he_sinh_thai_id, p_cong_ty, p_khu_vuc, v_ten, v_pl) returning id into v_id;
  insert into public.module_buoc (module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan,
                                  bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap, tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm)
  select module_id, he_sinh_thai_id, v_id, ten, loai, row_number() over (order by thu_tu), han_ngay, nhom, chuyen_sang, ma_chuan,
         bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap, tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm
  from public.module_buoc where pipeline_id = v_nguon and dang_hoat_dong;
  perform set_config('app.ly_do', 'Sang pipeline riêng "' || v_ten || '"', true);
  update public.ban_ghi b set buoc_id = n.id, cap_nhat_luc = now()
  from public.module_buoc o, public.module_buoc n
  where o.id = b.buoc_id and o.pipeline_id = v_nguon and n.pipeline_id = v_id and n.ma_chuan = o.ma_chuan
    and b.module_id = p_module and b.cong_ty_id = p_cong_ty and (p_khu_vuc is null or b.khu_vuc_id = p_khu_vuc)
    and public.pipeline_cua_loai(b.module_id, b.cong_ty_id, b.khu_vuc_id, public.phan_loai_cua(b.module_id, b.truong)) = v_id;
  return v_id;
end $$;
revoke all on function public.tao_pipeline(uuid, uuid, uuid, text, text) from public, anon;
grant execute on function public.tao_pipeline(uuid, uuid, uuid, text, text) to authenticated;

-- sao chép pipeline (thân 260): đích là chỗ KHÔNG phân loại (pipeline theo loại tạo bằng tao_pipeline rồi sửa giai đoạn)
create or replace function public.sao_chep_pipeline(p_nguon uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ten text) returns uuid
language plpgsql security definer set search_path = '' as $$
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
  select id into v_id from public.module_pipeline where module_id = n.module_id and cong_ty_id = p_cong_ty and khu_vuc_id is not distinct from p_khu_vuc
    and phan_loai is null;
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
end $$;

-- ═════════════ 2. Lắp đặt có "Phân loại", nhận theo thẻ Sản xuất ═════════════
insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, bat_buoc, thu_tu)
select l.id, l.he_sinh_thai_id, 'Phân loại', 'chon_mot',
       coalesce((select t.lua_chon from public.module s join public.module_truong t on t.module_id = s.id and t.ten = 'Phân loại'
                 where s.he_sinh_thai_id = l.he_sinh_thai_id and s.ma = 'san_xuat' limit 1), '["Tủ bếp", "Cửa", "Cánh kính", "Khác"]'),
       false, coalesce((select max(t.thu_tu) from public.module_truong t where t.module_id = l.id), 0) + 1
from public.module l
where l.ma = 'ldvc' and not exists (select 1 from public.module_truong t where t.module_id = l.id and t.ten = 'Phân loại');
update public.module_mau set truong = coalesce(truong, '[]') || '[{"ten": "Phân loại", "kieu": "chon_mot", "lua_chon": ["Tủ bếp", "Cửa", "Cánh kính", "Khác"], "bat_buoc": false}]'
where ma = 'ldvc' and not coalesce(truong, '[]') @> '[{"ten": "Phân loại"}]';

create function public.ldvc_nhan_phan_loai() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_pl text; v_f uuid;
begin
  if new.canh_id is distinct from 'tay:ldvc' then return null; end if;
  select * into b from public.ban_ghi where id = new.dich_id;
  v_pl := public.phan_loai_the(new.nguon_id);
  if v_pl is null or public.phan_loai_cua(b.module_id, b.truong) is not null then return null; end if;
  select t.id into v_f from public.module_truong t where t.module_id = b.module_id and t.ten = 'Phân loại' and t.lua_chon ? v_pl order by t.thu_tu limit 1;
  if v_f is null then return null; end if;
  update public.ban_ghi set truong = coalesce(truong, '{}') || jsonb_build_object(v_f::text, v_pl) where id = b.id;   -- dung_pipeline dời sang pipeline của loại
  -- thẻ vừa tạo trong chính giao dịch này (chưa ai làm việc): bộ tự động đã gắn lúc chưa biết loại → sinh lại theo bộ của loại (291)
  if b.tao_luc = now() and not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = b.id and xong_luc is not null) then
    delete from public.ban_ghi_viec where ban_ghi_id = b.id;
    delete from public.ban_ghi_viec_bo where ban_ghi_id = b.id;
    perform public.sinh_viec_tu_mau(b.id);
  end if;
  return null;
end $$;
revoke all on function public.ldvc_nhan_phan_loai() from public, anon, authenticated;
create trigger ldvc_nhan_phan_loai after insert on public.ban_ghi_lien_ket for each row execute function public.ldvc_nhan_phan_loai();

commit;
