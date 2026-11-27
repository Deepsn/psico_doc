enum LanguageModelSource { onDevice, cloud }

class AppSettings {
  const AppSettings({
    this.useLanguageModel = true,
    this.languageModelSource = LanguageModelSource.cloud,
    this.syncPatients = false,
  });

  final bool useLanguageModel;

  final LanguageModelSource languageModelSource;

  final bool syncPatients;

  AppSettings copyWith({
    bool? useLanguageModel,
    LanguageModelSource? languageModelSource,
    bool? syncPatients,
  }) {
    return AppSettings(
      useLanguageModel: useLanguageModel ?? this.useLanguageModel,
      languageModelSource: languageModelSource ?? this.languageModelSource,
      syncPatients: syncPatients ?? this.syncPatients,
    );
  }
}
