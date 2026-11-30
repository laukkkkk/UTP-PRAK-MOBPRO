import { getSupabaseClient } from '../../services/supabase.js';
import { sendMessage } from '../../services/telegram.js';
import {
  daysLeftWIB,
  deadlineLabelWIB,
  escapeHtml,
  formatTanggalWIB,
} from '../../utils/date.js';
import {
  validateDeadline,
  validateNonEmpty,
  validateOptionalText,
} from '../validators.js';

async function insertKerjaan(supabase, data) {
  const { data: created, error } = await supabase
    .from('kerjaan')
    .insert({
      judul: data.judul,
      deskripsi: data.deskripsi,
      deadline: data.deadline,
      selesai: false,
    })
    .select()
    .single();

  if (error) throw error;
  return created;
}

function formatCreatedKerjaanMessage(kerjaan) {
  return [
    '✅ <b>Kerjaan berhasil ditambahkan</b>',
    `Judul: ${escapeHtml(kerjaan.judul)}`,
    ...(kerjaan.deskripsi
      ? [`Deskripsi: ${escapeHtml(kerjaan.deskripsi)}`]
      : []),
    `Deadline: ${formatTanggalWIB(kerjaan.deadline)} WIB`,
  ].join('\n');
}

export function createKerjaanHandlers(deps = {}) {
  const getDb = deps.getSupabaseClient ?? getSupabaseClient;
  const reply = deps.sendMessage ?? sendMessage;

  const kerjaanBaruFlow = {
    name: 'kerjaan_baru',
    steps: [
      {
        key: 'judul',
        prompt: 'Masukkan <b>judul kerjaan</b>:',
        validate: (t) => validateNonEmpty(t, 'Judul kerjaan'),
      },
      {
        key: 'deskripsi',
        prompt:
          'Masukkan <b>deskripsi kerjaan</b> (ketik <code>-</code> jika tidak ada):',
        validate: validateOptionalText,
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
      const created = await insertKerjaan(getDb(), data);
      await send(chatId, formatCreatedKerjaanMessage(created));
    },
  };

  async function handleKerjaanBaru(chatId, args, { startFlow }) {
    if (!args) {
      await startFlow(kerjaanBaruFlow);
      return;
    }

    const parts = args.split('|').map((p) => p.trim());
    if (parts.length !== 3) {
      await reply(
        chatId,
        [
          'Format shortcut tidak sesuai. Gunakan 3 bagian dipisah <code>|</code>:',
          '<code>/kerjaan_baru Judul | Deskripsi atau - | 05/12/2026 14:00</code>',
        ].join('\n'),
      );
      return;
    }

    const validators = [
      validateNonEmpty(parts[0], 'Judul kerjaan'),
      validateOptionalText(parts[1]),
      validateDeadline(parts[2]),
    ];

    const firstError = validators.find((v) => !v.ok);
    if (firstError) {
      await reply(chatId, firstError.error);
      return;
    }

    const created = await insertKerjaan(getDb(), {
      judul: validators[0].value,
      deskripsi: validators[1].value,
      deadline: validators[2].value,
    });
    await reply(chatId, formatCreatedKerjaanMessage(created));
  }

  async function handleKerjaan(chatId) {
    const supabase = getDb();
    const { data: list, error } = await supabase
      .from('kerjaan')
      .select('*')
      .eq('selesai', false)
      .order('deadline', { ascending: true });

    if (error) throw error;

    if (!list || list.length === 0) {
      await reply(chatId, 'Tidak ada kerjaan aktif saat ini.');
      return;
    }

    for (const item of list) {
      const sisa = daysLeftWIB(item.deadline);
      const lines = [
        `<b>${escapeHtml(item.judul)}</b>`,
        ...(item.deskripsi ? [`Deskripsi: ${escapeHtml(item.deskripsi)}`] : []),
        `Deadline: ${formatTanggalWIB(item.deadline)} WIB (${deadlineLabelWIB(sisa)})`,
      ];

      await reply(chatId, lines.join('\n'), {
        reply_markup: {
          inline_keyboard: [
            [
              {
                text: '✅ Selesai',
                callback_data: `kerjaan_selesai:${item.id}`,
              },
            ],
          ],
        },
      });
    }
  }

  async function handleKerjaanCallback(chatId, data) {
    const [, id] = data.split(':');
    if (!id) return;

    const supabase = getDb();
    const { data: updated, error } = await supabase
      .from('kerjaan')
      .update({ selesai: true })
      .eq('id', id)
      .select()
      .single();

    if (error) throw error;

    await reply(
      chatId,
      `✅ Kerjaan <b>${escapeHtml(updated.judul)}</b> ditandai selesai.`,
    );
  }

  return {
    kerjaanBaruFlow,
    handleKerjaanBaru,
    handleKerjaan,
    handleKerjaanCallback,
  };
}
