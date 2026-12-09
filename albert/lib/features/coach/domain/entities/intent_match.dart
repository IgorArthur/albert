class IntentMatch {
  const IntentMatch(this.intentId, this.slots, this.lang);

  final String intentId;
  final Map<String, String> slots;
  final String lang; // 'pt' | 'en'

  String cacheKey(int catalogVersion) {
    final s = slots.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return 'v$catalogVersion|$lang|$intentId|${s.map((e) => '${e.key}=${e.value}').join('|')}';
  }
}
