abstract interface class TextGenerator {
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  });
}
