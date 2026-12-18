import 'package:zing/features/materials/data/material_file_store.dart';
import 'package:zing/features/materials/data/material_picker.dart';
import 'package:zing/features/notifications/reminder_plan.dart';
import 'package:zing/features/notifications/reminder_scheduler.dart';

/// Returns [document] and [photo] without opening any system UI.
class FakePicker implements MaterialPicker {
  const FakePicker({
    this.document = const PickedMaterial(name: 'Biology_Ch4.pdf', size: 1024),
    this.photo = const PickedMaterial(name: 'whiteboard.jpg', size: 2048),
  });

  final PickedMaterial? document;
  final PickedMaterial? photo;

  @override
  Future<PickedMaterial?> pickDocument() async => document;

  @override
  Future<PickedMaterial?> takePhoto() async => photo;
}

class RecordingReminders implements ReminderScheduler {
  List<Reminder> pending = const [];

  @override
  Future<void> replaceAll(List<Reminder> reminders) async =>
      pending = reminders;
}

/// Records deletions instead of touching the disk.
class RecordingFileStore extends MaterialFileStore {
  RecordingFileStore();

  final deleted = <String?>[];

  @override
  Future<void> delete(String? path) async => deleted.add(path);
}
