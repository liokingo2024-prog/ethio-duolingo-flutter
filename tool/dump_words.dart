// Prints every word in the course as JSON so the audio build step can record
// one clip per unique Amharic spelling.
//
// Usage: ./tool/dart run tool/dump_words.dart > /tmp/words.json
import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/curriculum.dart';

void main() {
  final words = <String, Map<String, String>>{};
  for (final level in curriculum) {
    final all = <CurriculumWord>[
      level.focus,
      ...level.review,
      ...level.questions.map((question) => question.word),
      for (final letter in level.letters)
        for (var form = 0; form < letter.forms.length; form++)
          letter.word(form),
    ];
    for (final word in all) {
      words[word.amharic] = <String, String>{
        'am': word.amharic,
        'en': word.english,
        'read': word.pronunciation,
      };
    }
  }
  stdout.write(jsonEncode(words.values.toList()));
}
