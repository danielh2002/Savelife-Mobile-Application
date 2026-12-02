import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: schedule_service.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class ScheduleService {
  static Future<void> updateExpiredSchedules() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final now = DateTime.now();

      // Fetch all hospitals
      final hospitalsSnap = await firestore.collection('hospitals').get();

      WriteBatch batch = firestore.batch();
      int updateCount = 0;

      for (var hospDoc in hospitalsSnap.docs) {
        // Find Active schedules
        final schedulesSnap = await hospDoc.reference
            .collection('schedules')
            .where('status', isEqualTo: 'Active')
            .get();

        for (var schedDoc in schedulesSnap.docs) {
          final data = schedDoc.data();
          Timestamp? dateTs = data['date'] as Timestamp?;

          if (dateTs != null) {
            DateTime schedDate = dateTs.toDate();

            DateTime endOfScheduledDay = DateTime(
              schedDate.year,
              schedDate.month,
              schedDate.day,
              23,
              59,
              59,
            );

            // If right now is AFTER the end of the scheduled day...
            if (now.isAfter(endOfScheduledDay)) {
              // 1. Expire the schedule itself
              batch.update(schedDoc.reference, {'status': 'Expired'});
              updateCount++;

              String prettyDate = DateFormat('MMMM d, yyyy').format(schedDate);

              // 2. Find all donors who booked but didn't show up on the Hospital's roster
              final pendingBookingsSnap = await schedDoc.reference
                  .collection('donor_bookings')
                  .where('status', isEqualTo: 'Upcoming')
                  .get();

              for (var bookingDoc in pendingBookingsSnap.docs) {
                // The document ID in donor_bookings is the user's UID
                String donorId = bookingDoc.id;
                String timeSlot = bookingDoc['timeSlot'] ?? 'your slot';

                // A. Cancel the booking on the Hospital's roster
                batch.update(bookingDoc.reference, {'status': 'Cancelled'});
                updateCount++;

                // B. Cancel the booking on the User's personal history
                final userBookingsSnap = await firestore
                    .collection('users')
                    .doc(donorId)
                    .collection('bookings')
                    .where('scheduleId', isEqualTo: schedDoc.id)
                    .where('status', isEqualTo: 'Upcoming')
                    .get();

                // Loop through and cancel them AND send the notification with the correct ID
                for (var uBooking in userBookingsSnap.docs) {
                  // Cancel the personal booking
                  batch.update(uBooking.reference, {'status': 'Cancelled'});
                  updateCount++;

                  // C. Send a friendly notification using the EXACT booking ID (uBooking.id)
                  DocumentReference notifRef = firestore
                      .collection('users')
                      .doc(donorId)
                      .collection('notifications')
                      .doc();

                  batch.set(notifRef, {
                    'bookingId': uBooking
                        .id, // <-- THE FIX: Now using the correct User Booking ID!
                    'isRead': false,
                    'title': "Donation Appointment Expired",
                    'message':
                        "We missed you! Your appointment on $prettyDate at $timeSlot has expired and was automatically cancelled. Please don't worry—we hope you can reschedule and save lives whenever you are ready.",
                    'timestamp': FieldValue.serverTimestamp(),
                    'type': "System",
                  });
                  updateCount++;
                }

                // Safety Check: Firestore batch limit is 500 operations.
                if (updateCount >= 450) {
                  await batch.commit();
                  batch = firestore.batch();
                  updateCount = 0;
                }
              }
            }
          }
        }
      }

      // Commit any remaining updates in the final batch
      if (updateCount > 0) {
        await batch.commit();
        print(
          "System: Automatically expired past schedules and cleaned up abandoned user bookings.",
        );
      }
    } catch (e) {
      print("System Error updating expired schedules: $e");
    }
  }
}
