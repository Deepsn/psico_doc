/// Anything that turns a prompt into text, such as a Gemma model.
///
/// Keeping this contract here lets the NLP layer use a language model
/// without depending on how (or where) the model runs.
abstract interface class TextGenerator {
  Future<String> generate({
    required String systemInstruction,
    required String prompt,
  });
}
