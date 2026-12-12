const fs = require('fs');
const path = require('path');
const cron = require('node-cron');
const firebaseAdmin = require('firebase-admin');
const db = require('../db');

let firebaseReady = false;

function initFirebaseAdminIfAvailable() {
  if (firebaseReady) return true;
  const keyPath = path.join(__dirname, '..', 'serviceAccountKey.json');
  if (!fs.existsSync(keyPath)) {
    return false;
  }
  try {
    if (firebaseAdmin.apps.length === 0) {
      const serviceAccount = require(keyPath);
      firebaseAdmin.initializeApp({
        credential: firebaseAdmin.credential.cert(serviceAccount),
      });
    }
    firebaseReady = true;
    console.log('[NotificationScheduler] Firebase Admin SDK aktif untuk pengiriman FCM otomatis.');
    return true;
  } catch (err) {
    console.warn('[NotificationScheduler] Firebase Admin belum tersedia:', err.message);
    return false;
  }
}

async function findDueNotifications(userId = null) {
  const params = [];
  let userFilter = '';
  if (userId) {
    params.push(userId);
    userFilter = 'AND u.id = $1';
  }

  const query = `
    SELECT
      r.id AS reminder_id,
      r.title,
      r.category,
      r.target_km,
      r.current_km,
      TO_CHAR(r.due_date, 'YYYY-MM-DD') AS due_date,
      v.id AS vehicle_id,
      v.name AS vehicle_name,
      v.plate,
      v.odometer,
      u.id AS user_id,
      u.name AS user_name,
      u.fcm_token,
      COALESCE(us.notif_service, TRUE) AS notif_service,
      COALESCE(us.notif_tax, TRUE) AS notif_tax,
      COALESCE(us.notif_h30, TRUE) AS notif_h30,
      COALESCE(us.notif_h7, TRUE) AS notif_h7,
      COALESCE(us.notif_h1, TRUE) AS notif_h1,
      (r.due_date - CURRENT_DATE) AS remaining_days
    FROM reminders r
    JOIN vehicles v ON r.vehicle_id = v.id
    JOIN users u ON v.user_id = u.id
    LEFT JOIN user_settings us ON us.user_id = u.id
    WHERE r.is_enabled = TRUE
      ${userFilter};
  `;

  const res = await db.query(query, params);
  const dueList = [];

  for (const row of res.rows) {
    if (row.category === 'tax' && row.notif_tax && row.due_date) {
      const days = parseInt(row.remaining_days, 10);
      let tier = null;
      if (days <= 1 && row.notif_h1) tier = days < 0 ? 'OVERDUE' : 'H-1';
      else if (days <= 7 && row.notif_h7) tier = `H-${days}`;
      else if (days <= 30 && row.notif_h30) tier = `H-${days}`;

      if (tier) {
        dueList.push({
          userId: row.user_id,
          fcmToken: row.fcm_token,
          title: `${row.title} (${tier})`,
          body:
            days < 0
              ? `Pajak ${row.vehicle_name} (${row.plate}) sudah lewat ${Math.abs(days)} hari!`
              : `Jatuh tempo pajak ${row.vehicle_name} (${row.plate}) dalam ${days} hari.`,
          data: { type: 'reminder', vehicleId: row.vehicle_id, reminderId: row.reminder_id },
        });
      }
    } else if (row.category === 'service' && row.notif_service && row.target_km !== null) {
      const diffKm = parseInt(row.target_km, 10) - parseInt(row.odometer, 10);
      if (diffKm <= 500) {
        dueList.push({
          userId: row.user_id,
          fcmToken: row.fcm_token,
          title: diffKm <= 0 ? 'Waktunya Servis Motor!' : 'Servis Motor Mendekati!',
          body: `${row.title} untuk ${row.vehicle_name} (${row.plate}) tersisa ${Math.max(diffKm, 0)} km.`,
          data: { type: 'service_reminder', vehicleId: row.vehicle_id, reminderId: row.reminder_id },
        });
      }
    }
  }

  // Cek juga estimasi servis berkala berdasarkan last_service_date + 90 hari
  const vehicleQuery = `
    SELECT
      v.id AS vehicle_id,
      v.name AS vehicle_name,
      v.plate,
      u.id AS user_id,
      u.fcm_token,
      COALESCE(us.notif_service, TRUE) AS notif_service,
      COALESCE(us.notif_h30, TRUE) AS notif_h30,
      COALESCE(us.notif_h7, TRUE) AS notif_h7,
      COALESCE(us.notif_h1, TRUE) AS notif_h1,
      ((v.last_service_date + INTERVAL '90 days')::date - CURRENT_DATE) AS remaining_days
    FROM vehicles v
    JOIN users u ON v.user_id = u.id
    LEFT JOIN user_settings us ON us.user_id = u.id
    WHERE v.is_active = TRUE
      AND v.last_service_date IS NOT NULL
      ${userFilter};
  `;
  const vRes = await db.query(vehicleQuery, params);
  for (const vRow of vRes.rows) {
    if (!vRow.notif_service) continue;
    const days = parseInt(vRow.remaining_days, 10);
    let tier = null;
    if (days <= 1 && vRow.notif_h1) tier = days < 0 ? 'OVERDUE' : 'H-1';
    else if (days <= 7 && vRow.notif_h7) tier = `H-${days}`;
    else if (days <= 30 && vRow.notif_h30) tier = `H-${days}`;
    if (tier) {
      dueList.push({
        userId: vRow.user_id,
        fcmToken: vRow.fcm_token,
        title: `Estimasi Servis Berkala (${tier})`,
        body:
          days < 0
            ? `Servis motor ${vRow.vehicle_name} (${vRow.plate}) sudah lewat ${Math.abs(days)} hari!`
            : `Servis berkala ${vRow.vehicle_name} (${vRow.plate}) disarankan dalam ${days} hari.`,
        data: { type: 'service_reminder', vehicleId: vRow.vehicle_id },
      });
    }
  }

  return dueList;
}

async function dispatchDueNotifications(userId = null) {
  const dueList = await findDueNotifications(userId);
  const hasAdmin = initFirebaseAdminIfAvailable();
  let sentCount = 0;

  for (const item of dueList) {
    if (hasAdmin && item.fcmToken) {
      try {
        await firebaseAdmin.messaging().send({
          token: item.fcmToken,
          notification: { title: item.title, body: item.body },
          data: item.data,
        });
        sentCount++;
      } catch (err) {
        console.warn(`[NotificationScheduler] Gagal kirim FCM ke ${item.userId}:`, err.message);
      }
    }
  }

  return {
    checkedCount: dueList.length,
    sentCount,
    firebaseAdminActive: hasAdmin,
    dueNotifications: dueList,
  };
}

let cronTask = null;
function start(cronExpression = '0 */6 * * *') {
  if (cronTask) return;
  initFirebaseAdminIfAvailable();
  cronTask = cron.schedule(cronExpression, async () => {
    try {
      const result = await dispatchDueNotifications();
      if (result.checkedCount > 0) {
        console.log(
          `[NotificationScheduler] Ditemukan ${result.checkedCount} pengingat jatuh tempo (terkirim FCM: ${result.sentCount}).`
        );
      }
    } catch (err) {
      console.warn('[NotificationScheduler] Error saat pengecekan berkala:', err.message);
    }
  });
}

module.exports = {
  findDueNotifications,
  dispatchDueNotifications,
  start,
};
