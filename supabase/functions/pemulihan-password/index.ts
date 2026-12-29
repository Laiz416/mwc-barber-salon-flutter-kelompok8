import { createClient } from "npm:@supabase/supabase-js@2.49.4";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Cache-Control": "no-store",
};
function response(status: number, data: Record<string, unknown>) {
  return new Response(JSON.stringify(data), { status, headers: cors });
}
const fail = () => response(400, { message: "Username, nomor HP, atau kode pemulihan tidak sesuai. Kode hanya dapat dipakai sekali." });
const serverError = () => response(503, { message: "Pemulihan belum dapat diproses. Coba lagi nanti." });
const hex = (bytes: Uint8Array) => Array.from(bytes, b => b.toString(16).padStart(2, "0")).join("");
const hash = async (code: string) => hex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(code))));
Deno.serve(async req => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (req.method !== "POST") return response(405, { message: "Metode tidak didukung." });
  try {
    // Batas input dan respons generik; tidak mencatat kode, password, atau token.
    const raw = await req.text();
    if (raw.length > 4096) return response(400, {message:"Masukan tidak valid."});
    let body;
    try { body = JSON.parse(raw); } catch { return response(400,{message:"Masukan tidak valid."}); }
    if (!body || typeof body !== "object") return response(400,{message:"Masukan tidak valid."});
    const url = Deno.env.get("SUPABASE_URL");
    const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !key) return serverError();
    const admin = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
    if (body.action === "issue") {
      const token = req.headers.get("Authorization")?.match(/^Bearer (\S+)$/i)?.[1];
      if (!token) return response(401,{message:"Masuk ke akun terlebih dahulu."});
      const { data, error } = await admin.auth.getUser(token);
      if (error || !data.user) return response(401,{message:"Masuk ke akun terlebih dahulu."});
      const code = hex(crypto.getRandomValues(new Uint8Array(16))).toUpperCase();
      const { data: saved, error: saveError } = await admin.rpc("simpan_kode_pemulihan", {
        p_uid: data.user.id, p_hash: await hash(code),
      });
      if (saveError) return serverError();
      if (saved !== true) return response(403, {message:"Kode hanya tersedia bagi akun pelanggan aktif."});
      return response(200, { code: code.match(/.{1,4}/g)!.join("-") });
    }
    if (body.action !== "reset") return response(400, {message:"Tindakan tidak valid."});
    if (typeof body.username !== "string" || typeof body.phone !== "string" ||
        typeof body.code !== "string" || typeof body.password !== "string") return fail();
    const username = body.username.trim().toLowerCase();
    const phone = body.phone.trim();
    const code = body.code.replace(/[\s-]/g, "").toUpperCase();
    const password = body.password;
    if (!/^[a-z0-9_.-]{1,50}$/.test(username) || !/^[0-9]{1,20}$/.test(phone) || !/^[A-F0-9]{32}$/.test(code)) return fail();
    if (password.length < 6 || new TextEncoder().encode(password).length > 72)
      return response(400,{message:"Password minimal 6 karakter dan maksimal 72 byte."});
    const { data: uid, error: consumeError } = await admin.rpc("pakai_kode_pemulihan", {
      p_username: username, p_hp: phone, p_hash: await hash(code),
    });
    if (consumeError) return serverError();
    if (typeof uid !== "string") return fail();
    // Kode sudah dikonsumsi. Auth Admin API (bukan manipulasi auth.users).
    const { error: updateError } = await admin.auth.admin.updateUserById(uid,{password});
    if (updateError) return response(409,{message:"Password belum diperbarui. Kode telah dinonaktifkan; buat kode baru dari akun jika masih dapat masuk, atau hubungi pengelola."});
    return response(200,{message:"Password berhasil diperbarui. Silakan masuk dengan password baru."});
  } catch {
    return serverError();
  }
});
