'use strict';
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret, defineString } = require('firebase-functions/params');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { createApp, gemini, pcModel, preferPc } = require('./app');
const { firestoreStore } = require('./store');

const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
const ADMIN_TOKEN = defineSecret('ADMIN_TOKEN');
const GEMINI_MODEL = defineString('GEMINI_MODEL', { default: 'gemini-3.5-flash-lite' });
const AI_PC_TOKEN = defineSecret('AI_PC_TOKEN');
const AI_PC_URL = defineString('AI_PC_URL', { default: '' });
const AI_PC_ADVICE = defineString('AI_PC_ADVICE', { default: 'nao' });

initializeApp();

const app = createApp({
  store: firestoreStore(getFirestore()),
  verifyToken: (token) => getAuth().verifyIdToken(token),
  ai: preferPc({
    url: () => AI_PC_URL.value(),
    pc: pcModel(() => AI_PC_URL.value(), () => AI_PC_TOKEN.value()),
    fallback: gemini(() => GEMINI_API_KEY.value(), () => GEMINI_MODEL.value()),
    pcAdvice: () => AI_PC_ADVICE.value() === 'sim',
  }),
  adminToken: () => ADMIN_TOKEN.value(),
});

exports.api = onRequest(
  {
    region: 'southamerica-east1',
    secrets: [GEMINI_API_KEY, ADMIN_TOKEN, AI_PC_TOKEN],
    maxInstances: 3,
    memory: '256MiB',
    timeoutSeconds: 60,
    invoker: 'public',
  },
  app,
);
