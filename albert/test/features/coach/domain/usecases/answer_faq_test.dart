import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_cache_local_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_intent_catalog_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_remote_datasource.dart';
import 'package:albert/features/coach/domain/services/intent_matcher.dart';
import 'package:albert/features/coach/domain/usecases/answer_faq.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _FakeRemote extends Fake implements CoachRemoteDataSource {
  int canonicalCalls = 0;
  String? lastPrompt;

  @override
  Future<String> askCanonical(String prompt) async {
    canonicalCalls++;
    lastPrompt = prompt;
    return 'Cached beginner exercises response';
  }
}

void main() {
  late Directory tempDir;
  late CoachCacheLocalDataSource cache;
  late _FakeRemote remote;
  late FaqCoachGateway gateway;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('faq_gateway_test_');
    Hive.init(tempDir.path);
    final raw = File('assets/data/coach_intents.json').readAsStringSync();
    final catalog = CoachIntentCatalogDataSource().parseJson(raw);
    cache = CoachCacheLocalDataSource();
    remote = _FakeRemote();
    gateway = FaqCoachGateway(
      catalog: catalog,
      matcher: IntentMatcher(catalog),
      cache: cache,
      remote: remote,
      currentLang: () => 'en',
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('calls remote once for equivalent phrasings, then serves from cache', () async {
    final r1 = await gateway.tryAnswer('give me starter exercises');
    expect(r1.isRight(), isTrue);
    expect(r1.getOrElse(() => null)?.source, ReplySource.gemini);
    expect(remote.canonicalCalls, 1);

    final r2 = await gateway.tryAnswer('i want exercises for starters');
    expect(r2.isRight(), isTrue);
    expect(r2.getOrElse(() => null)?.source, ReplySource.cache);
    expect(remote.canonicalCalls, 1);
  });

  test('static answer never calls remote', () async {
    final r = await gateway.tryAnswer('what is the streak');
    expect(r.isRight(), isTrue);
    expect(r.getOrElse(() => null)?.source, ReplySource.staticAnswer);
    expect(remote.canonicalCalls, 0);
  });

  test('always returns static and canonical answers in active app language', () async {
    final raw = File('assets/data/coach_intents.json').readAsStringSync();
    final catalog = CoachIntentCatalogDataSource().parseJson(raw);
    var activeLang = 'pt';
    final localizedGateway = FaqCoachGateway(
      catalog: catalog,
      matcher: IntentMatcher(catalog),
      cache: cache,
      remote: remote,
      currentLang: () => activeLang,
    );

    // Even if query is typed in English, app language 'pt' forces Portuguese static reply
    final staticPt = await localizedGateway.tryAnswer('what is the streak');
    expect(staticPt.getOrElse(() => null)?.text, contains('sequência'));

    // Canonical LLM FAQ prompt enforces Brazilian Portuguese when app is in 'pt'
    await localizedGateway.tryAnswer('give me starter exercises');
    expect(remote.lastPrompt, contains('Brazilian Portuguese (pt-BR)'));

    // Switching app language to 'en' uses separate 'en' cache bucket & enforces English
    activeLang = 'en';
    await localizedGateway.tryAnswer('me passe exercicios para iniciante');
    expect(remote.lastPrompt, contains('English (en-US)'));
  });
}
