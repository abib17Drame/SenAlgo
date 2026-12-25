import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../core/update/release_info.dart';
import 'update_service.dart';

ServiceMiseAJour? creerService() =>
    Platform.isLinux || Platform.isWindows || Platform.isAndroid ? MiseAJourLocale() : null;

/// Mise à jour depuis les versions publiées sur GitHub.
class MiseAJourLocale implements ServiceMiseAJour {
  static const _canal = MethodChannel('senalgo/mise_a_jour');
  static final _api = Uri.parse('https://api.github.com/repos/abib17Drame/SenAlgo/releases/latest');
  static const _attente = Duration(seconds: 20);

  /// Dossier de l'application installée.
  final Directory dossier;

  /// Ce qui est prêt à installer : un dossier, ou un APK sur Android.
  FileSystemEntity? _pret;

  MiseAJourLocale({Directory? dossier})
      : dossier = dossier ?? File(Platform.resolvedExecutable).parent;

  Directory get _travail => Directory('${dossier.path}${Platform.pathSeparator}.mise-a-jour');

  @override
  Future<VersionPubliee?> chercher() async {
    final client = HttpClient()..connectionTimeout = _attente;
    try {
      final requete = await client.getUrl(_api);
      requete.headers
        ..set(HttpHeaders.userAgentHeader, 'SenAlgo')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final reponse = await requete.close().timeout(_attente);
      if (reponse.statusCode != 200) {
        throw const ErreurMiseAJour('GitHub ne répond pas pour le moment. Réessaie plus tard.');
      }
      final corps = await utf8.decodeStream(reponse).timeout(_attente);
      final version = VersionPubliee.depuisJson(jsonDecode(corps) as Map<String, dynamic>);
      return estPlusRecente(version.numero, versionActuelle) ? version : null;
    } on ErreurMiseAJour {
      rethrow;
    } catch (_) {
      throw const ErreurMiseAJour('Vérification impossible. Es-tu connecté à Internet ?');
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _nomDuPaquet() async {
    if (Platform.isLinux) return 'SenAlgo-linux-x64.tar.gz';
    if (Platform.isWindows) return 'SenAlgo-windows-x64.zip';
    return 'SenAlgo-${await _canal.invokeMethod<String>('architecture')}.apk';
  }

  @override
  Future<void> telecharger(VersionPubliee version, void Function(double) progression) async {
    final paquet = version.paquet(await _nomDuPaquet());
    if (paquet == null) {
      throw const ErreurMiseAJour('Cette version n’a pas de fichier pour ton appareil.');
    }
    try {
      final travail = Platform.isAndroid
          ? Directory((await _canal.invokeMethod<String>('dossier'))!)
          : _travail;
      if (await travail.exists()) await travail.delete(recursive: true);
      await travail.create(recursive: true);
      final fichier = File('${travail.path}${Platform.pathSeparator}${paquet.nom}');
      await _recevoir(paquet, fichier, progression);
      _pret = Platform.isAndroid ? fichier : await extraire(fichier, travail);
    } on ErreurMiseAJour {
      rethrow;
    } on FileSystemException {
      throw const ErreurMiseAJour('SenAlgo ne peut pas écrire dans son dossier d’installation.');
    } catch (_) {
      throw const ErreurMiseAJour('Le téléchargement a été interrompu. Réessaie.');
    }
  }

  Future<void> _recevoir(
      PaquetPublie paquet, File fichier, void Function(double) progression) async {
    final client = HttpClient()..connectionTimeout = _attente;
    final sortie = fichier.openWrite();
    try {
      final requete = await client.getUrl(paquet.adresse);
      requete.headers.set(HttpHeaders.userAgentHeader, 'SenAlgo');
      final reponse = await requete.close().timeout(_attente);
      if (reponse.statusCode != 200) throw const HttpException('refusé');
      var recus = 0;
      await sortie.addStream(reponse.timeout(_attente).map((bloc) {
        recus += bloc.length;
        if (recus > paquet.taille) throw const HttpException('trop long');
        progression(recus / paquet.taille);
        return bloc;
      }));
    } finally {
      await sortie.close();
      client.close(force: true);
    }
    await verifier(fichier, paquet.empreinte);
  }

  /// Refuse un fichier dont l'empreinte n'est pas celle publiée.
  static Future<void> verifier(File fichier, String empreinte) async {
    final calculee = await sha256.bind(fichier.openRead()).first;
    if (calculee.toString() == empreinte) return;
    await fichier.delete();
    throw const ErreurMiseAJour('Le fichier reçu est abîmé, il n’a pas été installé.');
  }

  /// Décompresse l'archive et renvoie le dossier de la nouvelle version.
  static Future<Directory> extraire(File archive, Directory travail) async {
    // `tar` est fourni avec Linux et Windows 10, et y lit aussi les zip.
    final outil = Platform.isWindows
        ? '${Platform.environment['SystemRoot']}\\System32\\tar.exe'
        : 'tar';
    final resultat = await Process.run(outil, ['-xf', archive.path, '-C', travail.path]);
    final nouveau = Directory('${travail.path}${Platform.pathSeparator}SenAlgo');
    final programme = File('${nouveau.path}${Platform.pathSeparator}$nomDuProgramme');
    if (resultat.exitCode != 0 || !await programme.exists()) {
      throw const ErreurMiseAJour('La nouvelle version n’a pas pu être décompressée.');
    }
    return nouveau;
  }

  static String get nomDuProgramme => Platform.isWindows ? 'senalgo.exe' : 'senalgo';

  @override
  Future<void> installer() async {
    final pret = _pret;
    if (pret == null) return;
    if (Platform.isAndroid) {
      await _canal.invokeMethod<void>('installer', pret.path);
      return;
    }
    if (Platform.isWindows) {
      await _installerApresFermeture(pret as Directory);
    } else {
      await remplacer(pret as Directory, dossier);
      await _travail.delete(recursive: true);
      await Process.start(
        '${dossier.path}/$nomDuProgramme', const [],
        workingDirectory: dossier.path, mode: ProcessStartMode.detached,
      );
    }
    exit(0);
  }

  /// Remplace dans [cible] les seuls éléments livrés dans [nouveau]. Les autres
  /// fichiers du dossier ne sont pas touchés, et tout est remis en cas d'échec.
  static Future<void> remplacer(Directory nouveau, Directory cible) async {
    final ancien = await Directory('${nouveau.path}-ancien').create();
    final faits = <void Function()>[];
    try {
      for (final element in nouveau.listSync()) {
        final nom = element.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
        final place = '${cible.path}/$nom';
        final type = FileSystemEntity.typeSync(place, followLinks: false);
        if (type != FileSystemEntityType.notFound) {
          final actuel = type == FileSystemEntityType.directory ? Directory(place) : File(place);
          final garde = actuel.renameSync('${ancien.path}/$nom');
          faits.add(() => garde.renameSync(place));
        }
        final pose = element.renameSync(place);
        faits.add(() => pose.deleteSync(recursive: true));
      }
    } on FileSystemException {
      for (final annuler in faits.reversed) {
        annuler();
      }
      throw const ErreurMiseAJour('L’installation a échoué, ta version actuelle est intacte.');
    }
  }

  /// Windows verrouille un programme ouvert : un script prend le relais.
  Future<void> _installerApresFermeture(Directory nouveau) async {
    final script = File('${_travail.path}\\installer.ps1');
    // Avec sa marque d'ordre, PowerShell lit bien les accents.
    await script.writeAsString('\uFEFF$scriptWindows');
    final racine = Platform.environment['SystemRoot'];
    await Process.start(
      '$racine\\System32\\WindowsPowerShell\\v1.0\\powershell.exe',
      [
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden',
        '-File', script.path,
        '-Processus', '$pid', '-Nouveau', nouveau.path, '-Cible', dossier.path,
      ],
      mode: ProcessStartMode.detached,
    );
  }

  static const scriptWindows = r'''
param([int]$Processus, [string]$Nouveau, [string]$Cible)
$ErrorActionPreference = 'Stop'
Wait-Process -Id $Processus -Timeout 60 -ErrorAction SilentlyContinue
$ancien = "$Nouveau-ancien"
New-Item -ItemType Directory -Force -Path $ancien | Out-Null
$gardes = @()
$poses = @()
try {
  foreach ($element in Get-ChildItem -LiteralPath $Nouveau -Force) {
    $place = Join-Path $Cible $element.Name
    if (Test-Path -LiteralPath $place) {
      Move-Item -LiteralPath $place -Destination $ancien
      $gardes += $element.Name
    }
    $poses += $place
    Move-Item -LiteralPath $element.FullName -Destination $place
  }
} catch {
  foreach ($place in $poses) {
    if (Test-Path -LiteralPath $place) { Remove-Item -LiteralPath $place -Recurse -Force }
  }
  foreach ($nom in $gardes) {
    Move-Item -LiteralPath (Join-Path $ancien $nom) -Destination (Join-Path $Cible $nom)
  }
}
Start-Process -FilePath (Join-Path $Cible 'senalgo.exe') -WorkingDirectory $Cible
Remove-Item -LiteralPath (Split-Path $Nouveau) -Recurse -Force -ErrorAction SilentlyContinue
''';
}
