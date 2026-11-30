import { getSupabaseClient } from '../../services/supabase.js';
import { sendMessage } from '../../services/telegram.js';
import {
  daysLeftWIB,
  deadlineLabelWIB,
  escapeHtml,
  formatTanggalWIB,
} from '../../utils/date.js';
import { validateDeadline, validateNonEmpty } from '../validators.js';

function validateTipe(text) {
  const lower = String(text ?? '').trim().toLowerCase();
  if (lower !== 'individu' && lower !== 'kelompok') {
    return { ok: false, error: 'Tipe harus "individu" atau "kelompok".' };
  }
  return { ok: true, value: lower };
}

function validateLink(text) {
  const trimmed = String(text ?? '').trim();
  if (!trimmed || trimmed === '-' || trimmed.toLowerCase() === 'skip') {
    return { ok: true, value: null };
  }
  try {
    const url = new URL(trimmed);
    if (url.protocol !== 'http:' && url.protocol !== 'https:') {
      return {
        ok: false,
        error:
          'Link harus diawali http:// atau https://, atau ketik "-" untuk melewati.',
      };
    }
    return { ok: true, value: trimmed };
  } catch {
    return {
      ok: false,
      error:
        'Format link tidak valid. Gunakan http:// atau https://, atau ketik "-".',
    };
  }
}

async function insertTugas(supabase, data) {
  const { data: created, error } = await supabase
    .from('tugas')
    .insert({
      judul: data.judul,
      matkul: data.matkul,
      tipe: data.tipe,
      link: data.link,
      deadline: data.deadline,
      selesai: false,
    })
    .select()
    .single();

  if (error) throw error;
  return created;
}

function formatCreatedTugasMessage(tugas) {
  return [
    '✅ <b>Tugas berhasil ditambahkan</b>',
    `Judul: ${escapeHtml(tugas.judul)}`,
    `Matkul: ${escapeHtml(tugas.matkul)}`,
    `Tipe: ${escapeHtml(tugas.tipe)}`,
    ...(tugas.link ? [`Link: ${escapeHtml(tugas.link)}`] : []),
    `Deadline: ${formatTanggalWIB(tugas.deadline)} WIB`,
  ].join('\n');
}

export function createTugasHandlers(deps = {}) {
  const getDb = deps.getSupabaseClient ?? getSupabaseClient;
  const reply = deps.sendMessage ?? sendMessage;

  const tugasBaruFlow = {
    name: 'tugas_baru',
    steps: [
      {
        key: 'judul',
        prompt: 'Masukkan <b>judul tugas</b>:',
        validate: (t) => validateNonEmpty(t, 'Judul tugas'),
      },
      {
        key: 'matkul',
        prompt: 'Masukkan <b>nama mata kuliah</b>:',
        validate: (t) => validateNonEmpty(t, 'Mata kuliah'),
      },
      {
        key: 'tipe',
        prompt: 'Masukkan <b>tipe tugas</b> (<code>individu</code> atau <code>kelompok</code>):',
        validate: validateTipe,
      },
      {
        key: 'link',
        prompt: 'Masukkan <b>link pengumpulan</b> (ketik <code>-</code> jika tidak ada):',
        validate: validateLink,
      },
      {
        key: 'deadline',
        prompt:
          'Masukkan <b>deadline</b> (contoh: <code>05/12/2026 14:00</code> atau <code>2026-12-05</code>):',
        validate: validateDeadline,
      },
    ],
    onComplete: async (chatId, data, flowDeps = {}) => {
      const send = flowDeps.sendMessage ?? reply;
      const created = await insertTugas(getDb(), data);
      await send(chatId, formatCreatedTugasMessage(created));
    },
  };

  async function handleTugasBaru(chatId, args, { startFlow }) {
    if (!args) {
      await startFlow(tugasBaruFlow);
      return;
    }

    const parts = args.split('|').map((p) => p.trim());
    if (parts.length !== 5) {
      await reply(
        chatId,
        [
          'Format shortcut tidak sesuai. Gunakan 5 bagian dipisah <code>|</code>:',
          '<code>/tugas_baru Judul | Matkul | individu | link atau - | 05/12/2026 14:00</code>',
        ].join('\n'),
      );
      return;
    }

    const validators = [
      validateNonEmpty(parts[0], 'Judul tugas'),
      validateNonEmpty(parts[1], 'Mata kuliah'),
      validateTipe(parts[2]),
      validateLink(parts[3]),
      validateDeadline(parts[4]),
    ];

    const firstError = validators.find((v) => !v.ok);
    if (firstError) {
      await reply(chatId, firstError.error);
      return;
    }

    const created = await insertTugas(getDb(), {
      judul: validators[0].value,
      matkul: validators[1].value,
      tipe: validators[2].value,
      link: validators[3].value,
      deadline: validators[4].value,
    });
    await reply(chatId, formatCreatedTugasMessage(created));
  }

  async function handleTugas(chatId) {
    const supabase = getDb();
    const { data: list, error } = await supabase
      .from('tugas')
      .select('*')
      .eq('selesai', false)
      .order('deadline', { ascending: true });

    if (error) throw error;

    if (!list || list.length === 0) {
      await reply(chatId, 'Tidak ada tugas aktif saat ini.');
      return;
    }

    for (const item of list) {
      const sisa = daysLeftWIB(item.deadline);
      const lines = [
        `<b>${escapeHtml(item.judul)}</b>`,
        `Matkul: ${escapeHtml(item.matkul)}`,
        `Tipe: ${escapeHtml(item.tipe)}`,
        `Deadline: ${formatTanggalWIB(item.deadline)} WIB (${deadlineLabelWIB(sisa)})`,
        ...(item.link ? [`Link: ${escapeHtml(item.link)}`] : []),
      ];

      await reply(chatId, lines.join('\n'), {
        reply_markup: {
          inline_keyboard: [
            [
              {
                text: '✅ Selesai',
                callback_data: `tugas_selesai:${item.id}`,
              },
            ],
          ],
        },
      });
    }
  }

  async function handleTugasCallback(chatId, data) {
    const [, id] = data.split(':');
    if (!id) return;

    const supabase = getDb();
    const { data: updated, error } = await supabase
      .from('tugas')
      .update({ selesai: true })
      .eq('id', id)
      .select()
      .single();

    if (error) throw error;

    await reply(
      chatId,
      `✅ Tugas <b>${escapeHtml(updated.judul)}</b> ditandai selesai.`,
    );
  }

  return {
    tugasBaruFlow,
    handleTugasBaru,
    handleTugas,
    handleTugasCallback,
  };
}
