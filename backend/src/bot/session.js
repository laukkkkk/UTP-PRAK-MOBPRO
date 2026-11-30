import { getSupabaseClient } from '../services/supabase.js';

/**
 * Mengambil state sesi percakapan bot dari tabel `bot_sessions`.
 */
export async function getBotSession(chatId) {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase
    .from('bot_sessions')
    .select('state')
    .eq('chat_id', chatId)
    .maybeSingle();

  if (error) throw error;
  return data?.state ?? {};
}

/**
 * Menyimpan state sesi percakapan bot ke tabel `bot_sessions`.
 */
export async function setBotSession(chatId, state) {
  const supabase = getSupabaseClient();
  const { error } = await supabase.from('bot_sessions').upsert({
    chat_id: chatId,
    state,
    updated_at: new Date().toISOString(),
  });

  if (error) throw error;
}
