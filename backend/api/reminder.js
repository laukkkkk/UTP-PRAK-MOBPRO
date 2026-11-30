import { config } from '../src/config.js';
import { getSupabaseClient } from '../src/services/supabase.js';
import { sendMessage } from '../src/services/telegram.js';
import {
  daysLeftWIB,
  deadlineLabelWIB,
  escapeHtml,
  formatTanggalWIB,
} from '../src/utils/date.js';

function truncateText(text, maxLength = 100) {
  const clean = String(text ?? '').trim().replace(/\s+/g, ' ');
  if (clean.length <= maxLength) return clean;
  return `${clean.slice(0, maxLength - 3)}...`;
}

function buildTugasReminderMessage(list) {
  const header = `📚 <b>Reminder Tugas Aktif (${list.length})</b>`;
  const items = list.map((item, index) => {
    const sisa = daysLeftWIB(item.deadline);
    const lines = [
      `${index + 1}. <b>${escapeHtml(item.judul)}</b>`,
      `   Matkul: ${escapeHtml(item.matkul)} (${escapeHtml(item.tipe)})`,
      `   Deadline: ${formatTanggalWIB(item.deadline)} WIB (${deadlineLabelWIB(sisa)})`,
      ...(item.link ? [`   Link: ${escapeHtml(item.link)}`] : []),
    ];
    return lines.join('\n');
  });

  return `${header}\n\n${items.join('\n\n')}`;
}

function buildKerjaanReminderMessage(list) {
  const header = `💼 <b>Reminder Kerjaan Aktif (${list.length})</b>`;
  const items = list.map((item, index) => {
    const sisa = daysLeftWIB(item.deadline);
    const deskripsi = item.deskripsi ? truncateText(item.deskripsi) : '';
    const lines = [
      `${index + 1}. <b>${escapeHtml(item.judul)}</b>`,
      ...(deskripsi ? [`   ${escapeHtml(deskripsi)}`] : []),
      `   Deadline: ${formatTanggalWIB(item.deadline)} WIB (${deadlineLabelWIB(sisa)})`,
    ];
    return lines.join('\n');
  });

  return `${header}\n\n${items.join('\n\n')}`;
}

export function createReminderHandler(options = {}) {
  const cronSecret = options.cronSecret ?? config.cronSecret;
  const chatId = options.chatId ?? config.telegramChatId;
  const getDb = options.getSupabaseClient ?? getSupabaseClient;
  const send = options.sendMessage ?? sendMessage;

  return async function handler(req, res) {
    if (req.method !== 'GET' && req.method !== 'POST') {
      return res.status(405).json({ ok: false, error: 'Method not allowed' });
    }

    const authHeader =
      req.headers?.authorization ?? req.headers?.Authorization ?? '';
    const expected = `Bearer ${cronSecret}`;
    if (!cronSecret || authHeader !== expected) {
      return res.status(401).json({ ok: false, error: 'Unauthorized' });
    }

    try {
      const supabase = getDb();

      const [tugasResult, kerjaanResult] = await Promise.all([
        supabase
          .from('tugas')
          .select('*')
          .eq('selesai', false)
          .order('deadline', { ascending: true }),
        supabase
          .from('kerjaan')
          .select('*')
          .eq('selesai', false)
          .order('deadline', { ascending: true }),
      ]);

      if (tugasResult.error) throw tugasResult.error;
      if (kerjaanResult.error) throw kerjaanResult.error;

      const tugasList = tugasResult.data ?? [];
      const kerjaanList = kerjaanResult.data ?? [];

      if (tugasList.length > 0) {
        await send(chatId, buildTugasReminderMessage(tugasList));
      }

      if (kerjaanList.length > 0) {
        await send(chatId, buildKerjaanReminderMessage(kerjaanList));
      }

      return res.status(200).json({
        sent: {
          tugas: tugasList.length,
          kerjaan: kerjaanList.length,
        },
      });
    } catch (error) {
      console.error('Reminder error:', error);
      return res.status(500).json({ ok: false, error: 'Internal server error' });
    }
  };
}

export default createReminderHandler();
