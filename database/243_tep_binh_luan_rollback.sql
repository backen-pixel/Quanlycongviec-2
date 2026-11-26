-- HOÀN TÁC 243: bỏ trả lời theo luồng, cờ riêng tư, cảm xúc, đã xem; ds_tep_ban_ghi bỏ giai đoạn của việc.
--   MẤT: tra_loi_id / rieng của bình luận (bình luận riêng trở thành công khai với người xem được thẻ!), mọi cảm xúc và lần xem.
--   Năm hàm về thân trước 243 (lấy trên DB dev sau 241, 26/11/2026).
begin;

drop function public.da_xem_binh_luan(uuid);
drop function public.cam_xuc_binh_luan(uuid, text);
drop table public.ban_ghi_binh_luan_xem;
drop table public.ban_ghi_binh_luan_cam_xuc;

drop policy doc on public.ban_ghi_binh_luan;
create policy doc on public.ban_ghi_binh_luan for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));

drop function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean, uuid, boolean);

CREATE OR REPLACE FUNCTION public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] DEFAULT '{}'::uuid[], p_loai text DEFAULT 'ghi_chu'::text, p_ket_qua text DEFAULT NULL::text, p_tep uuid[] DEFAULT '{}'::uuid[], p_tat_ca boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid; v_nhac uuid[]; v_nv uuid; b public.ban_ghi; v_loai text := coalesce(p_loai, 'ghi_chu'); v_tep uuid[];
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  if v_loai not in ('ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia') then raise exception 'Loại hoạt động không hợp lệ'; end if;
  select * into b from public.ban_ghi where id = p_id;
  select coalesce(array_agg(x), '{}') into v_nhac from (
    select x from (
      select distinct x from unnest(coalesce(p_nhac, '{}')) x
      where x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id) limit 20) s
    union
    select x from (select b.phu_trach_id union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.vai = 'tham_gia') a(x)
    where coalesce(p_tat_ca, false) and x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id)) u;
  select coalesce(array_agg(t.id), '{}') into v_tep from (
    select id from public.ban_ghi_tep where ban_ghi_id = p_id and id = any(coalesce(p_tep, '{}')) order by tao_luc, id limit 10) t;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung, nhac_ten, loai, ket_qua, tep)
  values (p_id, public.toi(), trim(p_noi_dung), v_nhac, v_loai,
    case when v_loai <> 'ghi_chu' then nullif(trim(left(p_ket_qua, 500)), '') end, v_tep) returning id into v_id;
  if cardinality(v_nhac) > 0 then
    foreach v_nv in array v_nhac loop
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_nv,
        (select ho_ten from public.nhan_vien where id = public.toi()) || ' nhắc bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
    end loop;
  end if;
  return v_id;
end $function$;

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
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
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
                         from public.ban_ghi_tep t where t.id = any(bl.tep) and t.ban_ghi_id = p_id)) x
        from public.ban_ghi_binh_luan bl join public.nhan_vien nv on nv.id = bl.nguoi_id where bl.ban_ghi_id = p_id
        union all
        select jsonb_build_object('loai', case
                 when k.hanh_dong = 'INSERT' then 'tao'
                 when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                 when k.bang = 'ban_ghi_nhay_cam' then 'gia_tri'
                 when k.bang = 'ban_ghi_nguoi' then 'nguoi'
                 else 'sua' end,
               'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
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
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
          -- lần hệ thống gắn bản ghi vào luồng không phải thao tác của người dùng
          and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                   and (k.sau - 'luong_phien_ban_id' - 'luong_nut') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut'))
      ) t(x)));
end $function$;

CREATE OR REPLACE FUNCTION public.ds_tep_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    where t.ban_ghi_id = p_ban_ghi);
end $function$;

