-- 295: SALE TỰ ĐỔI XƯỞNG / PHÂN LOẠI KHI XƯỞNG CHƯA TIẾP NHẬN — bàn giao Sản xuất nhầm (chạy thử 01/12, docs/24): Sale không có quyền ở xưởng
--   nên không tự sửa được; phải nhờ quản trị "Chuyển công ty" / quản đốc sửa trường, việc của bộ cũ còn sót.
--   doi_ban_giao_sx(deal, xưởng mới | null = giữ, phân loại mới | null = giữ, lý do):
--     · quyền "Bàn giao Sản xuất / Lắp đặt" của deal (như tao_the_san_xuat) — KHÔNG cần quyền ở xưởng;
--     · chỉ khi thẻ Sản xuất CHƯA tiếp nhận, chưa kết thúc, chưa việc nào xong; bắt lý do;
--     · đổi TẠI CHỖ (giữ mã thẻ, liên kết deal / Lắp đặt, ngày lắp, hạng mục, tệp, bình luận — không vướng quy định 7 ngày):
--       công ty + số thẻ mới, cột bắt đầu của pipeline (công ty, loại) (292), phụ trách = người mặc định cột đó (đổi xưởng) / giữ (chỉ đổi loại),
--       khách / mô tả như lúc bàn giao (khách công ty khác chỉ tên + địa chỉ), hạn cột tính lại theo ngày lắp;
--     · bộ việc sinh lại theo xưởng + loại mới (291) — việc cũ (chưa ai xong) bỏ; người tham gia của xưởng cũ ra, người mặc định xưởng mới vào;
--     · thẻ Lắp đặt (nếu có) nhận phân loại mới; báo người xưởng cũ và xưởng mới; nhật ký ghi lý do.
--   Đã tiếp nhận thì như cũ: nhờ xưởng (Chuyển công ty / sửa trường). Hoàn tác: 295_doi_ban_giao_sx_rollback.sql.
begin;

