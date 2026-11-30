import { getSupabaseClient } from '../../services/supabase.js';
import { sendMessage } from '../../services/telegram.js';
import { escapeHtml, formatTanggalWIB } from '../../utils/date.js';
import { validateNonEmpty } from '../validators.js';

async function insertNote(supabase, isi) {
  const { data: created, error } = await supabase
    .from('notes')
    .insert({ isi })
    .select()
    .single();

  if (error) throw error;
  return created;
}

async function insertTodo(supabase, isi) {
  const { data: created, error } = await supabase
    .from('todos')
    .insert({ isi, selesai: false })
    .select()
    .single();

  if (error) throw error;
  return created;
}

export function createCatatanHandlers(deps = {}) {
  const getDb = deps.getSupabaseClient ?? getSupabaseClient;
  const reply = deps.sendMessage ?? sendMessage;

  const noteFlow = {
    name: 'note',
    steps: [
      {
        key: 'isi',
        prompt: 'Tulis <b>isi catatan</b>:',
        validate: (t) => validateNonEmpty(t, 'Isi catatan'),
      },
    ],
    onComplete: async (chatId, data, flowDeps = {}) => {
      const send = flowDeps.sendMessage ?? reply;
      const created = await insertNote(getDb(), data.isi);
      await send(
        chatId,
        `📝 <b>Catatan disimpan</b>\n${escapeHtml(created.isi)}`,
      );
    },
  };

  const todoFlow = {
    name: 'todo',
    steps: [
      {
        key: 'isi',
        prompt: 'Tulis <b>isi to-do</b>:',
        validate: (t) => validateNonEmpty(t, 'Isi to-do'),
      },
    ],
    onComplete: async (chatId, data, flowDeps = {}) => {
      const send = flowDeps.sendMessage ?? reply;
      const created = await insertTodo(getDb(), data.isi);
      await send(
        chatId,
        `☑️ <b>To-do ditambahkan</b>\n${escapeHtml(created.isi)}`,
      );
    },
  };

  async function handleNote(chatId, args, { startFlow }) {
    if (!args) {
      await startFlow(noteFlow);
      return;
    }
    const validation = validateNonEmpty(args, 'Isi catatan');
    if (!validation.ok) {
      await reply(chatId, validation.error);
      return;
    }
    const created = await insertNote(getDb(), validation.value);
    await reply(
      chatId,
      `📝 <b>Catatan disimpan</b>\n${escapeHtml(created.isi)}`,
    );
  }

  async function handleNotes(chatId) {
    const supabase = getDb();
    const { data: list, error } = await supabase
      .from('notes')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(10);

    if (error) throw error;

    if (!list || list.length === 0) {
      await reply(chatId, 'Belum ada catatan.');
      return;
    }

    const formatted = list
      .map(
        (item, index) =>
          `${index + 1}. ${escapeHtml(item.isi)}\n   <i>${formatTanggalWIB(item.created_at)} WIB</i>`,
      )
      .join('\n\n');

    await reply(chatId, `<b>10 Catatan Terbaru</b>\n\n${formatted}`);
  }

  async function handleTodo(chatId, args, { startFlow }) {
    if (!args) {
      await startFlow(todoFlow);
      return;
    }
    const validation = validateNonEmpty(args, 'Isi to-do');
    if (!validation.ok) {
      await reply(chatId, validation.error);
      return;
    }
    const created = await insertTodo(getDb(), validation.value);
    await reply(
      chatId,
      `☑️ <b>To-do ditambahkan</b>\n${escapeHtml(created.isi)}`,
    );
  }

  async function handleTodos(chatId) {
    const supabase = getDb();
    const { data: list, error } = await supabase
      .from('todos')
      .select('*')
      .eq('selesai', false)
      .order('created_at', { ascending: false });

    if (error) throw error;

    if (!list || list.length === 0) {
      await reply(chatId, 'Tidak ada to-do aktif saat ini.');
      return;
    }

    for (const item of list) {
      await reply(chatId, `• ${escapeHtml(item.isi)}`, {
        reply_markup: {
          inline_keyboard: [
            [
              {
                text: '✅ Selesai',
                callback_data: `todo_selesai:${item.id}`,
              },
            ],
          ],
        },
      });
    }
  }

  async function handleTodoCallback(chatId, data) {
    const [, id] = data.split(':');
    if (!id) return;

    const supabase = getDb();
    const { data: updated, error } = await supabase
      .from('todos')
      .update({ selesai: true })
      .eq('id', id)
      .select()
      .single();

    if (error) throw error;

    await reply(
      chatId,
      `✅ To-do <b>${escapeHtml(updated.isi)}</b> ditandai selesai.`,
    );
  }

  return {
    noteFlow,
    todoFlow,
    handleNote,
    handleNotes,
    handleTodo,
    handleTodos,
    handleTodoCallback,
  };
}
