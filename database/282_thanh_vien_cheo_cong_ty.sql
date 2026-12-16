-- 282: THÀNH VIÊN CHÉO CÔNG TY TRÊN THẺ CRM / SẢN XUẤT (NỚI quyền xem dữ liệu khách — có test chéo công ty).
--   Luật: quản trị hệ sinh thái thêm được người của công ty khác (cùng HST) vào thẻ CRM / Sản xuất; quản trị / nhân viên công ty
--   chỉ thêm người trong công ty của thẻ. Người ngoài có quyền theo vai trên ĐÚNG thẻ đó: Xem / Giám sát = xem;
--   Tham gia / Chịu trách nhiệm = xem + sửa. Không xem tiền, không xoá / chốt / chuyển giai đoạn, không quyền riêng (crm.ban_giao…).
--   Người dùng quyết 30/11: ".sua" của thành viên chéo KHÔNG gồm các việc đưa dữ liệu khách ra ngoài / tác động sang công ty khác —
--   đọc + trả lời tin nhắn với khách (quyen_hoi_thoai, hoi_thoai_cua_the, RLS kh_hoi_thoai / kh_tin_nhan), sửa / gắn / gộp khách
--   (sua_duoc_doi_tac, gan_doi_tac), yêu cầu vật tư (tao_yeu_cau_vat_tu, yc_mua_tu_hang_muc, huy_yeu_cau_vat_tu),
--   bàn giao Lắp đặt (tao_the_ldvc, ds_cong_ty_ldvc). Còn lại của "sửa thẻ" (việc, tệp, trường, nhãn, phát sinh) vẫn làm được.
--   Hàm mới nào chỉ kiểm quyền sửa thẻ mà thuộc loại trên: thêm `and not toi_la_thanh_vien_cheo(thẻ)`.
--   · ban_ghi_nguoi.cheo: CHỈ luu_thanh_vien_the gắn, khi người gọi là quản trị HST và người được thêm không làm ở công ty của thẻ.
--     Dòng thường (người tạo tự theo dõi, người được giao việc…) KHÔNG cho quyền chéo — nhân viên chuyển công ty không còn xem thẻ cũ.
--   · vai_thanh_vien_cheo(thẻ, nhân viên): vai của thành viên chéo, null nếu không phải (không có dòng cheo / đang làm ở công ty của thẻ /
--     là quản trị HST / đã nghỉ hết ở HST / thẻ không phải CRM, Sản xuất). Một nguồn cho mọi chỗ dưới đây.
--   · pham_vi_ban_ghi: thêm nhánh thành viên chéo (chỉ <module>.xem / .sua). Người trong công ty không đổi.
--   · luu_thanh_vien_the, dat_nguoi_ban_ghi: thành viên chéo không quản lý thành viên; dòng cheo chỉ quản trị HST đổi vai
--     (người trong công ty có quyền sửa vẫn bỏ được). giu_vai_thanh_vien: hàm giao việc không nâng vai dòng cheo.
--   · chuyen_cong_ty_the, cong_ty_nhan_the: thành viên chéo không chuyển thẻ sang công ty khác.
--     Trigger bo_cheo_khi_doi_cong_ty: thẻ đổi công ty (mọi đường) thì bỏ cờ cheo.
--   · nv_xem_ban_ghi: nhắc tên @ / báo được cho thành viên chéo.
--   Hoàn tác: 282_thanh_vien_cheo_cong_ty_rollback.sql (bỏ cột cheo — người ngoài hết quyền, dòng thành viên vẫn còn).
begin;

alter table public.ban_ghi_nguoi add column if not exists cheo boolean not null default false;
comment on column public.ban_ghi_nguoi.cheo is '282: người ngoài công ty của thẻ, do quản trị hệ sinh thái thêm (luu_thanh_vien_the) — cho quyền theo vai trên thẻ';

