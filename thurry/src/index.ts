import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();

export const sendPushNotification = functions.firestore.onDocumentCreated(
  'notifications/{notificationId}',
  async (event) => {
    const notification = event.data?.data();

    const message = {
      token: notification?.token,
      notification: {
        title: notification?.title,
        body: notification?.body,
      },
      data: {
        type: notification?.type,
        reservationId: notification?.reservationId,
      },
    };

    try {
      await admin.messaging().send(message);
    } catch (error) {
      console.error('Error sending message:', error);
    }
  });