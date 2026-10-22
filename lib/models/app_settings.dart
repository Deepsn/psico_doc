class AppSettings {
  const AppSettings({this.useLanguageModel = true});

  /// When false, only rule-based and classical NLP techniques are used.
  final bool useLanguageModel;

  AppSettings copyWith({bool? useLanguageModel}) {
    return AppSettings(
      useLanguageModel: useLanguageModel ?? this.useLanguageModel,
    );
  }
}
