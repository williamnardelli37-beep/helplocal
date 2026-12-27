'use strict';
// Dados no Firestore. Na primeira consulta, carrega os dados de demonstração.
const seed = require('./seed.json');

const number = (id) => Number(id.replace(/\D/g, '')) + (id.startsWith('f') ? 100 : 0);

function firestoreStore(db) {
  const stations = db.collection('fuelStations');
  let seeded;

  async function seedOnce() {
    if (!(await stations.limit(1).get()).empty) return;
    const batch = db.batch();
    for (const s of seed.fuelStations) {
      const prices = {};
      for (const [slug, price] of Object.entries(s.fuelPrices || {})) {
        prices[slug] = { cents: Math.round(price * 100), source: 'demo', updatedAt: null };
      }
      batch.set(stations.doc(String(number(s.id))), {
        id: number(s.id), name: s.name, tradeName: s.tradeName || null,
        address: s.address || null, phone: s.phone || null, rating: s.rating ?? null,
        lat: s.location.lat, lng: s.location.lng, prices,
      });
    }
    await batch.commit();
  }

  return {
    fuelTypes: async () => seed.fuelTypes.map((f, i) => ({ id: i + 1, slug: f.id, name: f.name })),

    async stations() {
      seeded ||= seedOnce().catch((error) => { seeded = undefined; throw error; });
      await seeded;
      return (await stations.get()).docs.map((d) => d.data());
    },

    async setPrice(id, slug, cents) {
      await this.stations();
      const doc = stations.doc(String(id));
      if (!(await doc.get()).exists) return false;
      await doc.set(
        { prices: { [slug]: { cents, source: 'manual', updatedAt: new Date().toISOString() } } },
        { merge: true },
      );
      return true;
    },

    async countAi(uid) {
      const day = new Date().toISOString().slice(0, 10);
      const doc = db.doc(`users/${uid}/data/ai`);
      return db.runTransaction(async (tx) => {
        const data = (await tx.get(doc)).data();
        const count = data?.day === day ? data.count + 1 : 1;
        tx.set(doc, { day, count });
        return count;
      });
    },
  };
}

module.exports = { firestoreStore };
