import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../data/datasources/coach_cache_local_datasource.dart';
import '../../data/datasources/coach_remote_datasource.dart';
import '../../data/datasources/coach_usage_datasource.dart';
import '../entities/coach_intent.dart';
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
    final m = matcher.match(text, fallbackLang: currentLang());
    if (m == null) {
      await cache.bumpStat('unmatched');
      await cache.recordUnmatched(text);
      return const Right(null);
    }

    final intent = catalog.byId(m.intentId);
    if (intent == null) return const Right(null);

    if (intent.type == IntentType.staticAnswer) {
      await cache.bumpStat('static');
      await cache.recordTokensSaved(420);
      final ans = intent.answer[m.lang] ?? intent.answer['en'] ?? '';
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
        return Left(ServerFailure(
          'Coach Albert limit usage reached. Resets in $hours hour(s).',
        ));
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
