import { config } from '../config.js';
import { answerCallbackQuery, sendMessage } from '../services/telegram.js';
import { createCatatanHandlers } from './commands/catatan.js';
import { createKerjaanHandlers } from './commands/kerjaan.js';
import { createTugasHandlers } from './commands/tugas.js';
import { handleFlowAnswer, startFlow } from './flow_engine.js';
import { clearBotSession, getBotSession } from './session.js';

const HELP_MESSAGE = [
  '<b>Bot Ingatin</b>',
  'Pengelola tugas, kerjaan, catatan, dan to-do Anda.',
  '',
  '<b>Daftar Perintah:</b>',
  '/start - Mulai dan lihat panduan singkat',
  '/help - Lihat daftar perintah',
  '/tugas - Daftar tugas aktif',
  '/tugas_baru - Tambah tugas baru (tanya-jawab)',
  '/kerjaan - Daftar kerjaan aktif',
  '/kerjaan_baru - Tambah kerjaan baru (tanya-jawab)',
  '/note - Tambah catatan baru',
  '/notes - Lihat catatan terbaru',
  '/todo - Tambah to-do baru',
  '/todos - Daftar to-do aktif',
  '/batal - Batalkan input bertahap yang sedang berjalan',
  '',
  '<b>Contoh Shortcut Satu Baris:</b>',
  '<code>/note Rapat kelompok jam 19.00</code>',
  '<code>/todo Beli materai 10000</code>',
].join('\n');

function parseCommand(text) {
  const match = text.match(/^\/([a-zA-Z0-9_]+)(?:@[a-zA-Z0-9_]+)?(?:\s+([\s\S]*))?$/);
  if (!match) return null;
  return {
    name: match[1].toLowerCase(),
    args: (match[2] ?? '').trim(),
  };
}

/**
 * Membuat router Telegram dengan dukungan dependency injection untuk testing.
 */
export function createRouter(options = {}) {
  const ownerChatId = String(options.ownerChatId ?? config.telegramChatId);
  const reply = options.sendMessage ?? sendMessage;
  const answerCallback = options.answerCallbackQuery ?? answerCallbackQuery;
  const fetchSession = options.getBotSession ?? getBotSession;
  const resetSession = options.clearBotSession ?? clearBotSession;
  const saveSession = options.setBotSession;
  const defaultTugas = createTugasHandlers({
    sendMessage: reply,
    ...(options.getSupabaseClient
      ? { getSupabaseClient: options.getSupabaseClient }
      : {}),
  });
  const defaultKerjaan = createKerjaanHandlers({
    sendMessage: reply,
    ...(options.getSupabaseClient
      ? { getSupabaseClient: options.getSupabaseClient }
      : {}),
  });
  const defaultCatatan = createCatatanHandlers({
    sendMessage: reply,
    ...(options.getSupabaseClient
      ? { getSupabaseClient: options.getSupabaseClient }
      : {}),
  });

  const commands = {
    tugas: defaultTugas.handleTugas,
    tugas_baru: defaultTugas.handleTugasBaru,
    kerjaan: defaultKerjaan.handleKerjaan,
    kerjaan_baru: defaultKerjaan.handleKerjaanBaru,
    note: defaultCatatan.handleNote,
    notes: defaultCatatan.handleNotes,
    todo: defaultCatatan.handleTodo,
    todos: defaultCatatan.handleTodos,
    ...(options.commands ?? {}),
  };
  const callbacks = {
    tugas_selesai: defaultTugas.handleTugasCallback,
    kerjaan_selesai: defaultKerjaan.handleKerjaanCallback,
    todo_selesai: defaultCatatan.handleTodoCallback,
    ...(options.callbacks ?? {}),
  };
  const flows = {
    tugas_baru: defaultTugas.tugasBaruFlow,
    kerjaan_baru: defaultKerjaan.kerjaanBaruFlow,
    note: defaultCatatan.noteFlow,
    todo: defaultCatatan.todoFlow,
    ...(options.flows ?? {}),
  };

  const flowDeps = {
    sendMessage: reply,
    clearBotSession: resetSession,
    ...(saveSession ? { setBotSession: saveSession } : {}),
  };

  return async function handleTelegramUpdate(update) {
    if (!update || typeof update !== 'object') return;

    if (update.callback_query) {
      const cq = update.callback_query;
      const chatId = cq.message?.chat?.id ?? cq.from?.id;
      if (!chatId) return;

      if (!ownerChatId || String(chatId) !== ownerChatId) {
        await answerCallback(cq.id, { text: 'Bot ini bersifat pribadi.' });
        return;
      }

      await answerCallback(cq.id);
      const data = cq.data ?? '';
      const prefix = data.split(':')[0];
      const cbHandler = callbacks[prefix];
      if (cbHandler) {
        await cbHandler(chatId, data, cq);
      }
      return;
    }

    const message = update.message;
    if (!message || !message.chat) return;

    const chatId = message.chat.id;
    if (!ownerChatId || String(chatId) !== ownerChatId) {
      await reply(chatId, 'Bot ini bersifat pribadi.');
      return;
    }

    const text = (message.text ?? '').trim();
    if (!text) return;

    const parsed = parseCommand(text);
    if (parsed) {
      if (parsed.name === 'start' || parsed.name === 'help') {
        await reply(chatId, HELP_MESSAGE);
        return;
      }

      if (parsed.name === 'batal') {
        await resetSession(chatId);
        await reply(chatId, 'Proses dibatalkan.');
        return;
      }

      const cmdHandler = commands[parsed.name];
      if (cmdHandler) {
        await cmdHandler(chatId, parsed.args, {
          startFlow: (flowDef, initialData) =>
            startFlow(chatId, flowDef, initialData, flowDeps),
        });
        return;
      }

      await reply(
        chatId,
        'Perintah belum dikenali. Ketik /help untuk melihat daftar perintah.',
      );
      return;
    }

    const activeSession = await fetchSession(chatId);
    if (activeSession) {
      await handleFlowAnswer(chatId, text, activeSession, flows, flowDeps);
      return;
    }

    await reply(
      chatId,
      'Ketik /help untuk melihat daftar perintah yang tersedia.',
    );
  };
}

export const handleTelegramUpdate = createRouter();
