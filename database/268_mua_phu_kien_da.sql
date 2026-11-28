-- 268: PHÂN TÍCH BÁO GIÁ → YÊU CẦU MUA PHỤ KIỆN VÀ ĐÁ (theo yêu cầu 28/11: "phần phụ kiện và đá có trong báo giá thì tạo nhiệm vụ mua hàng").
--   · loai_mua_ngoai(nhóm dòng, tên dòng, nhóm hàng hoá): 'phu_kien' | 'da' | null. Một chỗ duy nhất giữ quy tắc:
--       bỏ dòng phí / chiết khấu / giảm giá / lắp đặt / vận chuyển; nhóm (dòng hoặc hàng hoá) có "phụ kiện" → phụ kiện (gồm thiết bị cùng nhóm,
--       vd "II. PHỤ KIỆN - THIẾT BỊ"); có chữ "đá" đứng riêng (mặt đá, đá bàn bếp, "III. ĐÁ" — không bắt "đánh", "đa năng") → đá;
--       tên dòng có "phụ kiện" → phụ kiện.
--   · yc_mua_tu_hang_muc(thẻ Sản xuất, kiểm quyền): mỗi hạng mục (dòng hàng chụp từ đơn hàng / báo giá khi bàn giao) là phụ kiện / đá mà chưa có
--     yêu cầu → tạo yêu cầu vật tư (264) loai_mua, nguon_dong_id (chạy lại không tạo trùng); báo người có thu_mua.tao một lần.
--     Người yêu cầu = phụ trách thẻ Sản xuất (để "đã đặt / đã về" báo về xưởng, không về sale khác công ty).
--   · tao_the_san_xuat gọi tự động sau khi chụp hạng mục; nút "Lấy phụ kiện & đá từ báo giá" trên thẻ Sản xuất gọi lại (quyền sửa thẻ).
--   · yeu_cau_vat_tu: loai_mua, nguon_dong_id. ds_yeu_cau_vat_tu / ds_yeu_cau_cho_mua trả loai_mua.
--   Cần 260, 264. Hoàn tác: 268_mua_phu_kien_da_rollback.sql.
begin;

alter table public.yeu_cau_vat_tu
  add column loai_mua text constraint yeu_cau_vat_tu_loai_mua_check check (loai_mua in ('phu_kien', 'da')),
  add column nguon_dong_id uuid references public.ban_ghi_dong(id) on delete set null;
create unique index yeu_cau_vat_tu_nguon_dong_uq on public.yeu_cau_vat_tu (ban_ghi_id, nguon_dong_id) where nguon_dong_id is not null;

create function public.loai_mua_ngoai(p_nhom text, p_ten text, p_nhom_hang text) returns text
language sql immutable set search_path to '' as $function$
  select case
    when lower(trim(coalesce(p_ten, ''))) ~ '^(phí|chiết khấu|giảm giá|khuyến mãi|lắp đặt|vận chuyển|công lắp|nhân công)' then null
    when lower(concat_ws(' ', p_nhom, p_nhom_hang)) ~ '(phụ kiện|phu kien)' then 'phu_kien'
    when lower(concat_ws(' ', p_nhom, p_nhom_hang, p_ten)) ~ '(^|[^a-zà-ỹđ])đá([^a-zà-ỹđ]|$)' then 'da'
    when lower(coalesce(p_ten, '')) ~ '(phụ kiện|phu kien)' then 'phu_kien'
  end
$function$;

create function public.yc_mua_tu_hang_muc(p_ban_ghi uuid, p_kiem_quyen boolean default true) returns int
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; n int; nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found then raise exception 'Không có thẻ này'; end if;
  if p_kiem_quyen and not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để tạo yêu cầu mua' using errcode = '42501'; end if;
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

revoke execute on function public.yc_mua_tu_hang_muc(uuid, boolean) from public, anon;
grant execute on function public.yc_mua_tu_hang_muc(uuid, boolean) to authenticated;

CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để tạo thẻ Sản xuất' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, b.cong_ty_id);
  select m.id into v_sx from public.module m
  join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = b.he_sinh_thai_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  begin
    v_ngay := nullif(p_du_lieu ->> 'ngay_lap', '')::date;
  exception when others then raise exception 'Ngày lắp không hợp lệ';
  end;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);

  -- Quy trình đang chạy có đường nối CRM → Sản xuất (cùng công ty): đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  if v_ct = b.cong_ty_id then
    select pb.id, c into v_pb, v_canh
    from public.luong l
    join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                  order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
    cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
    where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
      and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
      and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
      -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
      and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
    order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
    limit 1;
  end if;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    v_tay := false;
    if v_id is null then return null; end if;   -- đường có nút duyệt: thẻ sinh sau khi duyệt (deal chưa chuyển cột)
  end if;

  if v_tay then
    select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if found then v_pt := b.phu_trach_id; end if;   -- người phụ trách deal không thuộc xưởng / đã nghỉ → theo người mặc định
    -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110)
    v_buoc := public.buoc_bat_dau(v_sx, v_ct, tv.khu_vuc_id);
    if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
    select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
    where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
      and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    if v_pt is null and v_nguoi is not null then
      v_pt := v_nguoi[1];
      select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    end if;
    select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
    values (b.he_sinh_thai_id, v_ct, v_sx, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
            b.tieu_de,
            -- khách thuộc công ty bán (FK doi_tac theo công ty): xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
            case when v_ct = b.cong_ty_id then b.mo_ta else nullif(concat_ws(E'\n\n',
              (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '') from public.doi_tac d where d.id = b.doi_tac_id),
              b.mo_ta), '') end,
            v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(v_ngay - v_so_ngay, b.han_chot), b.uu_tien, coalesce(public.toi(), b.nguoi_tao),
            case when v_ct = b.cong_ty_id then b.doi_tac_id end,
            v_ngay, v_truong)
    returning id into v_id;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
    on conflict do nothing;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
    foreach n in array (select coalesce(array_agg(distinct x), '{}') from unnest(coalesce(v_nguoi, '{}') || v_pt) x) loop
      continue when n is null;   -- như trước 260: người tự giao cho mình vẫn có thông báo (mở thẻ từ chuông)
      perform public.gui_thong_bao(b.he_sinh_thai_id, n,
        'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
        || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || '). Bấm "Tiếp nhận" khi xưởng nhận lệnh.', v_id);
    end loop;
  else
    -- luồng đã tạo thẻ: chỉ bổ sung ngày lắp + trường
    update public.ban_ghi set ngay_lap = v_ngay, truong = coalesce(truong, '{}') || v_truong where id = v_id;
  end if;
  if v_ngay is not null then update public.ban_ghi set ngay_lap = v_ngay where id = p_deal; end if;   -- deal giữ ngày lắp (lời hứa với khách)

  -- Hạng mục cho xưởng: chụp đơn hàng mới nhất chưa huỷ, chưa có đơn thì dòng hàng deal. Giá = 0 (xưởng không thấy giá).
  select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'don_hang' and c.trang_thai <> 'huy' order by c.tao_luc desc limit 1;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.chung_tu_dong d where v_dh is not null and d.chung_tu_id = v_dh
  union all
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where v_dh is null and d.ban_ghi_id = p_deal;

  -- 268: phụ kiện / đá trong hạng mục (báo giá / đơn hàng) → yêu cầu mua cho xưởng, người mua hàng được báo
  perform public.yc_mua_tu_hang_muc(v_id, false);

  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then
    perform public.chuyen_buoc(p_deal, (p_du_lieu ->> 'buoc_id')::uuid, null);
  end if;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_yeu_cau_vat_tu(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong, 'can_ngay', y.can_ngay,
      'ghi_chu', y.ghi_chu, 'loai_mua', y.loai_mua, 'trang_thai', y.trang_thai, 'ly_do_huy', y.ly_do_huy, 'tao_luc', y.tao_luc, 'nguoi_tao', nv.ho_ten,
      'don_mua', (select public.ma_don_mua(d.so) from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' limit 1))
    order by y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y left join public.nhan_vien nv on nv.id = y.nguoi_tao where y.ban_ghi_id = p_ban_ghi);
end $function$;

CREATE OR REPLACE FUNCTION public.ds_yeu_cau_cho_mua(p_cong_ty uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.xem', 'Cần quyền xem thu mua');
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'hang_hoa_id', y.hang_hoa_id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong,
      'can_ngay', y.can_ngay, 'ghi_chu', y.ghi_chu, 'loai_mua', y.loai_mua, 'nguoi_tao', nv.ho_ten, 'tao_luc', y.tao_luc, 'the_id', b.id, 'the_so', b.so, 'the', b.tieu_de, 'ngay_lap', b.ngay_lap,
      'trong_nhap', exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = y.id and d.trang_thai = 'nhap'))
    order by coalesce(y.can_ngay, b.ngay_lap), y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id left join public.nhan_vien nv on nv.id = y.nguoi_tao
    where y.cong_ty_id = p_cong_ty and y.trang_thai = 'cho_mua' and b.da_xoa_luc is null);
end $function$;

commit;
