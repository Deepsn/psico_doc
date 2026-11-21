/// Where the language model runs.
enum LanguageModelSource {
  /// Gemma on the device: no text leaves it.
  onDevice,

  /// The hosted API configured in `.env` (`AI_API_URL`).
  cloud,
}

class AppSettings {
  const AppSettings({
    this.useLanguageModel = true,
    this.languageModelSource = LanguageModelSource.onDevice,
  });

  /// When false, only rule-based and classical NLP techniques are used.
  final bool useLanguageModel;

  /// Which language model to use when [useLanguageModel] is true.
  final LanguageModelSource languageModelSource;

  AppSettings copyWith({
    bool? useLanguageModel,
    LanguageModelSource? languageModelSource,
  }) {
    return AppSettings(
      useLanguageModel: useLanguageModel ?? this.useLanguageModel,
      languageModelSource: languageModelSource ?? this.languageModelSource,
    );
  }
}