create or replace function public.vai_thanh_vien_cheo(p_ban_ghi uuid, p_nv uuid) returns text
language sql stable security definer set search_path = '' as $$
  select n.vai
  from public.ban_ghi_nguoi n
  join public.ban_ghi x on x.id = n.ban_ghi_id
  join public.module m on m.id = x.module_id and m.ma in ('crm', 'san_xuat')
  where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = p_nv and n.cheo
    and not exists (select 1 from public.quan_tri_he_sinh_thai q where q.he_sinh_thai_id = x.he_sinh_thai_id and q.nhan_vien_id = p_nv)
    and not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = p_nv and t.cong_ty_id = x.cong_ty_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    and exists (select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
                where t.nhan_vien_id = p_nv and c.he_sinh_thai_id = x.he_sinh_thai_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
$$;
revoke all on function public.vai_thanh_vien_cheo(uuid, uuid) from public, anon, authenticated;

-- "Tôi là thành viên chéo của thẻ này?" — dùng trong chính sách RLS nên người dùng gọi được (chỉ trả lời về chính mình).
create or replace function public.toi_la_thanh_vien_cheo(p_ban_ghi uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.vai_thanh_vien_cheo(p_ban_ghi, public.toi()) is not null
$$;
revoke all on function public.toi_la_thanh_vien_cheo(uuid) from public, anon;
grant execute on function public.toi_la_thanh_vien_cheo(uuid) to authenticated;
alter policy doc on public.kh_hoi_thoai using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem') and not public.toi_la_thanh_vien_cheo(ban_ghi_id));
alter policy doc on public.kh_tin_nhan using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem') and not public.toi_la_thanh_vien_cheo(ban_ghi_id));

-- Quyền chéo cấp cho thẻ khi nó ở một công ty: thẻ đổi công ty (bất kỳ đường nào) thì bỏ cờ — quản trị HST thêm lại nếu còn cần.
create or replace function public.bo_cheo_khi_doi_cong_ty() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.ban_ghi_nguoi set cheo = false where ban_ghi_id = new.id and cheo;
  return null;
end $$;
revoke all on function public.bo_cheo_khi_doi_cong_ty() from public, anon, authenticated;
drop trigger if exists bo_cheo_khi_doi_cong_ty on public.ban_ghi;
create trigger bo_cheo_khi_doi_cong_ty after update of cong_ty_id on public.ban_ghi
  for each row when (old.cong_ty_id is distinct from new.cong_ty_id) execute function public.bo_cheo_khi_doi_cong_ty();

CREATE OR REPLACE FUNCTION public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  -- 244: thẻ đã xoá (da_xoa_luc) ngoài phạm vi của MỌI người, kể cả quản trị: ẩn khỏi danh sách, tìm, báo cáo, Kanban, khối con.
  --      Quản trị xem qua the_da_xoa, khôi phục qua khoi_phuc_the. p_ban_ghi null (thẻ đang tạo) không bị ảnh hưởng.
  select not exists (select 1 from public.ban_ghi x where x.id = p_ban_ghi and x.da_xoa_luc is not null) and (exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
  -- 282: thành viên CHÉO công ty (dòng ban_ghi_nguoi.cheo do quản trị HST thêm) của thẻ CRM / Sản xuất — quyền theo vai trên thẻ:
  --      Xem / Giám sát → xem; Tham gia / Chịu trách nhiệm → xem + sửa. CASE: dò khoá chính trước, chỉ gọi hàm khi có dòng cheo.
  or (p_quyen ~ '^(crm|san_xuat)\.(xem|sua)$'
      and case when exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = public.toi() and n.cheo)
        then exists (
          select 1 from public.ban_ghi x join public.module m on m.id = x.module_id
          cross join lateral (select public.vai_thanh_vien_cheo(x.id, public.toi()) vai) c
          where x.id = p_ban_ghi and x.cong_ty_id = p_cong_ty and c.vai is not null
            and (p_quyen = m.ma || '.xem' or (p_quyen = m.ma || '.sua' and c.vai in ('tham_gia', 'chiu_trach_nhiem'))))
        else false end)
  )
$function$;

CREATE OR REPLACE FUNCTION public.luu_thanh_vien_the(p_id uuid, p_them jsonb, p_bo uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ten text; x record; v_moi int := 0; v_cheo boolean;
begin
  select * into b from public.ban_ghi where id = p_id;
  -- 282: thành viên chéo (người ngoài công ty) không quản lý thành viên, kể cả khi vai của họ cho sửa thẻ
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') or public.vai_thanh_vien_cheo(p_id, v_toi) is not null then
    raise exception 'Không có quyền sửa thẻ này' using errcode = '42501';
  end if;
  if p_them is null or jsonb_typeof(p_them) <> 'array' or jsonb_array_length(p_them) > 50 then raise exception 'Danh sách thành viên không hợp lệ (tối đa 50 người một lần)'; end if;
  if exists (select 1 from jsonb_array_elements(p_them) e where jsonb_typeof(e -> 'nhan_vien_id') <> 'string'
               or coalesce(e ->> 'vai', '') not in ('chiu_trach_nhiem', 'tham_gia', 'giam_sat', 'theo_doi')) then
    raise exception 'Vai thành viên không hợp lệ';
  end if;
  begin
    perform (e ->> 'nhan_vien_id')::uuid from jsonb_array_elements(p_them) e;
  exception when invalid_text_representation then raise exception 'Mã nhân viên không hợp lệ';
  end;
  -- 282: quản trị HST thêm được người công ty khác (cùng HST) vào thẻ CRM / Sản xuất → dòng cheo; người khác chỉ thêm người trong công ty.
  --      Dòng cheo đã có: chỉ quản trị HST đổi vai (nâng Xem → Tham gia là cấp quyền sửa). Dòng cũ không cheo của người đã rời công ty:
  --      đổi vai được vì không còn cho quyền gì.
  v_cheo := b.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    and exists (select 1 from public.module m where m.id = b.module_id and m.ma in ('crm', 'san_xuat'));
  if exists (select 1 from jsonb_array_elements(p_them) e cross join lateral (select (e ->> 'nhan_vien_id')::uuid as nv) k
      where not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = k.nv and t.cong_ty_id = b.cong_ty_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
        and not (v_cheo and exists (select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
                                    where t.nhan_vien_id = k.nv and c.he_sinh_thai_id = b.he_sinh_thai_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)))
        and not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = k.nv and not n.cheo)) then
    raise exception '%', case when v_cheo then 'Có người không thuộc hệ sinh thái này'
      else 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái thêm / đổi vai được người công ty khác (thẻ CRM / Sản xuất)' end;
  end if;
  perform set_config('app.dat_vai_the', '1', true);
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and nhan_vien_id = any (coalesce(p_bo, '{}'));
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  for x in select distinct on ((e ->> 'nhan_vien_id')::uuid) (e ->> 'nhan_vien_id')::uuid as nv, e ->> 'vai' as vai
           from jsonb_array_elements(p_them) e loop
    if not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = x.nv) and x.nv is distinct from v_toi then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x.nv, coalesce(v_ten, 'Có người') || ' thêm bạn vào ' || public.nhan_ban_ghi(b) || ' — vai '
        || case x.vai when 'chiu_trach_nhiem' then 'Chịu trách nhiệm' when 'giam_sat' then 'Giám sát' when 'theo_doi' then 'Xem' else 'Tham gia' end, b.id);
      v_moi := v_moi + 1;
    end if;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, cheo) values (p_id, x.nv, x.vai,
      v_cheo and not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nv and t.cong_ty_id = b.cong_ty_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)))
    on conflict (ban_ghi_id, nhan_vien_id) do update set vai = excluded.vai, cheo = excluded.cheo;
  end loop;
  perform set_config('app.dat_vai_the', '', true);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE',
          jsonb_build_object('them', jsonb_array_length(p_them), 'moi', v_moi, 'bo', coalesce(cardinality(p_bo), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $function$;

CREATE OR REPLACE FUNCTION public.dat_nguoi_ban_ghi(p_id uuid, p_nguoi uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') or public.vai_thanh_vien_cheo(p_id, public.toi()) is not null then   -- 282: thành viên chéo không đổi danh sách người
    raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501';
  end if;
  if exists (select 1 from unnest(coalesce(p_nguoi, '{}')) x where not exists (
      select 1 from public.thanh_vien where nhan_vien_id = x and cong_ty_id = b.cong_ty_id
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date))) then
    raise exception 'Có người không thuộc công ty này';
  end if;
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and vai = 'tham_gia' and nhan_vien_id <> all (coalesce(p_nguoi, '{}'));
  insert into public.ban_ghi_nguoi select p_id, x, 'tham_gia' from unnest(coalesce(p_nguoi, '{}')) x
  on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE', jsonb_build_object('so_nguoi', coalesce(array_length(p_nguoi, 1), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $function$;

CREATE OR REPLACE FUNCTION public.giu_vai_thanh_vien()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if new.vai = 'tham_gia' and old.vai in ('chiu_trach_nhiem', 'giam_sat') and coalesce(current_setting('app.dat_vai_the', true), '') <> '1' then
    new.vai := old.vai;
  end if;
  -- 282: vai của dòng cheo là quyền (Tham gia = sửa thẻ) — chỉ luu_thanh_vien_the đổi, hàm giao việc không nâng được
  if old.cheo and coalesce(current_setting('app.dat_vai_the', true), '') <> '1' then new.vai := old.vai; end if;
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.chuyen_cong_ty_the(p_the uuid, p_cong_ty uuid, p_khu_vuc uuid, p_phu_trach uuid, p_ly_do text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; m public.module; cu public.cong_ty; dich public.cong_ty; o public.module_buoc; d public.doi_tac;
  v_qt boolean; v_ly text := trim(coalesce(p_ly_do, '')); v_nv uuid; v_pb uuid; v_kv uuid; v_pl uuid; v_buoc uuid; v_dt uuid; v_khach text; v_so int;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- không có thẻ và không có quyền báo cùng một câu: người ngoài không dò được thẻ có tồn tại không
  if b.id is null then raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501'; end if;
  v_qt := b.he_sinh_thai_id in (select public.hst_toi_quan_tri());
  -- 282: thành viên chéo (người ngoài công ty có quyền sửa nhờ vai trên thẻ) không được kéo thẻ sang công ty khác
  if not v_qt and (not public.co_quyen_ban_ghi(p_the, 'sua') or public.vai_thanh_vien_cheo(p_the, public.toi()) is not null) then
    raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501';
  end if;
  if b.da_xoa_luc is not null then raise exception 'Thẻ đã xoá — khôi phục rồi mới chuyển'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do chuyển công ty'; end if;
  select * into m from public.module where id = b.module_id;
  select * into cu from public.cong_ty where id = b.cong_ty_id;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
  if dich.id is null then raise exception 'Công ty nhận không hợp lệ'; end if;
  if dich.id = b.cong_ty_id then raise exception 'Thẻ đang ở công ty này'; end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = b.module_id) then
    raise exception 'Công ty "%" chưa dùng module %', dich.ten, m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty "%"', dich.ten;
  end if;
  -- phụ trách phải đang làm ở công ty nhận; khu vực / phòng ban bỏ trống thì lấy theo người đó (như tạo thẻ)
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into v_nv, v_pb, v_kv
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, p_phu_trach, null, p_khu_vuc, true) p;
  -- cách ly công ty: ngoài quản trị HST, phải có quyền sửa thẻ TẠI vị trí mới của công ty nhận
  if not v_qt and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.sua', p_the, v_nv, v_pb, v_kv) then
    raise exception 'Bạn không có quyền sửa thẻ ở công ty "%"', dich.ten using errcode = '42501';
  end if;
  if exists (select 1 from public.chung_tu where ban_ghi_id = p_the) then
    raise exception 'Thẻ đã có báo giá / đơn hàng / hoá đơn của công ty "%" — không chuyển công ty được', cu.ten;
  end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi chuyển';
  end if;
  -- giai đoạn ở pipeline của chỗ mới, như dua_the_ve_pipeline (238)
  v_pl := public.pipeline_cua(b.module_id, p_cong_ty, v_kv);
  select * into o from public.module_buoc where id = b.buoc_id;
  v_buoc := case when o.pipeline_id = v_pl then o.id else coalesce(
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.ma_chuan = o.ma_chuan limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai = o.loai order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai <> 'huy' order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.loai = 'bat_dau' order by n.thu_tu limit 1)) end;
  if v_buoc is null then raise exception 'Pipeline của công ty "%" chưa có giai đoạn', dich.ten; end if;
  -- khách: gắn khách cùng SĐT (9 số cuối) ở công ty nhận, không có thì chép thông tin liên hệ; khách cũ ở lại công ty cũ
  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then
      select x.id into v_dt from public.doi_tac x
      where x.cong_ty_id = p_cong_ty and x.loai = d.loai and x.sdt is not null and public.sdt9(x.sdt) = public.sdt9(d.sdt)
      order by x.tao_luc limit 1;
    end if;
    if v_dt is not null then v_khach := 'gan';
    else
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, nguon, ma_so_thue, ten_cong_ty, tao_boi)
      values (b.he_sinh_thai_id, p_cong_ty, d.loai, d.ten, d.sdt, d.email, d.dia_chi, d.nguon, d.ma_so_thue, d.ten_cong_ty, public.toi())
      returning id into v_dt;
      v_khach := 'chep';
    end if;
  end if;
  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || b.module_id::text));
  v_so := coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = b.module_id), 0) + 1;
  perform set_config('app.ly_do', left('Chuyển từ ' || cu.ten || ' sang ' || dich.ten || ': ' || v_ly, 500), true);
  update public.ban_ghi set cong_ty_id = p_cong_ty, so = v_so, khu_vuc_id = v_kv, phong_ban_id = v_pb, phu_trach_id = v_nv,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- dòng nhật ký cho công ty cũ (dòng UPDATE của trigger ghi theo công ty mới)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', b.cong_ty_id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', p_cong_ty, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_nv, 'khach', v_khach),
    b.cong_ty_id, b.he_sinh_thai_id, left(v_ly, 500));
  -- chưa giao ai: báo quản lý công ty nhận (giao người thì trigger bao_doi_phu_trach đã báo người đó)
  if v_nv is null then
    perform public.gui_thong_bao(b.he_sinh_thai_id, y, 'Thẻ chuyển từ ' || cu.ten || ': ' || left(b.tieu_de, 200), p_the)
    from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y;
  end if;
  return jsonb_build_object('id', p_the, 'so', v_so, 'buoc_id', v_buoc, 'khach', v_khach);
