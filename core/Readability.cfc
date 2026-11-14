/**
 * Reading time and level without any outside service: words, sentences and syllables give the Flesch reading ease
 * and Flesch-Kincaid grade, and the grade a level from Beginner to Expert. (Settings, Writing, Content analysis can
 * use the AI instead; see Ai.analyzePost.)
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public struct function measure(required string html) {
        var util = variables.app.util;
        var text = util.stripHtml(reReplace(arguments.html, "\[[^\]]+\]", " ", "all"));
        var words = reMatch("[A-Za-z0-9À-ɏ'’-]+", text);
        var wordCount = arrayLen(words);
        var sentences = max(1, arrayLen(reMatch("[^.!?\n]+[.!?]+|[^.!?\n]+$", text)));
        var syllables = 0;
        var complex = 0;
        for (var w in words) {
            var s = syllablesOf(w);
            syllables += s;
            if (s >= 3) complex++;
        }
        var images = arrayLen(reMatchNoCase("<img\b|\[image\b|\[gallery\b", arguments.html));
        var wpm = max(100, val(variables.app.options.get("content.wordsPerMinute", 238)));
        // Images take a moment too: 12 seconds for the first, a little less for each after (to 3).
        var imageSeconds = 0;
        for (var i = 1; i <= images; i++) imageSeconds += max(3, 13 - i);
        var minutes = wordCount == 0 ? 0 : max(1, ceiling((wordCount / wpm) + imageSeconds / 60));

        var ease = 0;
        var grade = 0;
        if (wordCount > 0) {
            ease = 206.835 - 1.015 * (wordCount / sentences) - 84.6 * (syllables / wordCount);
            grade = 0.39 * (wordCount / sentences) + 11.8 * (syllables / wordCount) - 15.59;
        }
        return {
            words: wordCount,
            sentences: sentences,
            syllables: syllables,
            complexWords: complex,
            images: images,
            minutes: minutes,
            ease: round(max(0, min(100, ease)) * 10) / 10,
            grade: numberFormat(max(0, grade), "0.0"),
            level: levelFor(grade, wordCount),
            averageSentence: wordCount ? round(wordCount / sentences * 10) / 10 : 0
        };
    }

    public string function levelFor(required numeric grade, numeric words = 1) {
        if (arguments.words == 0) return "";
        if (arguments.grade < 7) return "Beginner";
        if (arguments.grade < 10) return "Intermediate";
        if (arguments.grade < 13) return "Advanced";
        return "Expert";
    }

    /** English syllable estimate: vowel groups, less a silent e, at least one. */
    public numeric function syllablesOf(required string word) {
        var w = lCase(reReplace(arguments.word, "[^A-Za-z]", "", "all"));
        if (!len(w)) return 1;
        if (len(w) <= 3) return 1;
        w = reReplace(w, "(?:[^laeiouy]es|ed|[^laeiouy]e)$", "");
        w = reReplace(w, "^y", "");
        return max(1, arrayLen(reMatch("[aeiouy]{1,2}", w)));
    }

}