create function public.doi_ban_giao_sx(p_deal uuid, p_cong_ty uuid, p_phan_loai text, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare d public.ban_ghi; s public.ban_ghi; v_sx uuid; v_ly text := trim(coalesce(p_ly_do, '')); v_pl text := nullif(trim(p_phan_loai), '');
  v_ct uuid; v_f uuid; v_truong jsonb; v_buoc uuid; v_so_ngay int; v_pt uuid; v_pb uuid; v_nguoi uuid[]; v_cu uuid[]; v_ld uuid; v_fld uuid;
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_tin text; n uuid;
begin
  select * into d from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  v_sx := public.the_sx_cua_deal(p_deal);
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
  select * into s from public.ban_ghi where id = v_sx for update;
  if s.tiep_nhan_luc is not null then
    raise exception 'Xưởng đã tiếp nhận lệnh — nhờ xưởng chuyển công ty / sửa phân loại trên thẻ Sản xuất';
  end if;
  if s.ket_thuc_luc is not null then raise exception 'Thẻ Sản xuất đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_viec where ban_ghi_id = v_sx and xong_luc is not null) then
    raise exception 'Thẻ Sản xuất đã có việc xong — nhờ xưởng sửa';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  if not exists (select 1 from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = s.module_id
                 where c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id) then
    raise exception 'Công ty này chưa dùng module Sản xuất';
  end if;
  select id into v_f from public.module_truong where module_id = s.module_id and ten = 'Phân loại' order by thu_tu limit 1;
  if v_pl is not null and not exists (select 1 from public.module_truong where id = v_f and lua_chon ? v_pl) then
    raise exception 'Phân loại không có trong trường "Phân loại"';
  end if;
  v_truong := coalesce(s.truong, '{}') || case when v_pl is not null then jsonb_build_object(v_f::text, v_pl) else '{}' end;
  if v_ct = s.cong_ty_id and v_truong = coalesce(s.truong, '{}') then raise exception 'Chưa đổi xưởng hay phân loại'; end if;

  -- cột bắt đầu ở chỗ mới (công ty + loại, 292) và người mặc định của cột đó
  select id, so_ngay_truoc_lap into v_buoc, v_so_ngay from public.module_buoc
  where pipeline_id = public.pipeline_cua_loai(s.module_id, v_ct, null, public.phan_loai_cua(s.module_id, v_truong))
    and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  if v_buoc is null then raise exception 'Pipeline Sản xuất của công ty này chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= v_hom and (t.den_ngay is null or t.den_ngay >= v_hom));
  v_pt := case when v_ct = s.cong_ty_id then s.phu_trach_id else v_nguoi[1] end;
  select phong_ban_id into v_pb from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
    and tu_ngay <= v_hom and (den_ngay is null or den_ngay >= v_hom) order by tu_ngay desc limit 1;
  v_cu := array(select distinct x from unnest(array[s.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = v_sx)) x
                where x is not null);

  perform set_config('app.ly_do', left('Đổi bàn giao Sản xuất: ' || v_ly, 200), true);
  -- việc cũ (chưa ai xong) + bộ đã gắn bỏ trước khi cập nhật; sau cập nhật sinh bộ tự động theo chỗ + loại mới (291)
  delete from public.ban_ghi_viec where ban_ghi_id = v_sx;
  delete from public.ban_ghi_viec_bo where ban_ghi_id = v_sx;
  if v_ct <> s.cong_ty_id then
    delete from public.ban_ghi_nguoi where ban_ghi_id = v_sx;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || s.module_id::text));
  end if;
  update public.ban_ghi set
    cong_ty_id = v_ct,
    so = case when v_ct = s.cong_ty_id then s.so
              else coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = s.module_id), 0) + 1 end,
    khu_vuc_id = case when v_ct = s.cong_ty_id then s.khu_vuc_id end,
    phong_ban_id = case when v_ct = s.cong_ty_id then s.phong_ban_id else v_pb end,
    phu_trach_id = v_pt,
    -- như tao_the_san_xuat: khách thuộc công ty bán — xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
    doi_tac_id = case when v_ct = d.cong_ty_id then d.doi_tac_id end,
    mo_ta = case when v_ct = s.cong_ty_id then s.mo_ta when v_ct = d.cong_ty_id then d.mo_ta else nullif(concat_ws(E'\n\n',
      (select nullif(concat_ws(' — ', 'Khách: ' || k.ten, 'Địa chỉ lắp: ' || nullif(k.dia_chi, '')), '') from public.doi_tac k where k.id = d.doi_tac_id),
      d.mo_ta), '') end,
    truong = v_truong,
    buoc_id = v_buoc,
    han_chot = coalesce(s.ngay_lap - v_so_ngay, s.han_chot),
    cap_nhat_luc = now()
  where id = v_sx;
  perform public.sinh_viec_tu_mau(v_sx);   -- cột không đổi (chỉ đổi loại) thì sinh_viec_mau không chạy; gọi lại không sinh trùng (on conflict)
  if v_ct <> s.cong_ty_id then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select v_sx, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}')) x where x is distinct from v_pt on conflict do nothing;
  end if;

  -- thẻ Lắp đặt (nếu có) nhận phân loại mới — dung_pipeline (292) dời pipeline theo
  v_ld := public.the_ldvc_cua(v_sx);
  if v_ld is not null and v_pl is not null then
    select t.id into v_fld from public.module_truong t join public.ban_ghi l on l.module_id = t.module_id
    where l.id = v_ld and t.ten = 'Phân loại' and t.lua_chon ? v_pl order by t.thu_tu limit 1;
    if v_fld is not null then
      update public.ban_ghi set truong = coalesce(truong, '{}') || jsonb_build_object(v_fld::text, v_pl), cap_nhat_luc = now() where id = v_ld;
    end if;
  end if;

  -- báo: người xưởng cũ (lệnh chuyển đi / đổi loại), người xưởng mới (nhận lệnh)
  select concat_ws(' — ', 'Sale đổi bàn giao Sản xuất', (select ten from public.cong_ty where id = s.cong_ty_id) || ' → ' || (select ten from public.cong_ty where id = v_ct),
    case when v_pl is not null then 'phân loại ' || v_pl end, 'lý do: ' || v_ly, public.nhan_ban_ghi(b)) into v_tin from public.ban_ghi b where b.id = v_sx;
  foreach n in array array(select distinct x from unnest(v_cu || array[v_pt] || coalesce(v_nguoi, '{}')) x where x is not null) loop
    continue when n is null or n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, left(v_tin, 500), v_sx);
  end loop;
  return v_sx;
end $$;
revoke all on function public.doi_ban_giao_sx(uuid, uuid, text, text) from public, anon;
grant execute on function public.doi_ban_giao_sx(uuid, uuid, text, text) to authenticated;

commit;
