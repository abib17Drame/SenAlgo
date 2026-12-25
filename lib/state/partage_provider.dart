import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adresse d'un programme partagé qui attend d'être ouvert.
class PartageRecuNotifier extends Notifier<Uri?> {
  @override
  Uri? build() => null;
  void recevoir(Uri uri) => state = uri;
  void oublier() => state = null;
}

final partageRecuProvider = NotifierProvider<PartageRecuNotifier, Uri?>(PartageRecuNotifier.new);
