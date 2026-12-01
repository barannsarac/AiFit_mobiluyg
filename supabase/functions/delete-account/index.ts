// AIfit — Hesabı kalıcı olarak siler.
//
// İstek:  POST (gövde gerekmez)
//         Authorization: Bearer <kullanıcının oturum token'ı>
// Cevap:  200 { ok: true }  |  4xx/5xx { error: "Türkçe açıklama" }
//
// Akış: JWT ile kullanıcı doğrulanır → avatars/{user_id}/ dosyaları silinir →
// auth.admin.deleteUser. Kullanıcı tablolarındaki tüm veriler auth.users'a
// ON DELETE CASCADE ile bağlı olduğu için kendiliğinden silinir.
//
// SUPABASE_SERVICE_ROLE_KEY yalnızca burada, sunucuda kullanılır; istemciye
// hiçbir zaman gönderilmez.

import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json(405, { error: "Desteklenmeyen istek." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!serviceRoleKey) {
    console.error("[delete-account] SUPABASE_SERVICE_ROLE_KEY tanımlı değil.");
    return json(500, { error: "Hesap şu an silinemiyor. Lütfen daha sonra tekrar dene." });
  }

  // ---- Kimlik doğrulama (kullanıcının kendi token'ı) -----------------------
  const token = (req.headers.get("Authorization") ?? "")
    .replace(/^Bearer\s+/i, "")
    .trim();
  if (!token) {
    return json(401, { error: "Oturum bulunamadı. Lütfen giriş yap." });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData?.user) {
    return json(401, { error: "Oturumun sona ermiş. Lütfen tekrar giriş yap." });
  }
  const userId = userData.user.id;

  try {
    // ---- Profil fotoğrafı(ları) --------------------------------------------
    const { data: files, error: listError } = await admin.storage
      .from("avatars")
      .list(userId, { limit: 100 });
    if (listError) {
      console.error("[delete-account] avatar listelenemedi:", listError);
    } else if (files && files.length > 0) {
      const paths = files.map((f) => `${userId}/${f.name}`);
      const { error: removeError } = await admin.storage
        .from("avatars")
        .remove(paths);
      if (removeError) {
        console.error("[delete-account] avatar silinemedi:", removeError);
      }
    }

    // ---- Kullanıcı (verileri CASCADE ile silinir) ---------------------------
    const { error: deleteError } = await admin.auth.admin.deleteUser(userId);
    if (deleteError) throw deleteError;

    return json(200, { ok: true });
  } catch (err) {
    console.error("[delete-account] hata:", err);
    return json(500, {
      error: "Hesap silinemedi. Lütfen biraz sonra tekrar dene.",
    });
  }
});
