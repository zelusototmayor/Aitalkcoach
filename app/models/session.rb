class Session < ApplicationRecord
  has_one_attached :original_media
  has_one_attached :extracted_audio

  validates :title, presence: true
  validates :language, inclusion: { in: %w[en pt] }
  validates :original_media, presence: true

  enum :processing_state, {
    queued: "queued",
    processing: "processing", 
    done: "done",
    failed: "failed"
  }

  def analysis_data
    return {} if analysis_json.blank?
    JSON.parse(analysis_json)
  rescue JSON::ParserError
    {}
  end

  def analysis_data=(data)
    self.analysis_json = data.to_json
  end
end
