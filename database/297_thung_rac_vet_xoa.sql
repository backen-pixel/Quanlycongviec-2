-- 297: THÙNG RÁC VÀ VẾT XOÁ (docs/25 C1–C3; chạy lại đơn thật QLCV1, docs/24):
--   C1. ds_the_da_xoa(p_module_ma, p_tim): quản trị HST xem thẻ đã xoá (CRM, Sản xuất, Lắp đặt, module khác) trong các HST mình quản trị —
--       mới xoá trước, tối đa 300; không SĐT, không tiền. Khôi phục vẫn bằng khoi_phuc_the (244, chỉ quản trị HST).
--   C2. Xoá việc / xoá tệp để vết: trigger sau khi xoá ban_ghi_viec / ban_ghi_tep ghi một dòng nhat_ky (bảng con, id thẻ, tên việc / tệp,
--       lý do của giao dịch nếu có). chi_tiet_ban_ghi (thân 260) đưa các dòng này vào dòng thời gian: "Xoá việc …", "Xoá tệp …".
--   C3. dong_viec_con_mo(p_the, p_ids, p_ly_do): thẻ ĐÃ KẾT THÚC còn việc chưa xong (QLCV1: 19 việc mở lúc Hoàn thành) — người có quyền sửa thẻ
--       đánh dấu xong các việc đã chọn, kết quả ghi "Đóng khi thẻ kết thúc: <lý do>"; một dòng nhật ký "đóng N việc" vào dòng thời gian.
--       Không đụng chuyen_buoc (5 hàm chờ pkmax-bit / PR #22): chỉ giao diện nhắc, người bấm.
--   Hoàn tác: 297_thung_rac_vet_xoa_rollback.sql.
begin;

-- ── C1. Thùng rác ──
create function public.ds_the_da_xoa(p_module_ma text default null, p_tim text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $function$
declare v_tim text := nullif(trim(coalesce(p_tim, '')), '');
begin
  if not exists (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái xem được thùng rác' using errcode = '42501';
  end if;
  return (select coalesce(jsonb_agg(x.j order by x.luc desc), '[]') from (
    select b.da_xoa_luc luc, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module_ma', m.ma, 'module_ten', m.ten,
      'cong_ty', c.ten, 'giai_doan', g.ten, 'da_xoa_luc', b.da_xoa_luc, 'ly_do_xoa', b.ly_do_xoa,
      'nguoi_xoa', (select ho_ten from public.nhan_vien where id = b.da_xoa_boi),
      'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id)) j
    from public.ban_ghi b
    join public.module m on m.id = b.module_id
    join public.cong_ty c on c.id = b.cong_ty_id
    left join public.module_buoc g on g.id = b.buoc_id
    where b.da_xoa_luc is not null and b.he_sinh_thai_id in (select public.hst_toi_quan_tri())
      and (p_module_ma is null or m.ma = p_module_ma)
      and (v_tim is null or b.tieu_de ilike '%' || v_tim || '%' or b.so::text = v_tim or coalesce(b.ly_do_xoa, '') ilike '%' || v_tim || '%')
    order by b.da_xoa_luc desc limit 300) x);
end $function$;
revoke execute on function public.ds_the_da_xoa(text, text) from public, anon;
grant execute on function public.ds_the_da_xoa(text, text) to authenticated;

-- ── C2. Vết xoá việc / tệp ──
create function public.nhat_ky_xoa_con() returns trigger
language plpgsql security definer set search_path = '' as $function$
begin
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id, ly_do)
  select auth.uid(), tg_table_name, old.ban_ghi_id::text, 'DELETE',
         jsonb_build_object('id', old.id, 'ten', coalesce(to_jsonb(old) ->> 'tieu_de', to_jsonb(old) ->> 'ten')),
         b.cong_ty_id, b.he_sinh_thai_id, nullif(current_setting('app.ly_do', true), '')
  from public.ban_ghi b where b.id = old.ban_ghi_id;
  return null;
end $function$;
create trigger nhat_ky_xoa_viec after delete on public.ban_ghi_viec for each row execute function public.nhat_ky_xoa_con();
create trigger nhat_ky_xoa_tep after delete on public.ban_ghi_tep for each row execute function public.nhat_ky_xoa_con();

-- ── C3. Đóng việc còn mở của thẻ đã kết thúc ──
create function public.dong_viec_con_mo(p_the uuid, p_ids uuid[], p_ly_do text) returns int
language plpgsql security definer set search_path = '' as $function$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); n int;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  if b.id is null or not public.co_quyen_ban_ghi(p_the, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if b.ket_thuc_luc is null then raise exception 'Thẻ chưa kết thúc — làm xong từng việc như thường'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đóng việc'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  if coalesce(cardinality(p_ids), 0) = 0 then raise exception 'Chưa chọn việc nào'; end if;
  update public.ban_ghi_viec set xong_luc = now(), xong_boi = public.toi(),
    ket_qua = left(concat_ws(chr(10), ket_qua, 'Đóng khi thẻ kết thúc: ' || v_ly), 2000)
  where ban_ghi_id = p_the and xong_luc is null and id = any (p_ids);
  get diagnostics n = row_count;
  if n > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id, ly_do)
    values (auth.uid(), 'ban_ghi_viec', p_the::text, 'UPDATE', jsonb_build_object('so', n), b.cong_ty_id, b.he_sinh_thai_id, v_ly);
  end if;
  return n;
end $function$;
revoke execute on function public.dong_viec_con_mo(uuid, uuid[], text) from public, anon;
grant execute on function public.dong_viec_con_mo(uuid, uuid[], text) to authenticated;

-- ── chi_tiet_ban_ghi: thân 260 + dòng thời gian có vết xoá việc / tệp, đóng việc hàng loạt ──
CREATE OR REPLACE FUNCTION public.chi_tiet_ban_ghi(p_id uuid, p_khong_tien boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_tien boolean; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  -- p_khong_tien: AI / MCP đọc việc — không đọc tiền nên cũng không ghi "đã xem giá trị" vào nhật ký
  v_tien := not coalesce(p_khong_tien, false) and public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam');
  if v_tien then
    select gia_tri into v_gia from public.ban_ghi_nhay_cam where ban_ghi_id = p_id;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return to_jsonb(b) || jsonb_build_object(
    'gia_tri', v_gia,
    -- 243: bình luận (của người khác, mình xem được) mới hơn lần cuối mình mở tab Bình luận — cho số trên nhãn tab
    'binh_luan_chua_doc', (select count(*) from public.ban_ghi_binh_luan c
       where c.ban_ghi_id = p_id and c.nguoi_id is distinct from public.toi()
         and c.tao_luc > coalesce((select x.xem_luc from public.ban_ghi_binh_luan_xem x where x.ban_ghi_id = p_id and x.nhan_vien_id = public.toi()), '-infinity')
         and (not c.rieng or public.nv_xem_binh_luan(public.toi(), c.id))),
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
    'tiep_nhan_ten', (select ho_ten from public.nhan_vien where id = b.tiep_nhan_boi),   -- 260
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', nv.ho_ten, 'vai', n.vai) order by nv.ho_ten), '[]')
              from public.ban_ghi_nguoi n join public.nhan_vien nv on nv.id = n.nhan_vien_id where n.ban_ghi_id = p_id),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_id, 'sua'), 'chuyen_buoc', public.co_quyen_ban_ghi(p_id, 'chuyen_buoc'),
              'chot', public.co_quyen_ban_ghi(p_id, 'chot'), 'huy', public.co_quyen_ban_ghi(p_id, 'huy'), 'xem_tien', v_tien),
    -- luồng: bên đích của tôi (tóm tắt nếu được phép) và bên nguồn đã giao cho tôi; không có tiền
    'lien_ket', (select coalesce(jsonb_agg(x order by x ->> 'tao_luc'), '[]') from (
        select jsonb_build_object('chieu', 'di', 'tao_luc', lk.tao_luc, 'id', d.id, 'so', d.so, 'tieu_de', d.tieu_de,
                 'module', md.ten, 'module_ma', md.ma, 'cong_ty', cd.ten, 'buoc', bd.ten, 'buoc_loai', bd.loai, 'han_chot', d.han_chot,
                 'phu_trach', (select ho_ten from public.nhan_vien where id = d.phu_trach_id),
                 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem')) x
        from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module md on md.id = d.module_id
        join public.cong_ty cd on cd.id = d.cong_ty_id join public.module_buoc bd on bd.id = d.buoc_id
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem'))
        union all
        select jsonb_build_object('chieu', 've', 'tao_luc', lk.tao_luc, 'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de,
                 'module', ms.ten, 'module_ma', ms.ma, 'cong_ty', cs.ten, 'buoc', bs.ten, 'buoc_loai', bs.loai,
                 'mo_duoc', public.co_quyen_ban_ghi(s.id, 'xem'))
        from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id join public.module ms on ms.id = s.module_id
        join public.cong_ty cs on cs.id = s.cong_ty_id join public.module_buoc bs on bs.id = s.buoc_id
        where lk.dich_id = p_id) t(x)),
    'cho_duyet', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'trang_thai', r.trang_thai, 'ly_do', r.ly_do, 'tao_luc', r.tao_luc,
                    'duyet_luc', r.duyet_luc, 'nguoi_duyet', (select ho_ten from public.nhan_vien where id = r.nguoi_duyet),
                    'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro),
                    'duyet_duoc', r.trang_thai = 'cho' and public.co_the_duyet(r.cong_ty_id, r.vai_tro)) order by r.tao_luc), '[]')
                  from public.luong_cho_duyet r where r.ban_ghi_id = p_id),
    'dong_thoi_gian', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (
        select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'noi_dung', bl.noi_dung,
                 -- 226: 'loai' đã là loại dòng nên loại hoạt động mang khoá 'loai_hd'; tệp đã xoá khỏi thẻ thì tự rơi khỏi bình luận
                 'id', bl.id, 'cua_toi', coalesce(bl.nguoi_id = public.toi(), false), 'loai_hd', bl.loai, 'ket_qua', bl.ket_qua, 'sua_luc', bl.sua_luc,
                 'tep', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'duong', t.duong, 'loai', t.loai) order by t.tao_luc, t.id), '[]')
                         from public.ban_ghi_tep t where t.id = any(bl.tep) and t.ban_ghi_id = p_id),
                 -- 243: luồng trả lời một cấp, riêng tư, cảm xúc gom theo loại (tên người thả theo thứ tự thả)
                 'tra_loi_id', bl.tra_loi_id, 'rieng', bl.rieng,
                 'cam_xuc', (select coalesce(jsonb_agg(jsonb_build_object('ma', g.cam_xuc, 'nguoi', g.nguoi, 'cua_toi', g.cua_toi) order by g.dau), '[]')
                   from (select cx.cam_xuc, jsonb_agg(nx.ho_ten order by cx.tao_luc) nguoi, bool_or(cx.nhan_vien_id = public.toi()) cua_toi, min(cx.tao_luc) dau
                         from public.ban_ghi_binh_luan_cam_xuc cx join public.nhan_vien nx on nx.id = cx.nhan_vien_id
                         where cx.binh_luan_id = bl.id group by cx.cam_xuc) g)) x
        from public.ban_ghi_binh_luan bl join public.nhan_vien nv on nv.id = bl.nguoi_id
        where bl.ban_ghi_id = p_id and (not bl.rieng or public.nv_xem_binh_luan(public.toi(), bl.id))
        union all
        select jsonb_build_object('loai', case
                 -- 297: vết xoá việc / tệp, đóng việc còn mở hàng loạt
                 when k.bang = 'ban_ghi_viec' and k.hanh_dong = 'DELETE' then 'xoa_viec'
                 when k.bang = 'ban_ghi_tep' then 'xoa_tep'
                 when k.bang = 'ban_ghi_viec' then 'dong_viec'
                 when k.hanh_dong = 'INSERT' then 'tao'
                 when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                 when k.bang = 'ban_ghi_nhay_cam' then 'gia_tri'
                 when k.bang = 'ban_ghi_nguoi' then 'nguoi'
                 else 'sua' end,
               'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do, 'ten', k.truoc ->> 'ten', 'so', (k.truoc ->> 'so')::int,   -- 297
               'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
               'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
               'cot_doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then
                 (select coalesce(jsonb_agg(c), '[]') from jsonb_object_keys(k.sau) c
                  where c not in ('cap_nhat_luc', 'buoc_id', 'ket_thuc_luc', 'luong_phien_ban_id', 'luong_nut')
                    and (k.sau -> c) is distinct from (k.truoc -> c)) end,
               -- 226: giá trị cũ → mới của hạn chót và người phụ trách (tên); không đổi cột nào trong hai cột thì null
               'doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then nullif(
                 case when (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot')
                      then jsonb_build_object('han_chot', jsonb_build_object('cu', k.truoc -> 'han_chot', 'moi', k.sau -> 'han_chot')) else '{}'::jsonb end
                 || case when (k.truoc ->> 'phu_trach_id') is distinct from (k.sau ->> 'phu_trach_id')
                      then jsonb_build_object('phu_trach', jsonb_build_object(
                        'cu', (select ho_ten from public.nhan_vien where id = (k.truoc ->> 'phu_trach_id')::uuid),
                        'moi', (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid))) else '{}'::jsonb end,
                 '{}'::jsonb) end)
        from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi', 'ban_ghi_viec', 'ban_ghi_tep') and k.hanh_dong <> 'XEM'
          -- lần hệ thống gắn bản ghi vào luồng không phải thao tác của người dùng
          and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                   and (k.sau - 'luong_phien_ban_id' - 'luong_nut') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut'))
      ) t(x)));
end $function$;

commit;
