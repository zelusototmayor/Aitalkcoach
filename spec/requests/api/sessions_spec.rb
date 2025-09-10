require 'rails_helper'

RSpec.describe "Api::Sessions", type: :request do
  let(:session) do 
    session = Session.new(
      title: 'Test Session',
      language: 'en',
      processing_state: 'done'
    )
    session.original_media.attach(
      io: StringIO.new('fake audio data'),
      filename: 'test.wav',
      content_type: 'audio/wav'
    )
    session.analysis_json = {
        duration_ms: 10000,
        words: [
          { t: 'hello', start_ms: 100, end_ms: 500, conf: 0.9 },
          { t: 'world', start_ms: 600, end_ms: 1000, conf: 0.95 }
        ],
        fillers: [
          { term: 'um', start_ms: 1100, end_ms: 1300 }
        ],
        metrics: {
          words_count: 2,
          wpm: 120,
          filler_count: 1,
          filler_rate: 0.5
        }
      }.to_json
    session.save!
    session
  end

  describe "GET /api/sessions/:id/timeline" do
    context "when session is processed" do
      it "returns timeline data" do
        get "/api/sessions/#{session.id}/timeline"
        
        expect(response).to have_http_status(:success)
        json = JSON.parse(response.body)
        
        expect(json['duration_ms']).to eq(10000)
        expect(json['words']).to be_an(Array)
        expect(json['words'].length).to eq(2)
        expect(json['fillers']).to be_an(Array)
        expect(json['fillers'].length).to eq(1)
        expect(json['metrics']).to be_a(Hash)
      end
    end

    context "when session is not processed" do
      it "returns empty data" do
        session.update!(processing_state: 'queued', analysis_json: nil)
        get "/api/sessions/#{session.id}/timeline"
        
        expect(response).to have_http_status(:success)
        json = JSON.parse(response.body)
        
        expect(json['duration_ms']).to eq(0)
        expect(json['words']).to eq([])
        expect(json['fillers']).to eq([])
        expect(json['metrics']).to eq({})
      end
    end
  end

  describe "GET /api/sessions/:id/export" do
    context "when session is processed" do
      it "returns analysis JSON file" do
        get "/api/sessions/#{session.id}/export"
        
        expect(response).to have_http_status(:success)
        expect(response.headers['Content-Type']).to eq('application/json')
        expect(response.headers['Content-Disposition']).to include('attachment')
        expect(response.headers['Content-Disposition']).to include("analysis_session_#{session.id}.json")
        
        json = JSON.parse(response.body)
        expect(json['words']).to be_an(Array)
        expect(json['metrics']).to be_a(Hash)
      end
    end

    context "when session is not processed" do
      it "returns error" do
        session.update!(processing_state: 'queued')
        get "/api/sessions/#{session.id}/export"
        
        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Session not yet processed')
      end
    end
  end
end