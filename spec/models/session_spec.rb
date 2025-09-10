require 'rails_helper'

RSpec.describe Session, type: :model do
  describe 'validations' do
    it 'requires a title' do
      session = Session.new(language: 'en')
      expect(session).not_to be_valid
      expect(session.errors[:title]).to include("can't be blank")
    end

    it 'requires language to be en or pt' do
      session = Session.new(title: 'Test', language: 'fr')
      expect(session).not_to be_valid
      expect(session.errors[:language]).to include("is not included in the list")
    end

    it 'defaults to English language' do
      session = Session.new
      expect(session.language).to eq('en')
    end

    it 'defaults to queued processing state' do
      session = Session.new
      expect(session.processing_state).to eq('queued')
    end
  end

  describe 'analysis_data methods' do
    let(:session) { Session.new }

    it 'returns empty hash when analysis_json is blank' do
      session.analysis_json = nil
      expect(session.analysis_data).to eq({})
    end

    it 'parses JSON analysis_json' do
      data = { 'words' => [], 'fillers' => [] }
      session.analysis_json = data.to_json
      expect(session.analysis_data).to eq(data)
    end

    it 'sets analysis_data as JSON' do
      data = { 'metrics' => { 'wpm' => 120 } }
      session.analysis_data = data
      expect(session.analysis_json).to eq(data.to_json)
    end

    it 'handles invalid JSON gracefully' do
      session.analysis_json = 'invalid json'
      expect(session.analysis_data).to eq({})
    end
  end

  describe 'enums' do
    it 'defines processing states' do
      expect(Session.processing_states).to eq({
        'queued' => 'queued',
        'processing' => 'processing',
        'done' => 'done',
        'failed' => 'failed'
      })
    end
  end
end