end $function$;

CREATE OR REPLACE FUNCTION public.cong_ty_nhan_the(p_the uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
  from public.ban_ghi b
  join public.module m on m.id = b.module_id
  join public.cong_ty c on c.he_sinh_thai_id = b.he_sinh_thai_id and c.dang_hoat_dong and c.id <> b.cong_ty_id
  join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = b.module_id
  where b.id = p_the and public.co_quyen_ban_ghi(p_the, 'sua') and public.vai_thanh_vien_cheo(p_the, public.toi()) is null   -- 282
    and (b.he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.co_quyen(c.id, m.ma || '.sua'))
$function$;

CREATE OR REPLACE FUNCTION public.nv_xem_ban_ghi(p_nv uuid, p_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.nhan_vien n
                 where n.id = p_nv and n.auth_user_id is not null and n.trang_thai <> 'nghi_viec' and not n.tai_khoan_bi_khoa)
  and exists (
    select 1 from public.ban_ghi b join public.module m on m.id = b.module_id
    where b.id = p_id and (
      exists (select 1 from public.cong_ty c join public.quan_tri_he_sinh_thai q on q.he_sinh_thai_id = c.he_sinh_thai_id
              where c.id = b.cong_ty_id and q.nhan_vien_id = p_nv)
      or exists (
        select 1 from public.thanh_vien tv
        cross join lateral (select public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, m.ma || '.xem') pv) h
        where tv.nhan_vien_id = p_nv and tv.cong_ty_id = b.cong_ty_id
          and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
          and h.pv is not null
          and (b.phu_trach_id = p_nv or case h.pv
            when 'cong_ty'   then true
            when 'phong_ban' then b.phong_ban_id = tv.phong_ban_id
            when 'khu_vuc'   then b.khu_vuc_id = tv.khu_vuc_id and (tv.phong_ban_id is null or b.phong_ban_id = tv.phong_ban_id)
            when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = b.id and n.nhan_vien_id = p_nv)
                               or exists (select 1 from public.thanh_vien d
                                          where d.nhan_vien_id = b.phu_trach_id and d.cong_ty_id = b.cong_ty_id and d.quan_ly_id = p_nv
                                            and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
            else false end))
      or public.vai_thanh_vien_cheo(b.id, p_nv) is not null))   -- 282: thành viên chéo cũng nhắc tên / nhận báo được
