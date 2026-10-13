const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

/// 🔥 PROJECT STATUS CHANGE NOTIFICATION
exports.notifyOnProjectStatusChange = functions.firestore
  .document("projects/{projectId}")
  .onUpdate(async (change, context) => {

    const before = change.before.data();
    const after = change.after.data();

    if (before.status === after.status) return null;

    const clientId = after.clientId;

    const userDoc = await admin.firestore()
      .collection("users")
      .doc(clientId)
      .get();

    if (!userDoc.exists) return null;

    const token = userDoc.data().fcmToken;
    if (!token) return null;

    const payload = {
      notification: {
        title: "Project Status Updated",
        body: `New status: ${after.status}`,
      },
    };

    return admin.messaging().sendToDevice(token, payload);
  });


/// 🔥 UNIVERSAL NOTIFICATION TRIGGER (MOST IMPORTANT)
exports.sendNotificationOnCreate = functions.firestore
  .document('notifications/{id}')
  .onCreate(async (snap, context) => {

    const data = snap.data();

    const userId = data.userId;

    if (!userId) return null;

    const userDoc = await admin.firestore()
      .collection('users')
      .doc(userId)
      .get();

    if (!userDoc.exists) return null;

    const token = userDoc.data().fcmToken;

    if (!token) {
      console.log("❌ No FCM token");
      return null;
    }

    await admin.messaging().send({
      token: token,
      notification: {
        title: data.title,
        body: data.message,
      },
    });

    console.log("✅ Notification sent");

    return null;
  });


/// 🔥 DEADLINE REMINDER SYSTEM (AUTO DAILY)
exports.deadlineReminder = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async (context) => {

    const now = new Date();

    const projectsSnapshot = await admin.firestore()
      .collection("projects")
      .get();

    for (const projectDoc of projectsSnapshot.docs) {

      const projectId = projectDoc.id;

      const tasksSnapshot = await admin.firestore()
        .collection("projects")
        .doc(projectId)
        .collection("tasks")
        .get();

      for (const taskDoc of tasksSnapshot.docs) {

        const task = taskDoc.data();

        if (!task.deadline) continue;
        if (task.status === "Completed") continue;

        const deadline = task.deadline.toDate();

        const diffDays = Math.floor(
          (deadline - now) / (1000 * 60 * 60 * 24)
        );

        let title = "";
        let message = "";

        /// 🔥 TODAY
        if (diffDays === 0) {
          title = "⏰ Deadline Today";
          message = `Task "${task.title}" is due today`;
        }

        /// 🔥 OVERDUE
        else if (diffDays < 0) {
          title = "🚨 Task Overdue";
          message = `Task "${task.title}" is overdue`;
        }

        else {
          continue;
        }

        const userId = task.assignedTo;
        if (!userId) continue;

        /// 🔔 SAVE NOTIFICATION
        await admin.firestore().collection("notifications").add({
          userId,
          title,
          message,
          isRead: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        /// 🔥 SEND PUSH
        const userDoc = await admin.firestore()
          .collection("users")
          .doc(userId)
          .get();

        if (!userDoc.exists) continue;

        const token = userDoc.data().fcmToken;
        if (!token) continue;

        await admin.messaging().send({
          token: token,
          notification: {
            title,
            body: message,
          },
        });
      }
    }

    console.log("🔥 Deadline check completed");
  });