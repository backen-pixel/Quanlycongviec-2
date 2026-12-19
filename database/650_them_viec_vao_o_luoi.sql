-- 650: THÊM VIỆC VÀO MỘT Ô CỦA LƯỚI TRỤC CHÍNH, CẢ Ở CHẶNG CHƯA TỚI (docs/modules/bo-mau-luoi-truc.md BM10)
--   [pkmax-bit 19/12 "làm theo đề xuất, cho thêm việc ở chặng chưa tới"]. Trước: lưới chỉ đánh dấu xong / mở lại; việc thêm tay ở thẻ không
--   có ô (luồng + chặng) nên rơi vào chặng đang làm.
--   · them_viec_o(thẻ, chặng, luồng, dữ liệu việc): gọi đúng luu_viec_ban_ghi (253) — cùng quyền "sửa thẻ", cùng kiểm dữ liệu — rồi ghi ô.
--     Luồng theo loại thẻ: thẻ CRM (deal) → Hứa hoặc Công nợ; thẻ Sản xuất / Lắp đặt → Thực hiện hứa. Người làm bỏ trống = phụ trách thẻ.
--     Chặng của ô sau chặng hiện tại của dự án (chang_du_an 649) → việc "chờ chặng" (cho_giai_doan: không vào Việc của tôi, không nhắc hạn).
--   · kich_hoat_viec_o(deal): dự án tới chặng nào thì việc thêm tay đang chờ của deal và các thẻ trong chuỗi tới chặng đó được mở (giữ hạn,
--     người làm đã ghi; người làm được báo qua bao_giao_viec 235). Gọi từ trigger 649 (viec_mau_du_an_theo_the, thân 649 + một dòng).
--   · ban_ghi_viec.luong nhận thêm 'lam'.
--   Không viết lại luu_viec_ban_ghi, không đổi quyền: công ty khác không thêm được việc vào thẻ của họ vì không có quyền sửa thẻ đó.
--   Sửa / xoá việc trên lưới dùng route sẵn có (luu_viec_ban_ghi, xoa_viec_ban_ghi). Hoàn tác: 650_them_viec_vao_o_luoi_rollback.sql.
begin;

alter table public.ban_ghi_viec drop constraint ban_ghi_viec_luong_check;
alter table public.ban_ghi_viec add constraint ban_ghi_viec_luong_check check (luong in ('hua', 'tien', 'lam'));

create function public.them_viec_o(p_the uuid, p_chang text, p_luong text, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_id uuid; v_cho boolean;
begin
  select bg.* into b from public.ban_ghi bg where bg.id = p_the and bg.da_xoa_luc is null;
  if b.id is null then raise exception 'Không có thẻ này'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  if public.so_chang_truc(p_chang) is null then raise exception 'Chặng không hợp lệ'; end if;
  if not (v_ma = 'crm' and p_luong in ('hua', 'tien') or v_ma in ('san_xuat', 'ldvc') and p_luong = 'lam') then
    raise exception 'Luồng không hợp với thẻ: deal nhận Hứa / Công nợ, thẻ Sản xuất / Lắp đặt nhận Thực hiện hứa';
  end if;
  v_id := public.luu_viec_ban_ghi(p_the, null, coalesce(p_du_lieu, '{}') - 'chang_truc' - 'luong'
            || case when coalesce(p_du_lieu ->> 'nguoi_lam_id', '') = '' and b.phu_trach_id is not null
                    then jsonb_build_object('nguoi_lam_id', b.phu_trach_id) else '{}'::jsonb end);   -- kiểm quyền sửa thẻ ở đây
  v_deal := public.the_deal_goc(p_the);
  v_cho := public.so_chang_truc(p_chang) > coalesce(public.so_chang_truc(public.chang_du_an(v_deal)), 1);
  update public.ban_ghi_viec set chang_truc = p_chang, luong = p_luong, cho_giai_doan = v_cho where id = v_id;
  return v_id;
end $$;
revoke execute on function public.them_viec_o(uuid, text, text, jsonb) from public, anon;
grant execute on function public.them_viec_o(uuid, text, text, jsonb) to authenticated;

-- Mở việc thêm tay đang chờ chặng của deal và các thẻ trong chuỗi. Hàm nội bộ.
create function public.kich_hoat_viec_o(p_deal uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare v_so int; v_n int;
begin
  if p_deal is null then return 0; end if;
  v_so := public.so_chang_truc(public.chang_du_an(p_deal));
  if v_so is null then return 0; end if;
  with recursive c(id, sau) as (select p_deal, 0 union all
    select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  update public.ban_ghi_viec v set cho_giai_doan = false
  where v.ban_ghi_id in (select id from c) and v.cho_giai_doan and v.du_an_mau_id is null and v.chang_truc is not null
    and public.so_chang_truc(v.chang_truc) <= v_so;
  get diagnostics v_n = row_count;
  return v_n;
end $$;
revoke execute on function public.kich_hoat_viec_o(uuid) from public, anon, authenticated;

-- thân 649 + 650 (mở việc thêm tay)
create or replace function public.viec_mau_du_an_theo_the() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_deal uuid;
begin
  if tg_table_name = 'ban_ghi_lien_ket' then v_deal := public.the_deal_goc(new.nguon_id); else v_deal := public.the_deal_goc(new.id); end if;
  perform public.chay_viec_mau_du_an(v_deal);
  perform public.kich_hoat_viec_o(v_deal);   -- 650
  return null;
end $$;

insert into public.schema_migrations (ten) values ('650_them_viec_vao_o_luoi');
commit;
