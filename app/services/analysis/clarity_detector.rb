module Analysis
  class ClarityDetector
    NGRAM_WINDOW_MS = 1000
    MIN_CONTENT_RATIO = 0.4
    CONJUNCTION_THRESHOLD = 3
    CLAUSE_LENGTH_THRESHOLD = 15

    def initialize(language = "en")
      @language = language
      @rules = load_language_rules
      @issues = []
    end

    def analyze(words)
      @words = words
      @issues = []

      return empty_result if @words.nil? || @words.empty?

      detect_hedge_issues
      detect_verbose_scaffolding
      detect_pleonasms
      detect_run_on_patterns
      detect_vagueness
      detect_false_starts

      calculate_scores
    end

    private

    def load_language_rules
      config_path = Rails.root.join("config", "clarity", "#{@language}.yml")
      return default_rules unless File.exist?(config_path)

      YAML.load_file(config_path).deep_symbolize_keys
    rescue => e
      Rails.logger.warn "Failed to load clarity rules for #{@language}: #{e.message}"
      default_rules
    end

    def default_rules
      {
        hedges: [],
        verbose_scaffolding: [],
        pleonasms: [],
        vague_quantifiers: [],
        conjunctions: [],
        stopwords: []
      }
    end

    def detect_hedge_issues
      @rules[:hedges]&.each do |hedge|
        find_phrase_matches(hedge, "hedge")
      end
    end

    def detect_verbose_scaffolding
      @rules[:verbose_scaffolding]&.each do |scaffold|
        find_phrase_matches(scaffold, "verbose_scaffolding")
      end
    end

    def detect_pleonasms
      @rules[:pleonasms]&.each do |pleonasm|
        find_phrase_matches(pleonasm, "pleonasm")
      end
    end

    def detect_run_on_patterns
      conjunctions = @rules[:conjunctions] || []
      return if conjunctions.empty?

      conjunction_positions = []
      @words.each_with_index do |word, index|
        if conjunctions.include?(normalize_word(word[:t]))
          conjunction_positions << index
        end
      end

      # Detect excessive conjunctions in close proximity
      conjunction_positions.each_cons(CONJUNCTION_THRESHOLD) do |positions|
        word_span = positions.last - positions.first + 1
        if word_span <= CLAUSE_LENGTH_THRESHOLD
          start_word = @words[positions.first]
          end_word = @words[positions.last]

          @issues << {
            type: "run_on",
            term: conjunctions_in_span(positions.first, positions.last),
            start_ms: start_word[:start_ms],
            end_ms: end_word[:end_ms],
            description: "Excessive conjunctions in short span"
          }
        end
      end

      # Detect very long clauses
      detect_long_clauses(conjunctions)
    end

    def detect_long_clauses(conjunctions)
      clause_start = 0

      @words.each_with_index do |word, index|
        if conjunctions.include?(normalize_word(word[:t])) || index == @words.length - 1
          clause_length = index - clause_start + 1

          if clause_length > CLAUSE_LENGTH_THRESHOLD * 2
            start_word = @words[clause_start]
            end_word = @words[index]

            @issues << {
              type: "long_clause",
              term: "#{clause_length} words",
              start_ms: start_word[:start_ms],
              end_ms: end_word[:end_ms],
              description: "Overly long clause (#{clause_length} words)"
            }
          end

          clause_start = index + 1
        end
      end
    end

    def detect_vagueness
      @rules[:vague_quantifiers]&.each do |vague|
        find_phrase_matches(vague, "vagueness")
      end
    end

    def detect_false_starts
      return if @words.length < 4

      # Check for repeated 2-grams and 3-grams within reasonable time windows
      detect_repeated_ngrams_global(2)
      detect_repeated_ngrams_global(3)
    end

    def group_by_time_window(window_ms)
      return [] if @words.empty?

      windows = []
      current_window = []
      window_start = @words.first[:start_ms]

      @words.each do |word|
        if word[:start_ms] - window_start <= window_ms
          current_window << word
        else
          windows << current_window if current_window.length > 1
          current_window = [ word ]
          window_start = word[:start_ms]
        end
      end

      windows << current_window if current_window.length > 1
      windows
    end

    def detect_repeated_ngrams_global(n)
      return if @words.length < n * 2

      ngrams = @words.each_cons(n).to_a
      ngram_texts = ngrams.map { |ngram| ngram.map { |w| normalize_word(w[:t]) }.join(" ") }

      ngram_texts.each_with_index do |ngram_text, i|
        # Look for the same ngram later in the transcript
        # Only check if there's sufficient gap to avoid matching overlapping ngrams
        ((i + n)...ngram_texts.length).each do |j|
          if ngram_texts[j] == ngram_text
            start_word = ngrams[i].first
            end_word = ngrams[j].last

            # Only consider it a false start if there's a reasonable time gap
            time_gap = start_word[:start_ms] - (ngrams[j].first[:start_ms] rescue 0)
            if time_gap.abs < NGRAM_WINDOW_MS * 2  # Within 2 seconds
              @issues << {
                type: "false_start",
                term: ngram_text,
                start_ms: start_word[:start_ms],
                end_ms: end_word[:end_ms],
                description: "Repeated phrase: \"#{ngram_text}\""
              }
              break
            end
          end
        end
      end
    end

    def find_phrase_matches(phrase, issue_type)
      phrase_words = phrase.downcase.split
      return if phrase_words.empty?

      if phrase_words.length == 1
        # Single word matching
        @words.each do |word|
          if normalize_word(word[:t]) == phrase_words.first
            @issues << create_issue(issue_type, phrase, word[:start_ms], word[:end_ms])
          end
        end
      else
        # Multi-word phrase matching
        (0..(@words.length - phrase_words.length)).each do |i|
          word_sequence = @words[i, phrase_words.length]
          normalized_sequence = word_sequence.map { |w| normalize_word(w[:t]) }

          if normalized_sequence == phrase_words
            @issues << create_issue(
              issue_type,
              phrase,
              word_sequence.first[:start_ms],
              word_sequence.last[:end_ms]
            )
          end
        end
      end
    end

    def create_issue(type, term, start_ms, end_ms)
      {
        type: type,
        term: term,
        start_ms: start_ms,
        end_ms: end_ms,
        description: describe_issue(type, term)
      }
    end

    def describe_issue(type, term)
      case type
      when "hedge"
        "Hedge word: \"#{term}\""
      when "verbose_scaffolding"
        "Verbose expression: \"#{term}\""
      when "pleonasm"
        "Redundant expression: \"#{term}\""
      when "vagueness"
        "Vague quantifier: \"#{term}\""
      else
        "Clarity issue: \"#{term}\""
      end
    end

    def conjunctions_in_span(start_idx, end_idx)
      conjunctions = @rules[:conjunctions] || []
      words_in_span = @words[start_idx..end_idx]

      found_conjunctions = words_in_span.select do |word|
        conjunctions.include?(normalize_word(word[:t]))
      end

      found_conjunctions.map { |w| w[:t] }.join(", ")
    end

    def calculate_scores
      total_words = @words.length
      return empty_result if total_words == 0

      # Calculate issue counts by type
      issue_counts = @issues.group_by { |issue| issue[:type] }
                            .transform_values(&:count)

      # Calculate content word ratio
      content_ratio = calculate_content_word_ratio

      # Calculate per-category scores (0-1, where 1 is best)
      hedge_score = calculate_category_score(issue_counts["hedge"] || 0, total_words, 0.02)
      scaffolding_score = calculate_category_score(issue_counts["verbose_scaffolding"] || 0, total_words, 0.01)
      redundancy_score = calculate_category_score(issue_counts["pleonasm"] || 0, total_words, 0.01)
      run_on_score = calculate_category_score((issue_counts["run_on"] || 0) + (issue_counts["long_clause"] || 0), total_words, 0.02)
      vagueness_score = calculate_category_score(issue_counts["vagueness"] || 0, total_words, 0.02)
      false_start_score = calculate_category_score(issue_counts["false_start"] || 0, total_words, 0.03)
      content_score = [ content_ratio / MIN_CONTENT_RATIO, 1.0 ].min

      # Overall clarity score (weighted average)
      clarity_score = (
        hedge_score * 0.15 +
        scaffolding_score * 0.15 +
        redundancy_score * 0.10 +
        run_on_score * 0.20 +
        vagueness_score * 0.15 +
        false_start_score * 0.10 +
        content_score * 0.15
      ).round(3)

      {
        issues: @issues.sort_by { |issue| issue[:start_ms] },
        scores: {
          clarity: clarity_score,
          hedge: hedge_score.round(3),
          verbose_scaffolding: scaffolding_score.round(3),
          redundancy: redundancy_score.round(3),
          run_on: run_on_score.round(3),
          vagueness: vagueness_score.round(3),
          false_starts: false_start_score.round(3),
          content_ratio: content_score.round(3)
        },
        counts: {
          total_issues: @issues.length,
          hedges: issue_counts["hedge"] || 0,
          verbose_scaffolding: issue_counts["verbose_scaffolding"] || 0,
          pleonasms: issue_counts["pleonasm"] || 0,
          run_on: (issue_counts["run_on"] || 0) + (issue_counts["long_clause"] || 0),
          vagueness: issue_counts["vagueness"] || 0,
          false_starts: issue_counts["false_start"] || 0
        }
      }
    end

    def calculate_category_score(issue_count, total_words, penalty_rate)
      penalty = (issue_count.to_f / total_words) / penalty_rate
      [ 1.0 - penalty, 0.0 ].max
    end

    def calculate_content_word_ratio
      return MIN_CONTENT_RATIO if @words.nil? || @words.empty?

      stopwords = @rules[:stopwords] || []
      return MIN_CONTENT_RATIO if stopwords.empty?

      content_words = @words.count do |word|
        !stopwords.include?(normalize_word(word[:t]))
      end

      content_words.to_f / @words.length
    end

    def normalize_word(word)
      word.downcase.gsub(/[^\p{L}\w\s-]/, "").strip
    end

    def empty_result
      {
        issues: [],
        scores: {
          clarity: 1.0,
          hedge: 1.0,
          verbose_scaffolding: 1.0,
          redundancy: 1.0,
          run_on: 1.0,
          vagueness: 1.0,
          false_starts: 1.0,
          content_ratio: 1.0
        },
        counts: {
          total_issues: 0,
          hedges: 0,
          verbose_scaffolding: 0,
          pleonasms: 0,
          run_on: 0,
          vagueness: 0,
          false_starts: 0
        }
      }
    end
  end
end