$function$;

CREATE OR REPLACE FUNCTION public.quyen_hoi_thoai(p_hoi_thoai uuid, p_hanh_dong text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((
    select case when h.ban_ghi_id is not null then public.co_quyen_ban_ghi(h.ban_ghi_id, p_hanh_dong) and not public.toi_la_thanh_vien_cheo(h.ban_ghi_id)   -- 282
                else public.pham_vi_ban_ghi(h.cong_ty_id, m.ma || '.' || p_hanh_dong, null, null, null, null) end
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id join public.module m on m.id = k.module_id
    where h.id = p_hoi_thoai), false)
$function$;

CREATE OR REPLACE FUNCTION public.hoi_thoai_cua_the(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  if public.toi_la_thanh_vien_cheo(p_ban_ghi) then return '[]'::jsonb; end if;   -- 282: thành viên chéo không đọc tin nhắn với khách
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten,
             'trang_thai', t.trang_thai, 'hoi_thoai_id', h.id, 'cua_the', h.ban_ghi_id = p_ban_ghi) x
    from public.kh_hoi_thoai h join public.kh_tin_nhan t on t.hoi_thoai_id = h.id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where t.ban_ghi_id = p_ban_ghi
       or t.ban_ghi_id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_ban_ghi and lk.canh_id = 'chuyen_cong_ty')
       or (h.doi_tac_id = (select doi_tac_id from public.ban_ghi where id = p_ban_ghi) and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
    order by t.luc desc limit 500) s);
