import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/core/update/release_info.dart';
import 'package:senalgo/state/update_provider.dart';
import 'package:senalgo/ui/services/update_service.dart';
import 'package:senalgo/ui/services/update_service_io.dart';
import 'package:senalgo/ui/widgets/update_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FauxService implements ServiceMiseAJour {
  int recherches = 0, installations = 0;
  Object? panne;

  @override
  Future<VersionPubliee?> chercher() async {
    recherches++;
    if (panne != null) throw panne!;
    return const VersionPubliee('9.0.0', []);
  }

  @override
  Future<void> telecharger(VersionPubliee version, void Function(double) progression) async {
    if (panne != null) throw panne!;
    progression(1);
  }

  @override
  Future<void> installer() async => installations++;
}

Map<String, dynamic> _fichier(String nom, {String? digest, String? url}) => {
      'name': nom,
      'size': 12,
      'digest': digest ?? 'sha256:${'a' * 64}',
      'browser_download_url': url ??
          'https://github.com/abib17Drame/SenAlgo/releases/download/v9.0.0/$nom',
    };

void main() {
  test('La version affichée suit pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('\nversion: $versionActuelle+'));
  });

  test('Les versions se comparent par nombre', () {
    expect(estPlusRecente('1.10.0', '1.9.9'), isTrue);
    expect(estPlusRecente('2.0.0', '1.9.9'), isTrue);
    expect(estPlusRecente('1.1.1', '1.1.1'), isFalse);
    expect(estPlusRecente('1.0.4', '1.1.1'), isFalse);
    expect(estPlusRecente('1.2.0-beta', '1.1.1'), isFalse);
  });

  test('Un fichier sans empreinte ou hébergé ailleurs est ignoré', () {
    final version = VersionPubliee.depuisJson({
      'tag_name': 'v9.0.0',
      'assets': [
        _fichier('bon.apk'),
        {..._fichier('sans.apk'), 'digest': null},
        _fichier('ailleurs.apk', url: 'https://exemple.com/abib17Drame/SenAlgo/releases/download/x'),
        _fichier('autre.apk', url: 'https://github.com/autre/projet/releases/download/x'),
      ],
    });
    expect(version.numero, '9.0.0');
    expect(version.paquets.map((p) => p.nom), ['bon.apk']);
  });

  group('Installation', () {
    late Directory racine;
    setUp(() => racine = Directory.systemTemp.createTempSync('senalgo_maj'));
    tearDown(() => racine.deleteSync(recursive: true));

    test('un fichier abîmé est refusé et supprimé', () async {
      final f = File('${racine.path}/x')..writeAsStringSync('contenu');
      await MiseAJourLocale.verifier(f, sha256.convert('contenu'.codeUnits).toString());
      await expectLater(MiseAJourLocale.verifier(f, 'b' * 64), throwsA(isA<ErreurMiseAJour>()));
      expect(f.existsSync(), isFalse);
    });

    test('l’archive est posée sans toucher aux fichiers personnels', () async {
      final app = Directory('${racine.path}/app')..createSync();
      File('${app.path}/senalgo').writeAsStringSync('ancien');
      Directory('${app.path}/data').createSync();
      File('${app.path}/data/perime').writeAsStringSync('ancien');
      File('${app.path}/devoir.algo').writeAsStringSync('mon devoir');

      final source = Directory('${racine.path}/source/SenAlgo/data')..createSync(recursive: true);
      File('${source.path}/neuf').writeAsStringSync('nouveau');
      File('${source.parent.path}/senalgo').writeAsStringSync('nouveau');
      final travail = Directory('${app.path}/.mise-a-jour')..createSync();
      final archive = File('${travail.path}/a.tar.gz');
      Process.runSync('tar', ['-czf', archive.path, '-C', '${racine.path}/source', 'SenAlgo']);

      await MiseAJourLocale.remplacer(await MiseAJourLocale.extraire(archive, travail), app);
      expect(File('${app.path}/senalgo').readAsStringSync(), 'nouveau');
      expect(File('${app.path}/data/neuf').existsSync(), isTrue);
      expect(File('${app.path}/data/perime').existsSync(), isFalse);
      expect(File('${app.path}/devoir.algo').readAsStringSync(), 'mon devoir');
    });

    test('un échec remet la version précédente', () async {
      final app = Directory('${racine.path}/app')..createSync();
      File('${app.path}/senalgo').writeAsStringSync('ancien');
      final nouveau = Directory('${racine.path}/nouveau')..createSync();
      File('${nouveau.path}/senalgo').writeAsStringSync('nouveau');
      Process.runSync('chmod', ['555', nouveau.path]);
      addTearDown(() => Process.runSync('chmod', ['755', nouveau.path]));
      await expectLater(
        MiseAJourLocale.remplacer(nouveau, app), throwsA(isA<ErreurMiseAJour>()));
      expect(File('${app.path}/senalgo').readAsStringSync(), 'ancien');
    }, skip: Platform.isWindows);
  });

  group('Déroulement', () {
    late _FauxService service;
    late ProviderContainer etat;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = _FauxService();
      etat = ProviderContainer(overrides: [serviceMiseAJourProvider.overrideWithValue(service)]);
      addTearDown(etat.dispose);
    });

    test('une seule recherche discrète par jour', () async {
      final maj = etat.read(miseAJourProvider.notifier);
      await maj.chercherEnSilence(enDeveloppement: false);
      expect(etat.read(miseAJourProvider).etape, EtapeMiseAJour.disponible);
      maj.plusTard();
      await maj.chercherEnSilence(enDeveloppement: false);
      expect(service.recherches, 1);
      expect(etat.read(miseAJourProvider).etape, EtapeMiseAJour.repos);
    });

    test('hors ligne, la recherche discrète se tait et retentera', () async {
      service.panne = const ErreurMiseAJour('hors ligne');
      final maj = etat.read(miseAJourProvider.notifier);
      await maj.chercherEnSilence(enDeveloppement: false);
      expect(etat.read(miseAJourProvider).etape, EtapeMiseAJour.repos);
      service.panne = null;
      await maj.chercherEnSilence(enDeveloppement: false);
      expect(etat.read(miseAJourProvider).etape, EtapeMiseAJour.disponible);
    });

    testWidgets('du bandeau à l’installation, programme sauvegardé', (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ordre = <String>[];
      await tester.pumpWidget(UncontrolledProviderScope(
        container: etat,
        child: MaterialApp(home: Scaffold(body: UpdateBanner(
          avantInstallation: () async => ordre.add('sauvegarde ${service.installations}'),
        ))),
      ));
      expect(find.byType(Text), findsNothing);
      await etat.read(miseAJourProvider.notifier).chercher();
      await tester.pumpAndSettle();
      service.panne = const ErreurMiseAJour('Le téléchargement a été interrompu. Réessaie.');
      await tester.tap(find.text('Mettre à jour'));
      await tester.pumpAndSettle();
      expect(find.textContaining('interrompu'), findsOneWidget);
      service.panne = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Installer'));
      await tester.pumpAndSettle();
      expect(service.installations, 1);
      expect(ordre, ['sauvegarde 0']);
    });
  });
}
