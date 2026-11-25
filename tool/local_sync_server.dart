import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:buscapet_flutter/local_sync_records.dart';

const _origin = 'http://localhost:8080';
const _limit = 16 * 1024 * 1024;

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Informe uma pasta de dados local.');
    exitCode = 2;
    return;
  }
  final directory = await Directory(args.single).create(recursive: true);
  final tokenFile = File.fromUri(directory.uri.resolve('codigo.txt'));
  if (!await tokenFile.exists()) {
    final random = Random.secure();
    final token = base64UrlEncode(
      List.generate(24, (_) => random.nextInt(256)),
    );
    await tokenFile.writeAsString(token, flush: true);
  }
  final token = (await tokenFile.readAsString()).trim();
  final disk = File.fromUri(directory.uri.resolve('dados.json'));
  final accounts = await disk.exists()
      ? (jsonDecode(await disk.readAsString()) as Map).cast<String, Object>()
      : <String, Object>{};
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8091);
  stdout.writeln('buscaPET: sincronização local ativa na porta 8091.');
  stdout.writeln('O código de conexão está em ${tokenFile.path}.');

  await for (final request in server) {
    final response = request.response;
    try {
      final origin = request.headers.value('origin');
      if (origin != null && origin != _origin) {
        response.statusCode = HttpStatus.forbidden;
        continue;
      }
      response.headers.set('access-control-allow-origin', _origin);
      response.headers.set('access-control-allow-methods', 'POST, OPTIONS');
      response.headers.set(
        'access-control-allow-headers',
        'content-type, x-buscapet-code',
      );
      response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      if (request.uri.path != '/v1/sync') {
        response.statusCode = HttpStatus.notFound;
        continue;
      }
      if (request.method == 'OPTIONS') {
        response.statusCode = HttpStatus.noContent;
        continue;
      }
      if (request.method != 'POST') {
        response.statusCode = HttpStatus.methodNotAllowed;
        continue;
      }
      if (request.headers.value('x-buscapet-code') != token) {
        response.statusCode = HttpStatus.unauthorized;
        continue;
      }
      if (request.contentLength > _limit) {
        response.statusCode = HttpStatus.requestEntityTooLarge;
        continue;
      }
      final bytes = <int>[];
      await for (final chunk in request.timeout(const Duration(seconds: 10))) {
        if (bytes.length + chunk.length > _limit) {
          throw const FormatException('Dados muito grandes');
        }
        bytes.addAll(chunk);
      }
      final input = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final email = (input['account'] as String).trim().toLowerCase();
      if (!email.contains('@') || email.length > 254) {
        throw const FormatException('Conta inválida');
      }
      final current = (accounts[email] as Map?)?.cast<String, Object>() ?? {};
      final base = (input['baseline'] as Map).cast<String, String>();
      final edits = (input['changes'] as Map).cast<String, Object?>();
      if (edits.keys.any((key) => !_recordKey.hasMatch(key))) {
        throw const FormatException('Registro de sincronização inválido');
      }
      final next = applyLocalSyncChanges(current, base, edits);
      final revision = syncFingerprint(next);
      if (revision != syncFingerprint(current)) {
        final updatedAccounts = <String, Object>{...accounts, email: next};
        final temporary = File.fromUri(
          directory.uri.resolve('dados.proximo.json'),
        );
        await temporary.writeAsString(jsonEncode(updatedAccounts), flush: true);
        await temporary.rename(disk.path);
        accounts[email] = next;
      }
      if (input['revision'] == revision) {
        response.statusCode = HttpStatus.noContent;
        continue;
      }
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode({'revision': revision, 'records': next}));
    } on LocalSyncConflict {
      response.statusCode = HttpStatus.conflict;
    } on FormatException {
      response.statusCode = HttpStatus.badRequest;
    } on TypeError {
      response.statusCode = HttpStatus.badRequest;
    } catch (_) {
      response.statusCode = HttpStatus.internalServerError;
    } finally {
      await response.close();
    }
  }
}

final _recordKey = RegExp(
  r'^(profile:(name|city|bio|photo)|(pet|post|favorite):[\w-]{1,120})$',
);
