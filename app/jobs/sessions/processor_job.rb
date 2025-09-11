class Sessions::ProcessorJob < ApplicationJob
  queue_as :default

  FILLERS = {
    "en" => {
      singles: %w[uh um hmm hm ah huh eh erm umm uhh ahh hmm hmmm humm hummm like actually basically literally kinda sorta you-know],
      phrases: ["you know", "i mean", "kind of", "so yeah"]
    },
    "pt" => {
      singles: %w[é eeh hã pá bem pois tipo pronto assim então ok ahn hmm hmmm],
      phrases: ["ok pronto", "tá bem", "está bem", "tipo assim"]
    }
  }.freeze

  def perform(session_id)
    @session = Session.find(session_id)
    @session.update!(processing_state: "processing")

    Rails.logger.info "Processing session #{session_id}"

    extract_audio
    transcribe_with_deepgram
    detect_fillers
    detect_clarity_issues
    calculate_metrics
    
    @session.update!(processing_state: "done")
    Rails.logger.info "Successfully processed session #{session_id}"

  rescue => e
    Rails.logger.error "Failed to process session #{session_id}: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    @session.update!(
      processing_state: "failed",
      error_text: "#{e.class}: #{e.message}"
    )
    raise e
  end

  private

  def extract_audio
    Rails.logger.info "Extracting audio for session #{@session.id}"
    
    temp_input = Tempfile.new(['input', File.extname(@session.original_media.filename.to_s)])
    temp_output = Tempfile.new(['output', '.wav'])

    begin
      temp_input.binmode
      temp_input.write(@session.original_media.download)
      temp_input.close

      movie = FFMPEG::Movie.new(temp_input.path)

      movie.transcode(temp_output.path,
        audio_codec: 'pcm_s16le',
        audio_channels: 1,
        audio_sample_rate: 16000,
        custom: %w(-y)
      )

      # Calculate duration from the transcoded WAV file for accuracy
      wav_movie = FFMPEG::Movie.new(temp_output.path)
      duration_ms = (wav_movie.duration * 1000).to_i
      @session.update!(duration_ms: duration_ms)

      @session.extracted_audio.attach(
        io: File.open(temp_output.path),
        filename: "extracted_#{@session.id}.wav",
        content_type: 'audio/wav'
      )

      Rails.logger.info "Audio extraction completed for session #{@session.id}"
    ensure
      temp_input.unlink if temp_input
      temp_output.unlink if temp_output
    end
  end

  def transcribe_with_deepgram
    Rails.logger.info "Transcribing audio for session #{@session.id}"
    
    audio_data = @session.extracted_audio.download
    
    response = HTTP.auth("Token #{ENV['DEEPGRAM_API_KEY']}")
                   .headers('Content-Type' => 'audio/wav')
                   .post(
                     "https://api.deepgram.com/v1/listen",
                     params: {
                       model: ENV['DEEPGRAM_MODEL'] || 'nova-3',
                       filler_words: true,
                       smart_format: true,
                       diarize: false,
                       language: @session.language
                     },
                     body: audio_data
                   )

    if response.status.success?
      result = JSON.parse(response.body)
      
      words_data = result.dig("results", "channels", 0, "alternatives", 0, "words") || []
      @words = words_data.map do |word|
        {
          t: word["word"],
          start_ms: (word["start"] * 1000).to_i,
          end_ms: (word["end"] * 1000).to_i,
          conf: word["confidence"]
        }
      end
      
      Rails.logger.info "Transcription completed for session #{@session.id}: #{@words.length} words"
    else
      raise "Deepgram API error: #{response.status} - #{response.body}"
    end
  end

  def detect_fillers
    Rails.logger.info "Detecting fillers for session #{@session.id}"
    
    @fillers = []
    language_fillers = FILLERS[@session.language] || FILLERS["en"]
    
    detect_single_word_fillers(language_fillers[:singles])
    detect_phrase_fillers(language_fillers[:phrases])
    
    @fillers.sort_by! { |f| f[:start_ms] }
    Rails.logger.info "Found #{@fillers.length} fillers in session #{@session.id}"
  end

  def detect_single_word_fillers(singles)
    @words.each do |word|
      normalized = normalize_word(word[:t])
      
      singles.each do |filler|
        if normalized == filler.downcase || normalized.match?(/^#{Regexp.escape(filler.downcase)}+$/)
          @fillers << {
            term: filler,
            start_ms: word[:start_ms],
            end_ms: word[:end_ms]
          }
          break
        end
      end
    end
  end

  def detect_phrase_fillers(phrases)
    phrases.each do |phrase|
      phrase_words = phrase.downcase.split
      next if phrase_words.length < 2

      (0..(@words.length - phrase_words.length)).each do |i|
        word_sequence = @words[i, phrase_words.length]
        normalized_sequence = word_sequence.map { |w| normalize_word(w[:t]) }
        
        if normalized_sequence == phrase_words
          @fillers << {
            term: phrase,
            start_ms: word_sequence.first[:start_ms],
            end_ms: word_sequence.last[:end_ms]
          }
        end
      end
    end
  end

  def normalize_word(word)
    # Keep unicode letters and remove only punctuation
    normalized = word.downcase.gsub(/[^\p{L}\w\s-]/, '')
    
    # Handle repeated characters more carefully
    # Replace 3+ consecutive identical characters with just one
    normalized.gsub(/(.)\1{2,}/) { |match| match[0] }
  end

  def detect_clarity_issues
    Rails.logger.info "Detecting clarity issues for session #{@session.id}"
    
    clarity_detector = ::Analysis::ClarityDetector.new(@session.language)
    @clarity_analysis = clarity_detector.analyze(@words || [])
    
    Rails.logger.info "Found #{@clarity_analysis[:counts][:total_issues]} clarity issues in session #{@session.id}"
  end

  def calculate_metrics
    Rails.logger.info "Calculating metrics for session #{@session.id}"
    
    words_count = @words.length
    duration_minutes = @session.duration_ms / 60000.0
    wpm = duration_minutes > 0 ? (words_count / duration_minutes).round : 0

    gaps = calculate_gaps
    avg_pause_ms = gaps.any? ? (gaps.sum / gaps.length).round : 0
    pause_ratio = @session.duration_ms > 0 ? (gaps.sum.to_f / @session.duration_ms).round(4) : 0
    
    filler_count = @fillers.length
    filler_rate = words_count > 0 ? (filler_count.to_f / words_count).round(4) : 0

    analysis_data = {
      duration_ms: @session.duration_ms,
      language: @session.language,
      words: @words,
      fillers: @fillers,
      clarity: @clarity_analysis || {},
      metrics: {
        words_count: words_count,
        wpm: wpm,
        pause_ratio: pause_ratio,
        avg_pause_ms: avg_pause_ms,
        filler_count: filler_count,
        filler_rate: filler_rate
      }
    }

    @session.update!(analysis_json: analysis_data.to_json)
    Rails.logger.info "Metrics calculation completed for session #{@session.id}"
  end

  def calculate_gaps
    gaps = []
    return gaps if @words.length < 2

    (0...(@words.length - 1)).each do |i|
      current_word = @words[i]
      next_word = @words[i + 1]
      
      gap_ms = next_word[:start_ms] - current_word[:end_ms]
      gaps << gap_ms if gap_ms > 250
    end

    gaps
  end
end