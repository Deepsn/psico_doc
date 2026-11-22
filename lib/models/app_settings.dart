enum LanguageModelSource { onDevice, cloud }

class AppSettings {
  const AppSettings({
    this.useLanguageModel = true,
    this.languageModelSource = LanguageModelSource.cloud,
  });

  final bool useLanguageModel;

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