end $function$;

CREATE OR REPLACE FUNCTION public.sua_duoc_doi_tac(p_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.doi_tac d where d.id = p_id and (
    d.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    or (d.tao_boi = public.toi() and public.dang_lam_o(d.cong_ty_id))
    or exists (select 1 from public.ban_ghi b where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'sua') and not public.toi_la_thanh_vien_cheo(b.id))))   -- 282
$function$;

CREATE OR REPLACE FUNCTION public.gan_doi_tac(p_ban_ghi uuid, p_doi_tac uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or public.toi_la_thanh_vien_cheo(p_ban_ghi) then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if p_doi_tac is not null and not public.xem_duoc_doi_tac(p_doi_tac) then
    raise exception 'Không xem được khách này' using errcode = '42501';
  end if;
  update public.ban_ghi set doi_tac_id = p_doi_tac, cap_nhat_luc = now() where id = p_ban_ghi;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or (public.co_quyen_ban_ghi(p_sx, 'sua') and not public.toi_la_thanh_vien_cheo(p_sx))) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ bàn giao Lắp đặt từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if public.the_ldvc_cua(p_sx) is not null then raise exception 'Thẻ Sản xuất này đã bàn giao Lắp đặt'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  select m.id into v_ld from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'ldvc' and m.dang_hoat_dong;
  if v_ld is null then raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển'; end if;
  begin v_giao := nullif(p_du_lieu ->> 'ngay_giao', '')::date; exception when others then raise exception 'Ngày giao không hợp lệ'; end;
  if v_giao is null then raise exception 'Chọn ngày giao hàng'; end if;
  v_ghi_chu := nullif(left(trim(coalesce(p_du_lieu ->> 'ghi_chu', '')), 1000), '');
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;
  -- 279: lấy hàng không ở quá khứ, không sau ngày lắp
  if v_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(v_giao, 'DD/MM/YYYY'); end if;
  if v_giao > coalesce(dl.ngay_lap, s.ngay_lap) then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(coalesce(dl.ngay_lap, s.ngay_lap), 'DD/MM/YYYY');
  end if;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := v_nguoi[1];
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_ld::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao, gio_lap, so_ngay_lap)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          nullif(concat_ws(E'\n\n',
            case when dl.id is not null and v_ct = dl.cong_ty_id then dl.mo_ta
                 else nullif(concat_ws(E'\n\n', (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'SĐT: ' || nullif(d.sdt, ''), 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '')
                                                 from public.doi_tac d where d.id = dl.doi_tac_id),
                                       case when dl.id is null then s.mo_ta end), '') end,
            'Ghi chú VC: ' || v_ghi_chu), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end, coalesce(dl.ngay_lap, s.ngay_lap), v_giao, coalesce(dl.gio_lap, s.gio_lap), coalesce(dl.so_ngay_lap, s.so_ngay_lap))
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  -- 279: người lắp (phụ trách + người mặc định) vào thành viên deal nếu thuộc công ty của deal (như QLCV1 thêm người VC vào deal)
  if dl.id is not null then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct dl.id, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}') || v_pt) x
    where x is not null and x is distinct from dl.phu_trach_id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x and t.cong_ty_id = dl.cong_ty_id
      and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n,
      case when v_tu_deal
        then 'Kế hoạch lắp đặt ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — xưởng đang sản xuất, dự kiến lấy hàng ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.'
        else 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.' end, v_id);
  end loop;
  -- tạo từ kế hoạch deal: người lập là Sale của deal — không tự báo cho mình
  if dl.id is not null and not v_tu_deal then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;   -- 279
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_cong_ty_ldvc(p_sx uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ld uuid;
begin
  select * into b from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') or public.toi_la_thanh_vien_cheo(p_sx) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  select id into v_ld from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'ldvc' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_ld where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'ngay_lap', b.ngay_lap, 'co_ldvc', public.the_ldvc_cua(p_sx) is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.tao_yeu_cau_vat_tu(p_ban_ghi uuid, p_ds jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v jsonb; n int := 0; h public.hang_hoa; nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or public.toi_la_thanh_vien_cheo(p_ban_ghi) then raise exception 'Cần quyền sửa thẻ để yêu cầu vật tư' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Yêu cầu vật tư từ thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) not between 1 and 50 then raise exception 'Cần 1–50 dòng vật tư'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    h := null;
    if nullif(v ->> 'hang_hoa_id', '') is not null then
      if not public.hang_cua_ct((v ->> 'hang_hoa_id')::uuid, b.cong_ty_id) then raise exception 'Hàng hoá không thuộc công ty này'; end if;
      select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid;
    end if;
    insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, can_ngay, ghi_chu, nguoi_tao)
    values (b.he_sinh_thai_id, b.cong_ty_id, p_ban_ghi, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(v ->> 'don_vi', ''), h.don_vi),
            (v ->> 'so_luong')::numeric, nullif(v ->> 'can_ngay', '')::date, nullif(trim(v ->> 'ghi_chu'), ''), public.toi());
    n := n + 1;
  end loop;
  for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop
    continue when nv = public.toi();
    perform public.gui_thong_bao(b.he_sinh_thai_id, nv, n || ' vật tư cần mua cho ' || public.nhan_ban_ghi(b), p_ban_ghi);
  end loop;
  return n;
