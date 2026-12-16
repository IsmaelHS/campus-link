const { initializeApp, cert } = require("firebase-admin/app");
const { getDatabase } = require("firebase-admin/database");
const { getMessaging } = require("firebase-admin/messaging");

const KEY =
  process.env.SERVICE_ACCOUNT ||
  `${process.env.HOME}/keys/campuslink-service-account.json`;
const DB_URL =
  process.env.DB_URL ||
  "https://campuslink-ec0ad-default-rtdb.europe-west1.firebasedatabase.app";

initializeApp({ credential: cert(require(KEY)), databaseURL: DB_URL });
const db = getDatabase();
const fcm = getMessaging();

const startedAt = Date.now();
const seen = new Set();
const watched = new Set();

async function recipients(classe, senderId) {
  const [roles, tokens] = await Promise.all([
    db.ref("roles").get(),
    db.ref("fcmTokens").get(),
  ]);
  const t = tokens.val() || {};
  console.log("  jetons enregistrés :", Object.keys(t));
  console.log("  rôles :", JSON.stringify(roles.val()));
  const out = [];
  roles.forEach((c) => {
    const v = c.val();
    const concerned = v.role === "teacher" || v.classe === classe;
    if (c.key !== senderId && concerned && typeof t[c.key] === "string") {
      out.push({ uid: c.key, token: t[c.key] });
    }
  });
  return out;
}

async function notify(group, msg) {
  const targets = await recipients(group.classe, msg.senderId);
  console.log(`  destinataires trouvés : ${targets.length}`);
  if (targets.length === 0) return;

  const body =
    msg.image && !msg.text ? "📷 Image" : String(msg.text).slice(0, 120);
  const messages = targets.map((x) => ({
    token: x.token,
    notification: {
      title: `${msg.senderName} · ${group.matiere} (${group.classe})`,
      body,
    },
    data: { groupId: group.id },
    android: { priority: "high" },
  }));

  const res = await fcm.sendEach(messages);
  res.responses.forEach((r, i) => {
    if (!r.success) {
      const code = r.error && r.error.code;
      console.log(`  échec ${targets[i].uid}: ${code}`);
      // jeton périmé : on le supprime
      if (code === "messaging/registration-token-not-registered") {
        db.ref(`fcmTokens/${targets[i].uid}`).remove();
      }
    }
  });
  console.log(
    `[${group.matiere}] ${msg.senderName} -> ${res.successCount}/${targets.length} notification(s)`,
  );
}

function watchGroup(id, data) {
  if (watched.has(id)) return;
  watched.add(id);
  console.log(`Groupe surveillé : ${data.matiere} (${data.classe}) [${id}]`);
  const group = { id, classe: data.classe, matiere: data.matiere };
  db.ref(`messages/${id}`)
    .orderByChild("ts")
    .startAt(startedAt)
    .on("child_added", (snap) => {
      console.log(
        `Nouveau message dans ${group.matiere} de ${snap.val().senderName}`,
      );
      if (seen.has(snap.key)) return;
      seen.add(snap.key);
      notify(group, snap.val()).catch((e) =>
        console.error("Erreur:", e.message),
      );
    });
}

db.ref("groups").on("child_added", (snap) => watchGroup(snap.key, snap.val()));
console.log("Serveur de notifications démarré. Ctrl+C pour arrêter.");
