-- 525: SOÁT LẮP ĐẶT C1 (docs/soat/lap-dat.md) — SĐT khách trong tiêu đề ("Tên — SĐT", lead tạo tay ở ModulePage) không tới người
--   không mở được deal. Luật đã có: docs/13 TT6 luật 6 [mặc định 21/11], 298 V1 — đội lắp thấy tên + địa chỉ, SĐT xem qua
--   xem_sdt_lenh_lap (có nhật ký). SIẾT, không mở thêm gì cho ai.
--   · bo_sdt(text): bỏ số điện thoại (0… 10–11 số, +84 / 84…; cho phép cách, chấm, gạch) cùng nhãn "SĐT:" / dấu "—" đứng trước; giữ tên khách.
--   · Trigger che_sdt_tieu_de (before insert / update of tieu_de, doi_tac_id): thẻ Sản xuất / Lắp đặt KHÔNG gắn khách → tiêu đề bỏ SĐT.
--     Không gắn khách = người của thẻ không đọc được bảng khách (298: thẻ Lắp đặt luôn không gắn; 490/491: thẻ SX công ty khác không gắn).
--     Bắt mọi đường tạo thẻ (tao_the_ldvc, tao_the_san_xuat, tao_sx_con, đơn làm lại) mà không sửa thân các hàm đó; chạy trước insert
--     nên dòng nhật ký tạo thẻ cũng không có SĐT.
--   · Tóm tắt thẻ mà người xem KHÔNG mở được trả bo_sdt(tiêu đề): tom_tat_the (thân 281 — hành trình, thông tin lệnh, dự án),
--     thong_tin_lenh.deal (thân 298), chi_tiet_ban_ghi.lien_ket (thân 297). Người mở được thẻ thấy như cũ.
--   · Dữ liệu cũ: thẻ SX / Lắp đặt không gắn khách có SĐT trong tiêu đề → bỏ SĐT (như 298 làm với mô tả).
--   Không sửa 5 hàm chung, gop_doi_tac, tao_the_ldvc, tao_the_san_xuat, tao_sx_con, tra_lap_dat (đọc tiêu đề thẻ Lắp đặt đã che).
--   Hoàn tác: 525_che_sdt_tieu_de_rollback.sql (tiêu đề đã che không khôi phục).
begin;

create function public.bo_sdt(p text) returns text
language sql immutable set search_path to '' as $function$
  -- "Nguyễn Thị Lan — 0903 298 298 muốn làm tủ" → "Nguyễn Thị Lan muốn làm tủ"; chỉ còn SĐT → "(đã ẩn SĐT)"
  select case when p is not null then coalesce(nullif(
    regexp_replace(regexp_replace(regexp_replace(p,
      '\s*[—:-]?\s*(?:[sS][đĐdD][tT]\s*:?\s*)?(?:\+?84|0)(?:[ .-]?\d){9,10}', ' ', 'g'),
      '\s{2,}', ' ', 'g'),
      '^[\s—:-]+|[\s—:-]+$', '', 'g'), ''), '(đã ẩn SĐT)') end
$function$;
revoke execute on function public.bo_sdt(text) from public, anon;

create function public.che_sdt_tieu_de() returns trigger
language plpgsql security definer set search_path to '' as $function$
begin
  if (select ma from public.module where id = new.module_id) in ('san_xuat', 'ldvc') then
    new.tieu_de := public.bo_sdt(new.tieu_de);
  end if;
  return new;
end $function$;
create trigger che_sdt_tieu_de before insert or update of tieu_de, doi_tac_id on public.ban_ghi
  for each row when (new.doi_tac_id is null and new.tieu_de ~ '[0-9]') execute function public.che_sdt_tieu_de();
revoke execute on function public.che_sdt_tieu_de() from public, anon, authenticated;