CREATE OR REPLACE FUNCTION public.tong_quan_module(p_cong_ty uuid, p_module uuid, p_tu date, p_den date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ma text; kq jsonb; v_tien boolean;
        v_nay timestamptz := date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
        v_homnay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
        -- kỳ liền trước: tròn tháng (1/x → cuối tháng y) thì lùi đúng số tháng, còn lại lùi đúng số ngày
        v_tron_thang boolean := p_tu = date_trunc('month', p_tu)::date and p_den = (date_trunc('month', p_den) + interval '1 month - 1 day')::date;
        v_tu_truoc date; v_den_truoc date;
        v_tu timestamptz; v_den timestamptz; v_tu2 timestamptz; v_den2 timestamptz;
begin
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 730 then raise exception 'Kỳ không hợp lệ (tối đa 2 năm)' using errcode = '22023'; end if;
  -- module phải thuộc HST của công ty (không đọc cấu hình giai đoạn của HST khác)
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;

  if v_tron_thang then
    v_tu_truoc := (p_tu - ((date_part('year', p_den) - date_part('year', p_tu)) * 12 + date_part('month', p_den) - date_part('month', p_tu) + 1)::int * interval '1 month')::date;
    v_den_truoc := p_tu - 1;
  else
    v_tu_truoc := p_tu - (p_den - p_tu + 1); v_den_truoc := p_tu - 1;
  end if;
  v_tu := p_tu::timestamp at time zone 'Asia/Ho_Chi_Minh';   v_den := (p_den + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh';
  v_tu2 := v_tu_truoc::timestamp at time zone 'Asia/Ho_Chi_Minh'; v_den2 := v_tu;

  with tq_the as materialized (
    select x.*, case when x.duoc_tien then nc.gia_tri end gia_tri
    from (
      select b.id, b.so, b.tieu_de, b.buoc_id, mb.loai, b.phu_trach_id, b.khu_vuc_id, b.han_chot, b.tao_luc, b.ket_thuc_luc, d.nguon,
             (select coalesce(jsonb_agg(distinct k.ten), '[]') from public.kh_hoi_thoai h
                join public.ket_noi_kenh k on k.id = h.ket_noi_id where h.ban_ghi_id = b.id) trang,
             public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) duoc_tien
      from public.ban_ghi b
      join public.module_buoc mb on mb.id = b.buoc_id
      left join public.doi_tac d on d.id = b.doi_tac_id
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module
        -- chỉ thẻ có thể vào một chỉ số (đang mở / kết thúc hoặc tạo từ mốc sớm nhất: tháng này, 90 ngày, đầu kỳ trước) — bỏ lịch sử cũ trước khi kiểm phạm vi
        and (b.ket_thuc_luc is null or b.ket_thuc_luc >= least(v_thang, v_nay - interval '89 days', v_tu2) or b.tao_luc >= least(v_nay - interval '29 days', v_tu2))
        and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)) x
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = x.id),
  -- cùng một cách tính cho kỳ này và kỳ trước
  ky as (select k.ten, k.tu, k.den,
                (select count(*) from tq_the where tao_luc >= k.tu and tao_luc < k.den) moi,
                (select count(*) from tq_the where loai = 'thang' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) chot,
                (select sum(gia_tri) from tq_the where loai = 'thang' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) chot_gia_tri,
                (select count(*) from tq_the where loai = 'huy' and ket_thuc_luc >= k.tu and ket_thuc_luc < k.den) thua
         from (values ('ky', v_tu, v_den), ('ky_truoc', v_tu2, v_den2)) k(ten, tu, den))
  select jsonb_build_object(
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from tq_the),
    -- thấy tiền chỉ một phần thẻ (vd quản lý: thấy thẻ cấp dưới, tiền chỉ của mình) → giao diện ghi "một phần"
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from tq_the),
    'mo', (select count(*) from tq_the where ket_thuc_luc is null),
    'mo_gia_tri', (select sum(gia_tri) from tq_the where ket_thuc_luc is null),
    'moi_7_ngay', (select count(*) from tq_the where tao_luc >= v_nay - interval '6 days'),
    'chot_thang_nay', (select count(*) from tq_the where loai = 'thang' and ket_thuc_luc >= v_thang),
    'chot_thang_nay_gia_tri', (select sum(gia_tri) from tq_the where loai = 'thang' and ket_thuc_luc >= v_thang),
    'thua_thang_nay', (select count(*) from tq_the where loai = 'huy' and ket_thuc_luc >= v_thang),
    -- tỉ lệ chốt 90 ngày: thắng / (thắng + thua) trong các thẻ kết thúc 90 ngày qua
    'ti_le_chot_90', (select round(100.0 * count(*) filter (where loai = 'thang') / nullif(count(*), 0)) from tq_the
                      where loai in ('thang', 'huy') and ket_thuc_luc >= v_nay - interval '89 days'),
    'qua_han', (select count(*) from tq_the where ket_thuc_luc is null and han_chot < v_homnay),
    'hom_nay', (select count(*) from tq_the where ket_thuc_luc is null and han_chot = v_homnay),
    'ky', (select jsonb_build_object('tu', p_tu, 'den', p_den, 'moi', moi, 'chot', chot, 'chot_gia_tri', chot_gia_tri, 'thua', thua,
                                     'ti_le_chot', round(100.0 * chot / nullif(chot + thua, 0))) from ky where ten = 'ky'),
    'ky_truoc', (select jsonb_build_object('tu', v_tu_truoc, 'den', v_den_truoc, 'moi', moi, 'chot', chot, 'chot_gia_tri', chot_gia_tri, 'thua', thua,
                                           'ti_le_chot', round(100.0 * chot / nullif(chot + thua, 0))) from ky where ten = 'ky_truoc'),
    'theo_buoc', (select coalesce(jsonb_agg(jsonb_build_object('id', mb.id, 'ten', mb.ten, 'loai', mb.loai, 'so', s.so, 'gia_tri', s.gia_tri)
                                            order by mb.thu_tu), '[]')
                  from public.module_buoc mb
                  -- giai đoạn đang chạy: thẻ đang mở; giai đoạn kết thúc: thẻ kết thúc trong kỳ
                  cross join lateral (select count(t.id) so, sum(t.gia_tri) gia_tri from tq_the t where t.buoc_id = mb.id
                    and case when mb.loai in ('thang', 'huy') then t.ket_thuc_luc >= v_tu and t.ket_thuc_luc < v_den else t.ket_thuc_luc is null end) s
                  where mb.module_id = p_module and mb.dang_hoat_dong),
    'theo_nguon', (select coalesce(jsonb_agg(jsonb_build_object('nguon', nguon, 'so', so) order by so desc), '[]') from (
                     select coalesce(nullif(nguon, ''), 'khac') nguon, count(*) so from tq_the where tao_luc >= v_nay - interval '29 days' group by 1) s),
    -- lead theo Trang / OA 30 ngày: thẻ nhắn vào nhiều Trang thì tính cho từng Trang
    'theo_trang', (select coalesce(jsonb_agg(jsonb_build_object('trang', trang, 'so', so) order by so desc), '[]') from (
                     select t.trang, count(*) so from tq_the x, lateral jsonb_array_elements_text(x.trang) t(trang)
                     where x.tao_luc >= v_nay - interval '29 days' group by 1) s),
    'theo_nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', s.phu_trach_id, 'ho_ten', coalesce(nv.ho_ten, 'Chưa giao'),
                                                               'mo', s.mo, 'qua_han', s.qua_han, 'gia_tri', s.gia_tri) order by s.mo desc), '[]')
                   from (select phu_trach_id, count(*) mo, count(*) filter (where han_chot < v_homnay) qua_han, sum(gia_tri) gia_tri
                         from tq_the where ket_thuc_luc is null group by phu_trach_id) s
                   left join public.nhan_vien nv on nv.id = s.phu_trach_id),
    'so_khu_vuc', (select count(*) from public.khu_vuc where cong_ty_id = p_cong_ty and dang_hoat_dong),
    'theo_khu_vuc', (select coalesce(jsonb_agg(jsonb_build_object('id', s.khu_vuc_id, 'ten', coalesce(kv.ten, 'Chưa gán khu vực'),
                                                                 'mo', s.mo, 'chot', s.chot, 'gia_tri', s.gia_tri) order by s.mo desc, s.chot desc), '[]')
                     from (select khu_vuc_id, count(*) filter (where ket_thuc_luc is null) mo,
                                  count(*) filter (where loai = 'thang' and ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) chot,
                                  sum(gia_tri) filter (where loai = 'thang' and ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) gia_tri
                           from tq_the where ket_thuc_luc is null or (ket_thuc_luc >= v_tu and ket_thuc_luc < v_den) group by khu_vuc_id) s
                     left join public.khu_vuc kv on kv.id = s.khu_vuc_id),
    'qua_han_ds', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'so', t.so, 'tieu_de', t.tieu_de, 'han_chot', t.han_chot,
                                                               'phu_trach', nv.ho_ten) order by t.han_chot), '[]')
                   from (select * from tq_the where ket_thuc_luc is null and han_chot < v_homnay order by han_chot limit 8) t
                   left join public.nhan_vien nv on nv.id = t.phu_trach_id),
    -- shortcut: chỉ hoạt động trên thẻ trong tq_the (đã lọc phạm vi + mốc thời gian), bình luận trên thẻ đã đóng lâu không vào đây
    'hoat_dong_gan_day', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (select x from (
        (select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'ban_ghi_id', t.id, 'so', t.so, 'tieu_de', t.tieu_de,
                                   'noi_dung', left(bl.noi_dung, 120)) x
         from public.ban_ghi_binh_luan bl join tq_the t on t.id = bl.ban_ghi_id left join public.nhan_vien nv on nv.id = bl.nguoi_id
         order by bl.tao_luc desc limit 10)
        union all
        (select jsonb_build_object('loai', case when k.hanh_dong = 'INSERT' then 'tao' else 'buoc' end, 'luc', k.luc, 'nguoi', nv.ho_ten,
                                   'ban_ghi_id', t.id, 'so', t.so, 'tieu_de', t.tieu_de,
                                   'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid)) x
         from public.nhat_ky k join tq_the t on t.id::text = k.ban_ghi_id left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
         where k.cong_ty_id = p_cong_ty and k.bang = 'ban_ghi'
           and (k.hanh_dong = 'INSERT' or (k.hanh_dong = 'UPDATE' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')))
         order by k.luc desc limit 10)) u
        order by x ->> 'luc' desc limit 10) s)
  ) into kq;
  v_tien := (kq ->> 'xem_tien')::boolean;

  if v_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma || ':tong_quan', 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return kq;
