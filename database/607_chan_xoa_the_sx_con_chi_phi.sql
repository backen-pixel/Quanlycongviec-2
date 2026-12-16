-- DOI-AI
-- 607 (T-500, soát bù PR #29: SB29-c5; .team/kiem-duyet/T-soat-bu-29-tong.md mục 2.1): xoa_the — không xoá thẻ Sản xuất còn đơn mua hoặc lệnh lắp đang mở.
--   Lỗi: 480 chỉ chặn xoá thẻ CRM (hoá đơn, khoản thu, thẻ con). Thẻ Sản xuất xoá được dù còn đơn mua chưa huỷ hoặc lệnh lắp / thẻ con đang mở: cây tính chi phí
--     của tien_du_an (299) bỏ thẻ đã xoá và cả nhánh dưới nó → chi phí rơi khỏi tiền dự án, lãi gộp bị thổi lên; bàn giao lại (294) xoá liên kết cũ nên khôi phục không nối lại.
--   Sửa (soát vòng 1 của T-500: bản đầu chỉ đếm đơn mua trên chính thẻ và con trực tiếp đang mở → còn ba đường hở): chặn theo ĐÚNG cây và tiêu chí của tien_du_an (606):
--     cây thẻ san_xuat / ldvc chưa xoá dưới thẻ (sâu tới 4 tầng), KHÔNG xét ket_thuc_luc. Chặn khi trong cây còn (a) đơn mua chưa huỷ (kể cả nháp, như chặn đổi xưởng 522)
--     của thẻ hoặc thẻ Sản xuất con; (b) phát sinh có phí của CHÍNH thẻ; (c) thẻ con có giá trị lắp đặt (ldvc, kể cả đã kết thúc) hoặc phát sinh có phí → câu lỗi nêu số từng loại (không số tiền).
--     Muốn xoá: huỷ đơn mua; thẻ đã có chi phí thì giữ lại (thẻ con đã xoá thì không còn nằm trong tien_du_an).
--     Thẻ con kế hoạch lắp chưa có chi phí vẫn không chặn: giữ luồng "bàn giao nhầm xưởng, xoá thẻ rồi bàn giao lại" của 294. Thẻ khác, thẻ Sản xuất trống, thẻ CRM: như cũ (480).
--   Thân = bản 480 của pkmax-bit + CHỈ CHÈN hai khối đánh dấu /* 607 */ (khai báo + đoạn kiểm sau khối CRM). Không đổi chữ ký / quyền.
--   SIẾT: người có quyền Chốt không còn xoá được thẻ Sản xuất đang có chi phí / lệnh con. Lui: 607_chan_xoa_the_sx_con_chi_phi_rollback.sql. Test: database/tests/607_chan_xoa_the_sx_con_chi_phi.test.sql.
begin;

-- xoa_the (thân 480 + 607 chỉ chèn khối, đánh dấu /* 607 */)
create or replace function public.xoa_the(p_the uuid, p_ly_do text, p_chan_sdt boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); v_sdt text; v_chan boolean := false; v_hd int; v_thu int; v_con int; /* 607 */ v_dm int; v_ld int; v_ps int; v_cay uuid[]; /* 607 */
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- thẻ đã xoá cũng rơi vào đây (pham_vi_ban_ghi coi là ngoài phạm vi)
  if b.id is null or not public.co_quyen_ban_ghi(p_the, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để xoá thẻ này' using errcode = '42501';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do xoá thẻ'; end if;
  -- 480: deal còn tiền / thẻ con đang chạy thì không xoá — chuyển Thua / huỷ
  if (select ma from public.module where id = b.module_id) = 'crm' then
    select count(*) filter (where c.loai = 'hoa_don' and c.trang_thai <> 'huy'),
           coalesce(sum((select count(*) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
      into v_hd, v_thu from public.chung_tu c where c.ban_ghi_id = p_the;
    select count(*) into v_con from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.dich_id
    where lk.nguon_id = p_the and x.da_xoa_luc is null and x.ket_thuc_luc is null;
    if v_hd + v_thu + v_con > 0 then
      raise exception 'Không xoá được deal còn %. Muốn dừng deal: chuyển sang cột Thua / huỷ (giữ chứng từ, thẻ con cùng công ty tự khoá)',
        concat_ws(', ', case when v_hd > 0 then v_hd || ' hoá đơn chưa huỷ' end, case when v_thu > 0 then v_thu || ' khoản thu' end,
                  case when v_con > 0 then v_con || ' thẻ con đang mở' end);
    end if;
  end if; /* 607 */ if (select ma from public.module where id = b.module_id) = 'san_xuat' then with recursive c(id, sau) as (select p_the, 0 union all select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id join public.module tm on tm.id = t.module_id and tm.ma in ('san_xuat', 'ldvc') where c.sau < 4) select array_agg(distinct id) into v_cay from c; select count(distinct m.id) into v_dm from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua m on m.id = l.don_mua_id where y.ban_ghi_id = any (v_cay) and m.trang_thai <> 'huy'; select count(*) into v_ps from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = p_the and ps.co_phi; select count(*) into v_ld from public.ban_ghi x where x.id = any (v_cay) and x.id <> p_the and (exists (select 1 from public.ban_ghi_nhay_cam nc join public.module xm on xm.id = x.module_id and xm.ma = 'ldvc' where nc.ban_ghi_id = x.id and nc.gia_tri is not null) or exists (select 1 from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = x.id and ps.co_phi)); if v_dm + v_ld + v_ps > 0 then raise exception 'Không xoá được thẻ Sản xuất còn %. Chi phí của đơn mua, lệnh lắp và phát sinh sẽ rơi khỏi tiền dự án và lãi gộp. Muốn dừng thẻ: huỷ đơn mua; thẻ đã có chi phí thì giữ lại, không xoá', concat_ws(', ', case when v_dm > 0 then v_dm || ' đơn mua chưa huỷ' end, case when v_ld > 0 then v_ld || ' thẻ con có chi phí' end, case when v_ps > 0 then v_ps || ' khoản phát sinh có phí' end); end if; end if; /* 607 */
  if coalesce(p_chan_sdt, false) then
    select public.chuan_sdt(x.sdt) into v_sdt from public.doi_tac x where x.id = b.doi_tac_id;
    if v_sdt is null or v_sdt !~ '^\+?[0-9]{8,15}$' or public.sdt9(v_sdt) is null then raise exception 'Khách của thẻ chưa có SĐT để chặn'; end if;
    -- như chan_sdt (072) nhưng người xoá thẻ không cần là quản trị HST; số đã chặn thì giữ ghi chú cũ
    insert into public.sdt_chan (he_sinh_thai_id, so9, sdt, ghi_chu, tao_boi)
    values (b.he_sinh_thai_id, public.sdt9(v_sdt), v_sdt, left('Xoá thẻ #' || b.so || ': ' || v_ly, 300), public.toi())
    on conflict (he_sinh_thai_id, so9) do nothing;
    v_chan := true;
  end if;
  perform set_config('app.ly_do', left('Xoá thẻ: ' || v_ly, 500), true);
  update public.ban_ghi set da_xoa_luc = now(), da_xoa_boi = public.toi(), ly_do_xoa = left(v_ly, 500), cap_nhat_luc = now() where id = p_the;
  -- tin sau của khách không đổ vào thẻ đã xoá (SĐT không bị chặn thì tạo lead mới như QLCV1)
  update public.kh_hoi_thoai set ban_ghi_id = null where ban_ghi_id = p_the;
  return jsonb_build_object('chan_sdt', v_chan);
end $$;
revoke execute on function public.xoa_the(uuid, text, boolean) from public, anon;
grant execute on function public.xoa_the(uuid, text, boolean) to authenticated;


insert into public.schema_migrations (ten) values ('607_chan_xoa_the_sx_con_chi_phi');

commit;
