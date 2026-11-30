import { sendMessage } from '../services/telegram.js';
import { clearBotSession, setBotSession } from './session.js';

/**
 * Memulai flow tanya-jawab bertahap dan mengirim pertanyaan langkah pertama.
 */
export async function startFlow(chatId, flowDef, initialData = {}, deps = {}) {
  const saveSession = deps.setBotSession ?? setBotSession;
  const reply = deps.sendMessage ?? sendMessage;

  if (!flowDef?.steps?.length) {
    throw new Error(`Flow "${flowDef?.name}" tidak memiliki langkah.`);
  }

  await saveSession(chatId, {
    flow: flowDef.name,
    step: 0,
    data: initialData,
  });

  await reply(
    chatId,
    `${flowDef.steps[0].prompt}\n\n<i>Ketik /batal untuk membatalkan.</i>`,
  );
}

/**
 * Memproses jawaban teks pada langkah flow yang sedang aktif.
 */
export async function handleFlowAnswer(
  chatId,
  text,
  session,
  flows,
  deps = {},
) {
  const saveSession = deps.setBotSession ?? setBotSession;
  const removeSession = deps.clearBotSession ?? clearBotSession;
  const reply = deps.sendMessage ?? sendMessage;

  const flowDef = flows[session.flow];
  if (!flowDef) {
    await removeSession(chatId);
    await reply(chatId, 'Sesi tidak dikenali dan telah direset.');
    return;
  }

  const currentStep = flowDef.steps[session.step];
  if (!currentStep) {
    await removeSession(chatId);
    await reply(chatId, 'Sesi tidak valid dan telah direset.');
    return;
  }

  const validation = currentStep.validate(text);
  if (!validation.ok) {
    await reply(
      chatId,
      `${validation.error}\n\n${currentStep.prompt}\n<i>Ketik /batal untuk membatalkan.</i>`,
    );
    return;
  }

  const nextData = {
    ...(session.data ?? {}),
    [currentStep.key]: validation.value,
  };
  const nextStepIndex = session.step + 1;

  if (nextStepIndex < flowDef.steps.length) {
    await saveSession(chatId, {
      flow: flowDef.name,
      step: nextStepIndex,
      data: nextData,
    });
    await reply(
      chatId,
      `${flowDef.steps[nextStepIndex].prompt}\n\n<i>Ketik /batal untuk membatalkan.</i>`,
    );
    return;
  }

  await removeSession(chatId);
  await flowDef.onComplete(chatId, nextData, deps);
}