end $function$;

CREATE OR REPLACE FUNCTION public.bcn_crm_lich_su(p_cong_ty uuid, p_nv uuid, p_ngay date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_uid uuid; v_tu timestamptz := public.bcn_dau_ngay(p_ngay); v_den timestamptz := public.bcn_dau_ngay(p_ngay + 1);
begin
  if public.toi() is null or p_cong_ty not in (select public.cong_ty_cua_toi()) or not public.bcn_xem_duoc(p_nv, p_cong_ty) then
    raise exception 'Không có quyền xem việc của người này' using errcode = '42501';
  end if;
  select auth_user_id into v_uid from public.nhan_vien where id = p_nv;
  return (with su as (
      select k.luc, case when k.hanh_dong = 'INSERT' then 'tao' when k.hanh_dong = 'DELETE' then 'xoa'
                         when (k.sau ->> 'buoc_id') is distinct from (k.truoc ->> 'buoc_id') then 'chuyen'
                         when (k.sau ->> 'phu_trach_id') is distinct from (k.truoc ->> 'phu_trach_id') then 'giao' else 'sua' end loai,
        k.ban_ghi_id::uuid bg, coalesce(k.sau, k.truoc) dong,
        jsonb_build_object(
          'tu', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
          'den', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
          'phu_trach', (select ho_ten from public.nhan_vien where id = (k.sau ->> 'phu_trach_id')::uuid),
          'truong', case when k.hanh_dong = 'UPDATE' then (select coalesce(jsonb_agg(e.key), '[]') from jsonb_each(k.sau) e
                      where e.value is distinct from k.truoc -> e.key and e.key not in ('cap_nhat_luc')) end) ct
      from public.nhat_ky k
      where k.nguoi = v_uid and k.bang = 'ban_ghi' and k.hanh_dong in ('INSERT', 'UPDATE', 'DELETE') and k.cong_ty_id = p_cong_ty
        and k.luc >= v_tu and k.luc < v_den
      union all
      select bl.tao_luc, 'binh_luan', bl.ban_ghi_id, null, jsonb_build_object('noi_dung', left(bl.noi_dung, 300))
      from public.ban_ghi_binh_luan bl join public.ban_ghi b on b.id = bl.ban_ghi_id
      where bl.nguoi_id = p_nv and b.cong_ty_id = p_cong_ty and bl.tao_luc >= v_tu and bl.tao_luc < v_den
      union all
      select v.xong_luc, 'viec_xong', v.ban_ghi_id, null, jsonb_build_object('viec', v.tieu_de)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.nguoi_lam_id = p_nv and b.cong_ty_id = p_cong_ty and v.xong_luc >= v_tu and v.xong_luc < v_den
      union all
      select v.tao_luc, 'viec_giao', v.ban_ghi_id, null, jsonb_build_object('viec', v.tieu_de, 'nguoi_lam', (select ho_ten from public.nhan_vien where id = v.nguoi_lam_id))
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.tao_boi = p_nv and b.cong_ty_id = p_cong_ty and v.tao_luc >= v_tu and v.tao_luc < v_den
      union all
      select t.luc, 'tin_ra', t.ban_ghi_id, null, '{}'::jsonb
      from public.kh_tin_nhan t join public.kh_hoi_thoai h on h.id = t.hoi_thoai_id
      where t.nguoi_gui = p_nv and t.chieu = 'ra' and h.cong_ty_id = p_cong_ty and t.luc >= v_tu and t.luc < v_den
    )
    select jsonb_build_object('nhan_vien_id', p_nv, 'ho_ten', (select ho_ten from public.nhan_vien where id = p_nv), 'ngay', p_ngay,
      'bcn_id', (select id from public.bcn where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and ngay = p_ngay),
      'su_kien', coalesce(jsonb_agg(jsonb_build_object('luc', s.luc, 'loai', s.loai, 'ct', s.ct, 'ban_ghi_id', s.bg, 'con', b.id is not null,
          'so', coalesce(b.so, (s.dong ->> 'so')::int), 'tieu_de', coalesce(b.tieu_de, s.dong ->> 'tieu_de'), 'module', m.ten, 'module_ma', m.ma)
        order by s.luc), '[]'))
    from (select * from su order by luc limit 500) s
    left join public.ban_ghi b on b.id = s.bg
    left join public.module m on m.id = coalesce(b.module_id, (s.dong ->> 'module_id')::uuid));
end $function$;

revoke all on function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean) from public, anon;
grant execute on function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean) to authenticated;

drop function public.toi_xem_binh_luan(uuid);
drop function public.nv_xem_binh_luan(uuid, uuid);
alter table public.ban_ghi_binh_luan drop column tra_loi_id, drop column rieng;

commit;