end $function$;

CREATE OR REPLACE FUNCTION public.yc_mua_tu_hang_muc(p_ban_ghi uuid, p_kiem_quyen boolean DEFAULT true)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; n int; nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found then raise exception 'Không có thẻ này'; end if;
  if p_kiem_quyen and (not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or public.toi_la_thanh_vien_cheo(p_ban_ghi)) then raise exception 'Cần quyền sửa thẻ để tạo yêu cầu mua' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Yêu cầu mua từ thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, ghi_chu, nguoi_tao, loai_mua, nguon_dong_id)
  select b.he_sinh_thai_id, b.cong_ty_id, b.id,
         -- hàng hoá của công ty bán (khác công ty xưởng) không dùng được ở kho xưởng → chỉ giữ tên
         case when d.hang_hoa_id is not null and public.hang_cua_ct(d.hang_hoa_id, b.cong_ty_id) then d.hang_hoa_id end,
         left(regexp_replace(trim(d.ten), '\s+', ' ', 'g'), 300), left(d.don_vi, 30), d.so_luong,
         left(concat_ws(' · ', 'Từ báo giá', case x.loai when 'da' then 'Đá' else 'Phụ kiện' end, nullif(d.quy_cach, ''), case when d.tang then 'hàng tặng' end), 1000),
         coalesce(b.phu_trach_id, public.toi()), x.loai, d.id
  from public.ban_ghi_dong d
  left join public.hang_hoa h on h.id = d.hang_hoa_id
  left join public.hang_hoa_nhom hn on hn.id = h.nhom_id
  cross join lateral (select public.loai_mua_ngoai(d.nhom, d.ten, hn.ten) loai) x
  where d.ban_ghi_id = b.id and x.loai is not null and d.so_luong > 0 and length(trim(d.ten)) > 0
    and not exists (select 1 from public.yeu_cau_vat_tu y where y.ban_ghi_id = b.id and y.nguon_dong_id = d.id)
  order by d.thu_tu;
  get diagnostics n = row_count;
  if n > 0 then
    for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop
      continue when nv = public.toi();
      perform public.gui_thong_bao(b.he_sinh_thai_id, nv, n || ' phụ kiện / đá cần mua (từ báo giá) cho ' || public.nhan_ban_ghi(b), p_ban_ghi);
    end loop;
  end if;
  return n;
end $function$;

CREATE OR REPLACE FUNCTION public.huy_yeu_cau_vat_tu(p_id uuid, p_ly_do text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare y public.yeu_cau_vat_tu;
begin
  select * into y from public.yeu_cau_vat_tu where id = p_id for update;
  if not found or not ((public.co_quyen_ban_ghi(y.ban_ghi_id, 'sua') and not public.toi_la_thanh_vien_cheo(y.ban_ghi_id)) or public.co_quyen(y.cong_ty_id, 'thu_mua.tao')) then
    raise exception 'Không có quyền huỷ yêu cầu này' using errcode = '42501';
  end if;
  if y.trang_thai <> 'cho_mua' then raise exception 'Chỉ huỷ được yêu cầu đang chờ mua'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
  if exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = p_id and d.trang_thai = 'nhap') then
    raise exception 'Yêu cầu đang nằm trong đơn mua nháp — bỏ dòng khỏi đơn trước';
  end if;
  update public.yeu_cau_vat_tu set trang_thai = 'huy', ly_do_huy = left(trim(p_ly_do), 500), cap_nhat_luc = now() where id = p_id;
end $function$;

commit;
