import { getSupabaseClient } from '../services/supabase.js';

/**
 * Mengambil state sesi percakapan bot dari tabel `bot_sessions`.
 * Mengembalikan `null` jika belum ada flow aktif.
 */
export async function getBotSession(chatId) {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase
    .from('bot_sessions')
    .select('state')
    .eq('chat_id', chatId)
    .maybeSingle();

  if (error) throw error;
  const state = data?.state;
  if (!state || !state.flow) return null;
  return state;
}

/**
 * Menyimpan state sesi percakapan bot `{ flow, step, data }` ke `bot_sessions`.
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

/**
 * Menghapus sesi percakapan bot untuk `chatId`.
 */
export async function clearBotSession(chatId) {
  const supabase = getSupabaseClient();
  const { error } = await supabase
    .from('bot_sessions')
    .delete()
    .eq('chat_id', chatId);

  if (error) throw error;
}