-- ── tom_tat_the: thân 281, tiêu đề bỏ SĐT khi người xem không mở được thẻ ──
CREATE OR REPLACE FUNCTION public.tom_tat_the(p_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', case when public.co_quyen_ban_ghi(b.id, 'xem') then b.tieu_de else public.bo_sdt(b.tieu_de) end,   -- 525
           'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'buoc', mb.ten, 'buoc_loai', mb.loai, 'han_chot', b.han_chot, 'ket_thuc_luc', b.ket_thuc_luc,
           'qua_han', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'mo_duoc', public.co_quyen_ban_ghi(b.id, 'xem'),
           -- 270: kế hoạch SX & VC/LĐ
           'cong_ty_id', b.cong_ty_id, 'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'gio_giao', b.gio_giao, 'tiep_nhan_luc', b.tiep_nhan_luc)
  from public.ban_ghi b join public.module m on m.id = b.module_id join public.cong_ty c on c.id = b.cong_ty_id
  left join public.module_buoc mb on mb.id = b.buoc_id
  where b.id = p_id
$function$;

-- ── thong_tin_lenh: thân 298, tiêu đề deal bỏ SĐT khi người xem không mở được deal ──
CREATE OR REPLACE FUNCTION public.thong_tin_lenh(p_the uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_goc uuid; v_canh text;
begin
  select * into b from public.ban_ghi where id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  if v_ma not in ('san_xuat', 'ldvc') then raise exception 'Thông tin lệnh chỉ có ở thẻ Sản xuất / Lắp đặt'; end if;
  v_deal := public.the_deal_goc(p_the);
  -- thẻ nguồn trực tiếp là thẻ Sản xuất: đơn gốc (thẻ SX) hoặc thẻ SX của thẻ Lắp đặt
  select lk.nguon_id, lk.canh_id into v_goc, v_canh from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id
  join public.module m on m.id = s.module_id where lk.dich_id = p_the and m.ma = 'san_xuat' order by lk.tao_luc limit 1;
  return jsonb_build_object(
    'deal', (select jsonb_build_object('id', d.id, 'so', d.so, 'tieu_de', case when public.co_quyen_ban_ghi(d.id, 'xem') then d.tieu_de else public.bo_sdt(d.tieu_de) end,   -- 525
             'cong_ty', c.ten, 'sale', nv.ho_ten, 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem'))
             from public.ban_ghi d join public.cong_ty c on c.id = d.cong_ty_id left join public.nhan_vien nv on nv.id = d.phu_trach_id where d.id = v_deal),
    'goc', case when v_goc is not null then public.tom_tat_the(v_goc) || jsonb_build_object('kieu', case split_part(v_canh, ':', 2) when 'phat_sinh' then 'phat_sinh'
             when 'xuong_khac' then 'xuong_khac' when 'ldvc' then 'lap_dat' else 'khac' end) end,
    'lap_dat', case when v_ma = 'san_xuat' then (select public.tom_tat_the(x) from (select public.the_ldvc_cua(p_the) x) y where x is not null) end,
    'con', (select coalesce(jsonb_agg(public.tom_tat_the(lk.dich_id) || jsonb_build_object('kieu', split_part(lk.canh_id, ':', 2)) order by lk.tao_luc), '[]')
            from public.ban_ghi_lien_ket lk where lk.nguon_id = p_the and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%')),
    'ngay_xong_kh', b.ngay_xong_kh,
    'cho_xuong', v_ma = 'ldvc' and v_goc is not null and not public.xuong_da_ban_giao(v_goc),   -- 279: Lắp đặt tạm
    -- 298: deal gốc đã Thua / huỷ hoặc bị xoá → giao diện hiện dải "dừng làm"
    'deal_dung', (select case when d.da_xoa_luc is not null then 'xoa' when g.loai = 'huy' then 'huy' end
                  from public.ban_ghi d left join public.module_buoc g on g.id = d.buoc_id where d.id = v_deal));
end $function$;

-- ── chi_tiet_ban_ghi: thân 297, liên kết tới thẻ không mở được thì tiêu đề bỏ SĐT ──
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
        select jsonb_build_object('chieu', 'di', 'tao_luc', lk.tao_luc, 'id', d.id, 'so', d.so, 'tieu_de', case when public.co_quyen_ban_ghi(d.id, 'xem') then d.tieu_de else public.bo_sdt(d.tieu_de) end,   -- 525
                 'module', md.ten, 'module_ma', md.ma, 'cong_ty', cd.ten, 'buoc', bd.ten, 'buoc_loai', bd.loai, 'han_chot', d.han_chot,
                 'phu_trach', (select ho_ten from public.nhan_vien where id = d.phu_trach_id),
                 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem')) x
        from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module md on md.id = d.module_id
        join public.cong_ty cd on cd.id = d.cong_ty_id join public.module_buoc bd on bd.id = d.buoc_id
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem'))
        union all
        select jsonb_build_object('chieu', 've', 'tao_luc', lk.tao_luc, 'id', s.id, 'so', s.so, 'tieu_de', case when public.co_quyen_ban_ghi(s.id, 'xem') then s.tieu_de else public.bo_sdt(s.tieu_de) end,   -- 525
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

-- ── dữ liệu cũ ──
select set_config('app.ly_do', '525: bỏ SĐT khách khỏi tiêu đề thẻ Sản xuất / Lắp đặt không gắn khách (soát Lắp đặt C1)', true);
update public.ban_ghi b set tieu_de = public.bo_sdt(b.tieu_de)
from public.module m
where m.id = b.module_id and m.ma in ('san_xuat', 'ldvc') and b.doi_tac_id is null and b.tieu_de is distinct from public.bo_sdt(b.tieu_de);
select set_config('app.ly_do', '', true);

insert into public.schema_migrations (ten) values ('525_che_sdt_tieu_de');

commit;
