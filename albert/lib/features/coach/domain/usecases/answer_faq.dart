import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../data/datasources/coach_cache_local_datasource.dart';
import '../../data/datasources/coach_remote_datasource.dart';
import '../../data/datasources/coach_usage_datasource.dart';
import '../entities/coach_intent.dart';
import '../entities/intent_match.dart';
import '../services/canonical_prompt_builder.dart';
import '../services/intent_matcher.dart';
import '../services/knowledge_retriever.dart';

enum ReplySource { staticAnswer, cache, gemini }

class CoachReply {
  const CoachReply({required this.text, required this.source});
  final String text;
  final ReplySource source;
}

class FaqCoachGateway {
  FaqCoachGateway({
    required this.catalog,
    required this.matcher,
    required this.cache,
    required this.remote,
    required this.currentLang,
    this.usage,
    this.retriever,
  });

  final CoachIntentCatalog catalog;
  final IntentMatcher matcher;
  final CoachCacheLocalDataSource cache;
  final CoachRemoteDataSource remote;
  final String Function() currentLang;
  final CoachUsageDataSource? usage;
  final KnowledgeRetriever? retriever;

  Future<Either<Failure, CoachReply?>> tryAnswer(String text) async {
    final appLang = currentLang() == 'pt' ? 'pt' : 'en';
    final rawMatch = matcher.match(text, fallbackLang: appLang);
    if (rawMatch == null) {
      await cache.bumpStat('unmatched');
      await cache.recordUnmatched(text);
      return const Right(null);
    }
    // Always answer and cache in the app's active language regardless of query language.
    final m = IntentMatch(rawMatch.intentId, rawMatch.slots, appLang);

    final intent = catalog.byId(m.intentId);
    if (intent == null) return const Right(null);

    if (intent.type == IntentType.staticAnswer) {
      await cache.bumpStat('static');
      await cache.recordTokensSaved(420);
      final ans = intent.answer[appLang] ?? intent.answer['en'] ?? '';
      return Right(CoachReply(text: ans, source: ReplySource.staticAnswer));
    }

    final key = m.cacheKey(catalog.version);
    final hit = await cache.getFaq(key, ttl: Duration(days: intent.ttlDays));
    if (hit != null) {
      await cache.bumpStat('hit');
      await cache.recordTokensSaved(420);
      return Right(CoachReply(text: hit, source: ReplySource.cache));
    }

    await cache.bumpStat('miss');
    if (usage != null) {
      final quota = await usage!.checkQuota();
      if (!quota.allowed) {
        final hours = (quota.resetsIn?.inHours ?? 0) + 1;
        final msg = appLang == 'pt'
            ? 'Limite de uso do Coach Albert atingido. Reinicia em $hours hora(s).'
            : 'Coach Albert limit usage reached. Resets in $hours hour(s).';
        return Left(ServerFailure(msg));
      }
    }
    try {
      var canonicalPrompt = buildCanonicalPrompt(intent, m);
      if (retriever != null) {
        final kbBlock =
            retriever!.formatPromptBlock(retriever!.retrieve(text, topK: 2));
        if (kbBlock.isNotEmpty) {
          canonicalPrompt = '$kbBlock\n\n$canonicalPrompt';
        }
      }
      final answer = await remote.askCanonical(canonicalPrompt);
      if (answer.trim().isNotEmpty) {
        await cache.putFaq(key, answer, intentId: intent.id);
        await usage?.recordQuestion();
      }
      return Right(CoachReply(text: answer, source: ReplySource.gemini));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }
}
